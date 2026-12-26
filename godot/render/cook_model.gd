## The Camp Cook's animated model (#631): picks a clip from the state of a hero, turns the way it
## walks or strikes, and moves the clip by game time. It only reads the hero. Nothing shows it
## yet: the Cook is not a hero in the sim, and #631 puts it in the hero's view.
class_name CookModel
extends Node3D

const MODEL := "res://assets/models/heroes/camp_cook_hero.glb"
const SCALE := KnightModel.SCALE
const LOOPS: Array[String] = ["idle", "run", "attack"]
## Seconds into the attack clip at which the ladle lands; the game's blow falls on that pose.
const HIT_SECONDS := 14.0 / 24.0
## Seconds into the splash clip at which the food leaves the ladle.
const RELEASE_SECONDS := 29.0 / 24.0
## Radians a second the Cook turns.
const TURN_SPEED := 14.0
## Seconds a fallen Cook stays in view after the fall clip.
const LIE_SECONDS := 0.6

var clip := ""
## Where the Cook looks, as a turn around the vertical axis.
var facing := 0.0
## Whether the food left the ladle during the last `show_hero`: the moment to throw it.
var threw := false
## Counts the heroes it has started over for: the effects clear when it changes.
var games := 0

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _colour_map: Texture2D
var _time := 0.0
var _hero: Hero
# the food of the throw now playing is still in the ladle
var _loaded_ladle := false
# a swing at a foe that fell: whether it plays, and where the foe stood (cells)
var _swinging := false
var _swing_at := Vector2.ZERO
# the foe it held at the last call, and where that foe was drawn (cells)
var _held: Foe
var _held_at := Vector2.ZERO
var _was_alive := true
var _was_at := Vector2.ZERO
var _was_ready_in := 0.0


func _init() -> void:
	if not ResourceLoader.exists(MODEL):
		return
	var model := (load(MODEL) as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * SCALE
	add_child(model)
	var mesh := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	mesh.material_override = paint_for(mesh)
	_colour_map = (mesh.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = StopMotion.player_of(model)
	StopMotion.prepare(_player, LOOPS)
	# the clip is moved by hand, and a bone a clip leaves out goes back to its rest
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.deterministic = true


## The valley's painted paper with the mesh's own colour map.
static func paint_for(mesh: MeshInstance3D) -> ShaderMaterial:
	var imported := mesh.mesh.surface_get_material(0) as BaseMaterial3D
	var paint := PaperLook.material("painted_map").duplicate() as ShaderMaterial
	paint.set_shader_parameter("colour_map", imported.albedo_texture)
	return paint


func loaded() -> bool:
	return _player != null


func length(of: String) -> float:
	return _player.get_animation(of).length if loaded() else 1.0


## Where a point of the model at rest (model metres) is now, in the model node's own space,
## carried by the bone `bone`.
func carried(bone: String, rest_point: Vector3) -> Vector3:
	if not loaded():
		return rest_point
	var i := _skeleton.find_bone(bone)
	var pose_now := _skeleton.get_bone_global_pose(i)
	var moved := pose_now * _skeleton.get_bone_global_rest(i).affine_inverse()
	# up from the skeleton to this node, so it holds outside the scene tree too
	var node: Node3D = _skeleton
	while node != self:
		moved = node.transform * moved
		node = node.get_parent() as Node3D
	return moved * rest_point


## How full the ladle is in the pose shown, 0 to 1 (the clips scale the `soup` bone).
func soup_level() -> float:
	if not loaded():
		return 0.0
	return _skeleton.get_bone_pose_scale(_skeleton.find_bone("soup")).y


## The model's colour map, which its food shares.
func colour_map() -> Texture2D:
	return _colour_map


## The hero felled a foe standing at `at` (cells) in one blow: swings once at it. A throw is not
## cut short for it.
func strike_down(at: Vector2) -> void:
	if clip == "splash" and _time < length(clip):
		return
	_swing_at = at
	var begin := HIT_SECONDS - KnightModel.WIND_UP
	if _swinging and _time < begin + KnightModel.SHARED_SWING:
		return
	_swinging = true
	_start("attack")
	_time = begin


## Shows `hero`, `game_seconds` later than the last call; `foe` is the one it holds, or null,
## and `foe_seen` where that foe is drawn (cells; `Vector2.INF` for where the game has it).
## A new use of the ability plays `splash`, which runs to its end.
func show_hero(hero: Hero, foe: Foe, game_seconds: float, foe_seen := Vector2.INF) -> void:
	var at := Vector2(hero.x, hero.y)
	if hero != _hero:
		_forget(hero, at)
	var step := at - _was_at
	_time += game_seconds
	if hero.alive != _was_alive:
		_start("rise" if hero.alive else "fall")
		_swinging = false
	elif hero.alive:
		if hero.ability_cooldown > _was_ready_in:
			_start("splash")
			_loaded_ladle = true
		if foe != null or not hero.path.is_empty() or _time >= length(clip):
			_swinging = false
		elif clip == "attack" and _held != null and not _held.alive:
			# the last blow felled it: the swing runs on to its end
			_swinging = true
			_swing_at = _held_at
		if foe != null:
			_held_at = foe_seen if foe_seen.is_finite() else Vector2(foe.x, foe.y)
			step = _held_at - at
		elif _swinging:
			step = _swing_at - at
		if not step.is_zero_approx():
			var want := KnightModel.turn_to(step)
			facing = rotate_toward(facing, want, TURN_SPEED * game_seconds)
		# a throw plays to its end; so does a rise, unless the Cook walks off
		var busy := clip in ["splash", "rise"] and _time < length(clip)
		# a long frame may step past the whole throw: the food still leaves the ladle
		busy = busy or (clip == "splash" and _loaded_ladle)
		if clip == "rise" and not hero.path.is_empty():
			busy = false
		if not busy and not _swinging:
			_start(KnightModel.clip_for(hero, foe), false)
	if clip == "attack" and foe != null:
		_time = KnightModel.strike_time(hero.cooldown, hero.interval, length(clip), HIT_SECONDS)
	threw = _loaded_ladle and clip == "splash" and _time >= RELEASE_SECONDS
	_loaded_ladle = _loaded_ladle and clip == "splash" and not threw
	_held = foe
	_was_alive = hero.alive
	_was_at = at
	_was_ready_in = hero.ability_cooldown
	rotation.y = facing
	visible = hero.alive or _time < length(clip) + LIE_SECONDS
	pose(clip, _time)


## Shows the clip `of` at `time` seconds; a looping clip wraps, the others hold their last pose.
func pose(of: String, time: float) -> void:
	clip = of
	if not loaded():
		return
	if _player.current_animation != of:
		_player.play(of)
	var end := length(of)
	_player.seek(fposmod(time, end) if of in LOOPS else minf(time, end), true)


func _forget(hero: Hero, at: Vector2) -> void:
	_hero = hero
	games += 1
	_was_alive = hero.alive
	_was_at = at
	_was_ready_in = hero.ability_cooldown
	# a new game: it looks at the player
	facing = -PI / 2.0
	_loaded_ladle = false
	_swinging = false
	_held = null
	_start("idle")


func _start(next: String, again: bool = true) -> void:
	if next != clip or again:
		clip = next
		_time = 0.0
