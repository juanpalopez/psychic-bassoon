## The Camp Cook's effects: steam from the pot and the full ladle, and the ability's three
## bowls of stew that splash where the throw lands (`CookLanding`). Drawing only: five
## `MultiMesh`es, so five draw calls at most. Nothing adds it to a game yet (#631). Add it
## beside the model, not under it, so spilt stew stays where it lands while the Cook moves.
## The food shares the model's colour map.
class_name CookFx
extends Node3D

const FOOD := "res://assets/models/heroes/camp_cook_food.glb"
## On the model at rest: the middle of the pot's rim, the middle of the ladle's bowl and the
## top of the stew in it.
const POT_RIM := Vector3(-0.39, 0.44, 0.13)
const LADLE_BOWL := Vector3(0.365, 0.277, 0.442)
const SOUP_TOP := Vector3(0.365, 0.32, 0.45)
## How long after the first each bowl leaves.
const DELAY: Array[float] = [0.0, 0.07, 0.14]
const FLIGHT_SECONDS := 0.65
const ARC := 0.75
const SPIN := 6.0
## How long a pool takes to fade at the end of its stay.
const FADE_SECONDS := 0.7
const DROPS := 9
const CHUNKS := 4
## How much of its own colour the stew gives off.
const STEW_GLOW := 0.45
const PUFFS_POT := 2
const PUFFS_LADLE := 2
const PUFFS_SPLASH := 3
## An instance that is not drawn: shrunk to nothing.
const HIDDEN := Transform3D(
	Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001), Vector3.ZERO
)

var reduced_motion := false

var _bowls: MultiMesh
var _puddles: MultiMesh
var _drops: MultiMesh
var _chunks: MultiMesh
var _steam: MultiMesh
var _road := PackedVector3Array()
var _from := Vector3.ZERO
var _spots: Array[Transform3D] = []
var _flight := -1.0
var _stay := 0.0
var _clock := 0.0
var _game := 0
var _food: Array[MultiMeshInstance3D] = []
# what each MultiMesh was last given: the dummy renderer of the tests cannot be read back
var _placed: Dictionary[MultiMesh, Array] = {}


func _init(model: CookModel = null) -> void:
	_steam = _many(
		CookMeshes.puff(), CookMeshes.steam_paint(), PUFFS_POT + PUFFS_LADLE + 3 * PUFFS_SPLASH
	)
	if model == null or not ResourceLoader.exists(FOOD):
		return
	var food := (load(FOOD) as PackedScene).instantiate()
	var parts := {}
	for part in food.find_children("*", "MeshInstance3D", true, false):
		parts[String(part.name)] = (part as MeshInstance3D).mesh
	food.free()
	var texture := model.colour_map()
	var paint := PaperLook.material("painted_map").duplicate() as ShaderMaterial
	paint.set_shader_parameter("colour_map", texture)
	var gloss := StandardMaterial3D.new()
	gloss.albedo_texture = texture
	gloss.roughness = 0.3
	gloss.metallic_specular = 0.45
	# it keeps the light orange of the stew in the pot, whatever the shade on the road
	gloss.emission_enabled = true
	gloss.emission_texture = texture
	gloss.emission_energy_multiplier = STEW_GLOW
	gloss.vertex_color_use_as_albedo = true
	var spill := gloss.duplicate() as StandardMaterial3D
	spill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	var uv := CookMeshes.stew_uv(parts["puddle"] as Mesh)
	_bowls = _many(parts["bowl"] as Mesh, paint, 3)
	_chunks = _many(parts["cube"] as Mesh, gloss, 3 * CHUNKS)
	_drops = _many(CookMeshes.drop(uv), gloss, 3 * DROPS)
	_puddles = _many(CookMeshes.puddle(uv), spill, 3)
	for node: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", false, false):
		if node.multimesh != _steam:
			_food.append(node)
	_show_food(false)


## The road the stew falls on: its middle line in the world, on its surface.
func set_road(points: PackedVector3Array) -> void:
	_road = points


## Throws the food from where the ladle is to `target` in the world, where the pools stay
## `stay` seconds; `model` is the Cook at the release pose. The sim says both.
func toss(model: CookModel, target: Vector3, stay: float) -> void:
	if _bowls == null or _road.size() < 2 or not model.loaded():
		return
	_from = model.transform * model.carried("ladle", LADLE_BOWL)
	_spots = CookLanding.spots(_road, target, model.position)
	_stay = stay
	_flight = 0.0


## Whether thrown food is still in the air or on the road.
func throwing() -> bool:
	return _flight >= 0.0


## Takes all of it away, for a new game.
func reset() -> void:
	_flight = -1.0
	_clock = 0.0
	for many: MultiMesh in _placed:
		for i in many.instance_count:
			_hide(many, i)
	_show_food(false)


## Moves the effects on by `seconds` of game time, steam over `model`'s pot and full ladle.
func advance(model: CookModel, seconds: float) -> void:
	if _game != model.games:
		_game = model.games
		reset()
	if not model.loaded():
		return
	_clock += seconds
	var rim := model.transform * model.carried("pot", POT_RIM)
	for i in PUFFS_POT:
		_wisp(i, rim, float(i) / PUFFS_POT, 0.42, 1.0)
	var full := model.soup_level()
	var soup := model.transform * model.carried("soup", SOUP_TOP)
	for i in PUFFS_LADLE:
		_wisp(
			PUFFS_POT + i,
			soup,
			float(i) / PUFFS_LADLE + 0.25,
			0.22,
			0.6 * full if full > 0.25 else 0.0
		)
	# between throws the food is not drawn and nothing of it is written
	if _flight < 0.0:
		return
	_flight += seconds
	if _flight > DELAY[2] + FLIGHT_SECONDS + _stay:
		_flight = -1.0
	_show_food(throwing())
	for i in 3:
		var t := _flight - DELAY[i] if _flight >= 0.0 else -1.0
		_bowl(i, t)
		_splash(i, t - FLIGHT_SECONDS if t >= 0.0 else -1.0)


## Where a bowl is a share `u` of its flight: a high arc from `from` to `to`.
static func bowl_at(from: Vector3, to: Vector3, u: float) -> Vector3:
	return from.lerp(to, u) + Vector3.UP * ARC * 4.0 * u * (1.0 - u)


## How a bowl is turned in flight, thrown towards `along`: it tips as it goes, but not under
## Reduce motion.
static func bowl_turn(along: Vector3, u: float, reduced: bool) -> Basis:
	var turn := Basis(Vector3.UP, atan2(-along.z, along.x))
	return turn if reduced else turn * Basis(Vector3.BACK, -u * SPIN * 0.5)


## A pool `after` seconds from landing: how far it has spread, how high it stands and how solid
## it is. Under Reduce motion it lies whole and flat at once.
static func splash_shape(after: float, stay: float, reduced: bool) -> Vector3:
	var spread := 1.0 if reduced else 0.45 + 0.55 * smoothstep(0.0, 0.18, after)
	var swell := 1.0 if reduced else 1.0 + 1.4 * (1.0 - smoothstep(0.0, 0.3, after))
	return Vector3(spread, 0.09 * swell, 1.0 - smoothstep(stay - FADE_SECONDS, stay, after))


## Drop `d` of splash `i` at `spot`: it flies out and lies flat, or lies there at once.
static func drop_at(
	spot: Transform3D, i: int, d: int, after: float, stay: float, reduced: bool
) -> Transform3D:
	var scatter := Vector2(_chance(i, d, 1) - 0.5, _chance(i, d, 2) - 0.5)
	var far := scatter * Vector2(CookLanding.PUDDLE_ALONG * 3.0, CookLanding.PUDDLE_ACROSS * 2.0)
	var u := 1.0 if reduced else clampf(after / (0.3 + 0.3 * _chance(i, d, 3)), 0.0, 1.0)
	var up := (0.25 + 0.4 * _chance(i, d, 4)) * 4.0 * u * (1.0 - u)
	var at := spot.origin + (spot.basis.x * far.x + spot.basis.z * far.y) * u
	var size := (0.6 + 0.8 * _chance(i, d, 5)) * splash_shape(after, stay, reduced).z
	var shape := Vector3(size, size * (1.0 if u < 1.0 else 0.4), size) * 0.036
	return Transform3D(Basis.from_scale(shape), at + Vector3.UP * (CookLanding.LIFT + up))


## Chunk `c` of splash `i` at `spot`: it tumbles out, or lies there at once.
static func chunk_at(
	spot: Transform3D, i: int, c: int, after: float, stay: float, reduced: bool
) -> Transform3D:
	var scatter := Vector2(_chance(i, c, 6) - 0.5, _chance(i, c, 7) - 0.5)
	var far := scatter * Vector2(CookLanding.PUDDLE_ALONG * 1.6, CookLanding.PUDDLE_ACROSS * 1.1)
	var u := 1.0 if reduced else clampf(after / 0.3, 0.0, 1.0)
	var fade := splash_shape(after, stay, reduced).z
	var up := CookLanding.LIFT + 0.3 * 4.0 * u * (1.0 - u) + 0.06 * fade
	var at := spot.origin + (spot.basis.x * far.x + spot.basis.z * far.y) * u + Vector3.UP * up
	var spin := Basis(Vector3(1, 1, 0).normalized(), u * SPIN * _chance(i, c, 8))
	return Transform3D(spin.scaled(Vector3.ONE * (0.9 + 0.5 * _chance(i, c, 9)) * fade), at)


func _bowl(i: int, t: float) -> void:
	if t < 0.0 or t >= FLIGHT_SECONDS:
		_hide(_bowls, i)
		return
	var u := t / FLIGHT_SECONDS
	var turn := bowl_turn(_spots[i].basis.x, u, reduced_motion)
	var at := bowl_at(_from, _spots[i].origin, u)
	_put(_bowls, i, Transform3D(turn.scaled(Vector3.ONE * 2.0), at))


func _splash(i: int, after: float) -> void:
	if after < 0.0 or after >= _stay:
		_hide(_puddles, i)
		for d in DROPS:
			_hide(_drops, i * DROPS + d)
		for c in CHUNKS:
			_hide(_chunks, i * CHUNKS + c)
		for p in PUFFS_SPLASH:
			_hide(_steam, PUFFS_POT + PUFFS_LADLE + i * PUFFS_SPLASH + p)
		return
	var shape := splash_shape(after, _stay, reduced_motion)
	_put(_puddles, i, CookLanding.pool(_spots[i], i, shape.x, shape.y))
	_puddles.set_instance_color(i, Color(Color.WHITE, shape.z))
	for d in DROPS:
		_put(_drops, i * DROPS + d, drop_at(_spots[i], i, d, after, _stay, reduced_motion))
	for c in CHUNKS:
		_put(_chunks, i * CHUNKS + c, chunk_at(_spots[i], i, c, after, _stay, reduced_motion))
	var centre := _spots[i].origin + Vector3.UP * CookLanding.LIFT
	for p in PUFFS_SPLASH:
		var k := PUFFS_POT + PUFFS_LADLE + i * PUFFS_SPLASH + p
		var age := clampf((after - 0.1 * p) / 1.1, 0.0, 1.0)
		if age <= 0.0 or age >= 1.0 or reduced_motion:
			_hide(_steam, k)
			continue
		var at := centre + _spots[i].basis.x * (p - 1) * 0.16 + Vector3.UP * (0.1 + age * 0.55)
		var size := 0.7 + 1.1 * age
		_put(_steam, k, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
		_steam.set_instance_color(k, Color(Color.WHITE, 1.0 - age))


## One puff of the steam that rises from `from`; `strength` 0 hides it.
func _wisp(i: int, from: Vector3, phase: float, rise: float, strength: float) -> void:
	# under reduced motion one puff stands still over each
	var still := reduced_motion and i != 0 and i != PUFFS_POT
	if strength <= 0.0 or still:
		_hide(_steam, i)
		return
	var share := 0.35 if reduced_motion else fposmod(_clock / 1.8 + phase, 1.0)
	var sway := 0.0 if reduced_motion else sin((share + phase) * TAU) * 0.05
	var at := from + Vector3(sway, 0.07 + share * rise, 0.0)
	var size := (0.45 + share * 0.8) * strength
	_put(_steam, i, Transform3D(Basis.from_scale(Vector3.ONE * size), at))
	_steam.set_instance_color(i, Color(Color.WHITE, 1.0 - share * share))


func _many(mesh: Mesh, paint: Material, count: int) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = mesh
	many.instance_count = count
	var placed: Array[Transform3D] = []
	placed.resize(count)
	_placed[many] = placed
	for i in count:
		many.set_instance_color(i, Color.WHITE)
		_hide(many, i)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# instances move across the board: never cull them by the first frame's bounds
	node.custom_aabb = AABB(Vector3(-100, -20, -100), Vector3(200, 40, 200))
	add_child(node)
	return many


func _put(many: MultiMesh, i: int, to: Transform3D) -> void:
	many.set_instance_transform(i, to)
	_placed[many][i] = to


func _hide(many: MultiMesh, i: int) -> void:
	_put(many, i, HIDDEN)


func _show_food(on: bool) -> void:
	for node in _food:
		node.visible = on


## A fixed scatter value in [0, 1) for splash `i`, piece `n`, use `k`.
static func _chance(i: int, n: int, k: int) -> float:
	return fposmod(sin(float(i * 71 + n * 13 + k * 37) * 12.9898) * 43758.5453, 1.0)
