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

var _player: AnimationPlayer
var _time := 0.0
var _hero: Hero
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


## Where in the attack clip the Cook is, `cooldown` seconds before the next blow: the ladle
## lands exactly when the game deals the damage.
static func strike_time(cooldown: float, interval: float, length: float) -> float:
	var share := 1.0 - clampf(cooldown / interval, 0.0, 1.0)
	return fposmod(HIT_SECONDS + share * length, length)


func loaded() -> bool:
	return _player != null


func length(of: String) -> float:
	return _player.get_animation(of).length if loaded() else 1.0


## Shows `hero`, `game_seconds` later than the last call; `foe` is the one it holds, or null.
## A new use of the ability plays `splash`, which runs to its end.
func show_hero(hero: Hero, foe: Foe, game_seconds: float) -> void:
	var at := Vector2(hero.x, hero.y)
	if hero != _hero:
		_forget(hero, at)
	var step := at - _was_at
	_time += game_seconds
	if hero.alive != _was_alive:
		_start("rise" if hero.alive else "fall")
	elif hero.alive:
		if hero.ability_cooldown > _was_ready_in:
			_start("splash")
		if foe != null:
			step = Vector2(foe.x, foe.y) - at
		if not step.is_zero_approx():
			var want := KnightModel.turn_to(step)
			facing = rotate_toward(facing, want, TURN_SPEED * game_seconds)
		# a throw plays to its end; so does a rise, unless the Cook walks off
		var busy := clip in ["splash", "rise"] and _time < length(clip)
		if clip == "rise" and not hero.path.is_empty():
			busy = false
		if not busy:
			_start(KnightModel.clip_for(hero, foe), false)
	if clip == "attack" and foe != null:
		_time = strike_time(hero.cooldown, hero.interval, length(clip))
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
	_was_alive = hero.alive
	_was_at = at
	_was_ready_in = hero.ability_cooldown
	# a new game: it looks at the player
	facing = -PI / 2.0
	_start("idle")


func _start(next: String, again: bool = true) -> void:
	if next != clip or again:
		clip = next
		_time = 0.0
