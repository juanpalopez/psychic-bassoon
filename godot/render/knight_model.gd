## The Knight of Cardboard's animated model (#334): picks a clip from the state of the hero the
## game holds, turns the model the way it walks or strikes, and moves the clip by game time, so
## it keeps up at 2x and 3x and stands still while paused. It only reads the hero.
class_name KnightModel
extends Node3D

const MODEL := "res://assets/models/heroes/knight_of_cardboard.glb"
## The model is one metre tall, so this is also how tall he stands.
const SCALE := 1.3 * UnitSize.DRAWN
const LOOPS: Array[String] = ["idle", "run", "attack"]
## Seconds into the attack clip at which the blade lands; the game's blow falls on that pose.
const HIT_SECONDS := 11.0 / 24.0
## Radians a second the knight turns.
const TURN_SPEED := 14.0
const MIN_STEP := 1e-4
## The game lets the hero strike across the road band; the knight steps in to this many cells
## from the foe, at this speed (cells a second), so the blade reaches it. Drawing only.
const STAND_OFF := 0.9 * UnitSize.DRAWN
const STEP_IN_SPEED := 7.0
## A foe felled in one blow is gone the tick it is met: the swing starts this long before the
## blade lands, and a second such foe within the first moment of a swing shares it.
const WIND_UP := 0.1
const SHARED_SWING := 0.25
## Seconds a fallen knight stays in view after the fall clip.
const LIE_SECONDS := 0.6

var clip := ""
## Where the knight looks, as a turn around the vertical axis.
var facing := 0.0
## How far the knight is drawn from where the game has it, in cells.
var step_in := Vector2.ZERO

var _names: Dictionary = {}
var _player: AnimationPlayer
var _time := 0.0
var _hero: Hero
# a swing at a foe that fell in one blow: whether it plays, and where the foe stood
var _swinging := false
var _swing_at := Vector2.ZERO
# the foe it held at the last call
var _held: Foe
# and where that foe was drawn (cells)
var _held_at := Vector2.ZERO
var _was_alive := true
var _was_at := Vector2.ZERO
var _was_ready_in := 0.0


## `path` and `clips` (this script's clip names to the model's) show another hero with the same
## behaviour; an empty path shows no model.
func _init(path: String = MODEL, clips: Dictionary = {}) -> void:
	_names = clips
	if not ResourceLoader.exists(path):
		return
	var model := (load(path) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * SCALE
	add_child(model)
	_paint(model)
	_player = StopMotion.player_of(model)
	var loops: Array[String] = []
	for loop in LOOPS:
		loops.append(_names.get(loop, loop))
	StopMotion.prepare(_player, loops)
	# the clip is moved by hand, and a bone a clip leaves out goes back to its rest
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.deterministic = true


## Gives the model's one mesh the valley's painted paper, with its own colour map.
func _paint(model: Node3D) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var imported := mesh.mesh.surface_get_material(0) as BaseMaterial3D
		if imported == null or imported.albedo_texture == null:
			mesh.mesh = PaperLook.dress(mesh.mesh)
			continue
		var paint := PaperLook.material("painted_map").duplicate() as ShaderMaterial
		paint.set_shader_parameter("colour_map", imported.albedo_texture)
		mesh.material_override = paint


func loaded() -> bool:
	return _player != null


## The turn that makes a model looking along +X look along `step` (cells, columns then rows).
static func turn_to(step: Vector2) -> float:
	return atan2(-step.y, step.x)


## Where in the attack clip a fighter is, `cooldown` seconds before its next blow: the blade
## lands exactly when the game deals the damage.
static func strike_time(cooldown: float, interval: float, length: float) -> float:
	var share := 1.0 - clampf(cooldown / interval, 0.0, 1.0)
	return fposmod(HIT_SECONDS + share * length, length)


## The hero felled a foe standing at `at` in one blow: swings once at it.
func strike_down(at: Vector2) -> void:
	_swing_at = at
	var begin := HIT_SECONDS - WIND_UP
	if _swinging and _time < begin + SHARED_SWING:
		return
	_swinging = true
	_start("attack")
	_time = begin


## Shows `hero`, `game_seconds` later than the last call; `foe` is the one it holds, or null,
## and `foe_seen` where that foe is drawn (cells; `Vector2.INF` for where the game has it).
func show_hero(hero: Hero, foe: Foe, game_seconds: float, foe_seen := Vector2.INF) -> void:
	var at := Vector2(hero.x, hero.y)
	if hero != _hero:
		_forget(hero, at)
	var step := at - _was_at
	_time += game_seconds
	if hero.alive != _was_alive:
		_start("fall" if not hero.alive else "rise")
		_swinging = false
		if hero.alive:
			step_in = Vector2.ZERO
	elif hero.alive:
		if hero.ability_cooldown > _was_ready_in:
			_start("whirl")
		if foe != null or not hero.path.is_empty() or _time >= _length():
			_swinging = false
		elif clip == "attack" and _held != null and not _held.alive:
			# the last blow felled it: the swing runs on to its end
			_swinging = true
			_swing_at = _held_at
		var reach := Vector2.ZERO
		if foe != null:
			_held_at = foe_seen if foe_seen.is_finite() else Vector2(foe.x, foe.y)
			reach = _held_at - at
		elif _swinging:
			reach = _swing_at - at
		if reach != Vector2.ZERO:
			step = reach
		var close_in := reach.limit_length(maxf(0.0, reach.length() - STAND_OFF))
		step_in = step_in.move_toward(close_in, STEP_IN_SPEED * game_seconds)
		if step.length() > MIN_STEP:
			facing = rotate_toward(facing, turn_to(step), TURN_SPEED * game_seconds)
		# a spin plays to its end; so does a rise, unless the knight walks off
		var busy := clip in ["whirl", "rise"] and _time < _length()
		if not hero.path.is_empty() and clip != "whirl":
			busy = false
		if not busy and not _swinging:
			_start(clip_for(hero, foe), false)
	if clip == "attack" and foe != null:
		_time = strike_time(hero.cooldown, hero.interval, _length())
	_held = foe
	_was_alive = hero.alive
	_was_at = at
	_was_ready_in = hero.ability_cooldown
	rotation.y = facing
	position = Vector3(step_in.x, 0.0, step_in.y)
	visible = hero.alive or _time < _length() + LIE_SECONDS
	_pose()


## The looping clip for a standing hero: strike while it holds a foe, run while it walks.
static func clip_for(hero: Hero, foe: Foe) -> String:
	if foe != null:
		return "attack"
	return "idle" if hero.path.is_empty() else "run"


func _forget(hero: Hero, at: Vector2) -> void:
	_hero = hero
	_was_alive = hero.alive
	_was_at = at
	_was_ready_in = hero.ability_cooldown
	# a new game: it looks at the player
	facing = -PI / 2.0
	step_in = Vector2.ZERO
	_swinging = false
	_held = null
	_start("idle")


func _start(next: String, again: bool = true) -> void:
	if next != clip or again:
		clip = next
		_time = 0.0


func _length() -> float:
	return _player.get_animation(_names.get(clip, clip)).length if loaded() else 1.0


func _pose() -> void:
	if not loaded():
		return
	var shown: String = _names.get(clip, clip)
	if _player.current_animation != shown:
		_player.play(shown)
	var loops := clip in LOOPS
	_player.seek(fposmod(_time, _length()) if loops else minf(_time, _length()), true)
