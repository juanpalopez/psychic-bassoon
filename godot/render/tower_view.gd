## One tower standing on its cell: its papercraft model, a little bigger each tier, and a pip
## on top for each tier reached. The model's parts play stop-motion clips (`StopMotion`): an
## idle loop, and its action when the game says so (a shot for the shooting towers, the door
## for the Guard Tent). A tower whose look `aims` turns its `*_Aim` pivot (the empty above
## its Head, which no clip moves) to what it shot. It only draws; stats come from `content/`.
class_name TowerView
extends Node3D

const PIP_SIZE := 0.14
const PIP_GAP := 0.05
## A model grows by this share of its size at each tier (the box grows by the look's
## `height_per_level`).
const TIER_GROWTH := 0.12
## The clips that loop; every other clip plays once and the tower goes back to idling.
const LOOPS: Array[String] = ["idle"]
## Seconds a tower keeps its aim after a shot before it idles (and looks round) again.
const AIM_HOLD := 1.5
## A shot that comes before the last one's clip is over plays faster, up to this many times.
const MOST_HURRY := 4.0
## The paper puff at a barrel's mouth after a shot: how far it is spread at each pose, and the
## poses a second. Then it is folded away.
const PUFF: Array[float] = [0.8, 1.0, 0.55]
const PUFF_FPS := 24.0
## How far the Prism Spire's crystal sinks into its bud asleep, in the model's own size.
const SPIRE_SINK := 0.1
## How small the crystal is asleep, so that it fits into the bud.
const SPIRE_SMALL := 0.75
## How many times faster than the ring its bobbins turn on their pegs. A bobbin looks the same
## after half a turn, so an even number brings them to rest with the ring.
const REEL := -2.0
## The light round its crystal at work: how wide, and how high over the crystal's foot.
const HALO_SIZE := 1.6
const HALO_UP := 0.4

## The merged pip meshes by pip count.
static var _pip_meshes: Dictionary = {}

var tower_id := -1
## Whether the tower's beam holds a foe now.
var locked := false

var _height := 0.0
var _pip_count := 0
var _has_model := false
var _aims := false
var _player: AnimationPlayer
var _aim: Node3D
var _aim_left := 0.0
# seconds since the last shot
var _since_shot := INF
var _parts: Array[MeshInstance3D] = []
# the Prism Spire's: its motion, its two moving parts, and where they stand at work
var _spire: SpireMotion
var _head: Node3D
var _crystal: Node3D
var _halo: MeshInstance3D
var _head_rest := Basis.IDENTITY
var _crystal_rest := Vector3.ZERO
var _puffed := 0.0

@onready var _body: MeshInstance3D = $Body
@onready var _pips: Node3D = $Pips


## Puts the tower on its socket (at the middle of its block of `footprint` cells),
## standing on a tile whose top is `surface_top`.
func setup(tower: Tower, look: TowerLook, surface_top: float, footprint: int = 1) -> void:
	tower_id = tower.id
	var at := BoardSpace.footprint_centre(Vector2i(tower.col, tower.row), footprint)
	position = Vector3(at.x, surface_top, at.z)
	var material := StandardMaterial3D.new()
	material.albedo_color = look.body_colour
	_body.material_override = material
	var old := get_node_or_null("Model")
	if old != null:
		remove_child(old)
		old.queue_free()
	_player = null
	_aim = null
	_spire = null
	_parts = []
	_has_model = false
	var packed := ModelLoader.scene(look.model_path)
	var model := packed.instantiate() as Node3D if packed != null else null
	if model != null and ModelLoader.first_mesh(model) != null:
		# the owner's model, a little bigger each tier, standing on the tile
		var scale := look.model_scale * (1.0 + TIER_GROWTH * float(tower.level))
		model.name = "Model"
		model.scale = Vector3(scale, scale, scale)
		StopMotion.dress(model)
		# only the base casts a shadow: the moving parts would double their draw calls
		StopMotion.cast_shadows(model, "_Base")
		add_child(model)
		_parts = StopMotion.meshes(model)
		_puffed = 0.0
		for part in _parts:
			part.set_instance_shader_parameter("tier", tower.level)
		_has_model = true
		_height = ModelLoader.bounds(look.model_path).end.y * scale
		_body.mesh = null
		_aims = look.aims
		_aim = StopMotion.part(model, "_Aim")
		_player = StopMotion.player_of(model)
		if _player != null:
			StopMotion.prepare(_player, LOOPS, look.smooth)
			_play("idle")
		if look.spins:
			_find_spire(model)
	else:
		if model != null:
			model.free()
		_height = look.base_height + look.height_per_level * float(tower.level)
		var box := BoxMesh.new()
		box.size = Vector3(look.foot, _height, look.foot)
		_body.mesh = box
		_body.position.y = _height / 2.0
	_build_pips(tower.level + 1, look)


## How tall a tower of `level` is drawn with `look`, from the tile up: the model's
## height at its tier scale, or the box fallback's.
static func height_of(level: int, look: TowerLook) -> float:
	var box := ModelLoader.bounds(look.model_path)
	if box.size == Vector3.ZERO:
		return look.base_height + look.height_per_level * float(level)
	return box.end.y * look.model_scale * (1.0 + TIER_GROWTH * float(level))


## The tower shot at `target` (a world position): it turns to it, if it aims, and plays
## its shot.
func fire(target: Vector3) -> void:
	if _aims and _aim != null:
		var local := to_local(target)
		_aim.rotation.y = atan2(local.x, local.z)
	_aim_left = AIM_HOLD
	act("fire")
	if _player != null and _player.has_animation("fire"):
		var length := _player.get_animation("fire").length
		_player.speed_scale = hurry(length, _since_shot)
	_since_shot = 0.0
	_show_puff()


## How fast a shot's clip of `length` seconds plays when shots come every `gap` seconds: fast
## enough to end before the next one.
static func hurry(length: float, gap: float) -> float:
	return clampf(length / maxf(gap, 0.001), 1.0, MOST_HURRY)


## How far the puff is spread `since` seconds after a shot.
static func puff_at(since: float) -> float:
	var pose := floorf(since * PUFF_FPS + 1e-6)
	return PUFF[int(pose)] if pose < float(PUFF.size()) else 0.0


## Plays the model's `clip` from its start, when the model has it.
func act(clip: String) -> void:
	if _player != null and _player.has_animation(clip):
		_player.stop()
		_play(clip)


## The clip playing now ("" when there is none).
func clip() -> String:
	return _player.current_animation if _player != null else ""


## Whether the tower is drawn with its model (and not the box).
func has_model() -> bool:
	return _has_model


## Height of the body, from the tile up.
func body_height() -> float:
	return _height


func body_colour() -> Color:
	return (_body.material_override as StandardMaterial3D).albedo_color


func pip_count() -> int:
	return _pip_count


## Moves the clips on by `delta` seconds: a finished action goes back to idling once the
## tower has held its aim.
func advance(delta: float) -> void:
	if _spire != null:
		_spire.advance(delta, locked)
		_pose_spire()
	if _player == null:
		return
	_aim_left = maxf(_aim_left - delta, 0.0)
	_since_shot += delta
	_show_puff()
	if not _player.is_playing() and _aim_left <= 0.0:
		_play("idle")


func _process(delta: float) -> void:
	advance(delta)


func _play(clip_name: String) -> void:
	if _player.has_animation(clip_name):
		_player.speed_scale = 1.0
		_player.play(clip_name)


func _find_spire(model: Node3D) -> void:
	_head = StopMotion.part(model, "_Head")
	_crystal = StopMotion.part(model, "_Crystal")
	if _head == null or _crystal == null:
		return
	_spire = SpireMotion.new()
	_head_rest = _head.basis
	_crystal_rest = _crystal.position
	_halo = MeshInstance3D.new()
	_halo.name = "Halo"
	_halo.mesh = QuadMesh.new()
	_halo.material_override = PaperLook.material("crystal_halo")
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.scale = Vector3.ONE * HALO_SIZE
	_halo.extra_cull_margin = HALO_SIZE
	_halo.position = _crystal_rest + Vector3(0.0, HALO_UP, 0.0)
	model.add_child(_halo)
	_pose_spire()


func _pose_spire() -> void:
	_head.basis = Basis(Vector3.UP, deg_to_rad(_spire.turn)) * _head_rest
	var lift := _spire.jump - SPIRE_SINK * _spire.sunk
	_crystal.position = _crystal_rest + Vector3(0.0, lift, 0.0)
	# as much narrower as it is taller
	var thin := 1.0 / sqrt(_spire.stretch)
	var size := lerpf(1.0, SPIRE_SMALL, _spire.sunk)
	_crystal.scale = Vector3(thin, _spire.stretch, thin) * size
	_halo.visible = _spire.light > 0.0
	_halo.set_instance_shader_parameter("lit", _spire.light)
	for part in _parts:
		part.set_instance_shader_parameter("lit", _spire.light)
		part.set_instance_shader_parameter("beat", _spire.beat)
		part.set_instance_shader_parameter("reel", deg_to_rad(_spire.turn * REEL))


func _show_puff() -> void:
	var spread := puff_at(_since_shot)
	if spread == _puffed:
		return
	_puffed = spread
	for part in _parts:
		part.set_instance_shader_parameter("puff", spread)


## All the pips are one mesh that casts no shadow, so a tower's tier costs one draw.
func _build_pips(count: int, look: TowerLook) -> void:
	for child in _pips.get_children():
		_pips.remove_child(child)
		child.queue_free()
	_pip_count = count
	var material := StandardMaterial3D.new()
	material.albedo_color = look.pip_colour
	var pips := MeshInstance3D.new()
	pips.mesh = _pip_mesh(count)
	pips.material_override = material
	pips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pips.position = Vector3(0.0, _height + PIP_SIZE, 0.0)
	_pips.add_child(pips)


## `count` pips in a row, centred on the origin, built once for each count.
static func _pip_mesh(count: int) -> ArrayMesh:
	if not _pip_meshes.has(count):
		var cube := BoxMesh.new()
		cube.size = Vector3(PIP_SIZE, PIP_SIZE, PIP_SIZE)
		var tool := SurfaceTool.new()
		for i in count:
			var x := (float(i) - float(count - 1) / 2.0) * (PIP_SIZE + PIP_GAP)
			tool.append_from(cube, 0, Transform3D(Basis.IDENTITY, Vector3(x, 0.0, 0.0)))
		_pip_meshes[count] = tool.commit()
	return _pip_meshes[count]
