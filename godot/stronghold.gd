## The stronghold greybox: runs the game by the frame, sends the player's taps as commands and
## hands the state to the views. Run it alone with
## `godot --path godot res://stronghold.tscn -- --seed=7`.
extends Node3D

const RULES := preload("res://content/stronghold/rules.gd")
const HOME_SCENE := "res://main.tscn"
## A finger held on the ground sends the Knight again this often, in seconds.
const HOLD_SECONDS := 0.2
const SEEDS := 1000000

var _state: StrongholdState
var _clock := Clock.new()
var _speed := GameSpeed.new()
var _chosen: StrongholdBuilding = null
var _held := false
var _held_for := 0.0
var _pixel := Vector2.ZERO

@onready var _ground: OpenGround = $Ground
@onready var _buildings: BuildingsView = $Buildings
@onready var _units: StrongholdUnitsView = $Units
@onready var _shots: ShotsView = $Shots
@onready var _camera: FollowCamera = $Camera
@onready var _hud: StrongholdHud = $Hud/Hud


func _ready() -> void:
	var asked: Variant = LaunchArgs.seed_value(OS.get_cmdline_user_args())
	_start(asked if asked is int else int(Time.get_unix_time_from_system()) % SEEDS)
	_hud.build_chosen.connect(_on_build_chosen)
	_hud.closed.connect(_choose.bind(null))
	_hud.night_called.connect(_send.bind(StrongholdCommand.start_night))
	_hud.whirl_called.connect(_send.bind(StrongholdCommand.whirl))
	_hud.map_toggled.connect(_on_map_toggled)
	_hud.left.connect(func() -> void: get_tree().change_scene_to_file(HOME_SCENE))
	_hud.play_again.connect(func() -> void: get_tree().reload_current_scene())
	_hud.speed_bar.pause_toggled.connect(_on_pause_toggled)
	_hud.speed_bar.speed_chosen.connect(_on_speed_chosen)


func _exit_tree() -> void:
	BoardSpace.reset()


func _process(delta: float) -> void:
	_hold(delta)
	# time stands still while the player chooses what to build
	var ticks := 0
	if not _speed.paused and _chosen == null:
		ticks = _clock.advance(delta, _speed.speed)
	for i in ticks:
		Stronghold.tick(_state)
		_show_events()
	var alpha := _clock.accumulator / Stronghold.TICK_SECONDS
	_units.update(_state, alpha, ticks * Stronghold.TICK_SECONDS)
	_shots.update(ticks * Stronghold.TICK_SECONDS)
	_buildings.sync(_state, _chosen.id if _chosen != null else -1)
	_hud.show_state(_state, _chosen)
	_camera.follow(BoardSpace.point_to_world(_state.knight.x, _state.knight.y), delta)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pixel = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pixel = event.position
		_held = false
		if event.pressed:
			_tap()


func _start(seed: int) -> void:
	_state = Stronghold.create(seed)
	BoardSpace.use_map(_state.map.cols, _state.map.rows)
	_ground.show_map(_state.map)
	_camera.follow(BoardSpace.point_to_world(_state.knight.x, _state.knight.y), 0.0, true)


## A tap chooses the building under it, or sends the Knight there. On the map everything is too
## small to build with a thumb, so there a tap only sends the Knight.
func _tap() -> void:
	var site: StrongholdBuilding = null
	if not _camera.overview:
		var from := _camera.project_ray_origin(_pixel)
		site = SitePicker.along(_state, from, _camera.project_ray_normal(_pixel))
	_choose(site)
	if site == null:
		_held = true
		_held_for = HOLD_SECONDS


func _hold(delta: float) -> void:
	_held_for += delta
	if not _held or _held_for < HOLD_SECONDS:
		return
	_held_for = 0.0
	var point := _camera.cell_point(_pixel)
	if point.is_finite():
		Stronghold.submit(_state, StrongholdCommand.move(point))


func _choose(site: StrongholdBuilding) -> void:
	_chosen = site


func _send(make: Callable) -> void:
	Stronghold.submit(_state, make.call())


func _on_build_chosen(type: StringName) -> void:
	Stronghold.submit(_state, StrongholdCommand.build(_chosen.id, type))
	_choose(null)


func _on_map_toggled() -> void:
	_camera.overview = not _camera.overview
	_choose(null)


func _on_pause_toggled() -> void:
	_speed.toggle_pause()
	_hud.speed_bar.show_speed(_speed)


func _on_speed_chosen(speed: int) -> void:
	_speed.choose(speed)
	_hud.speed_bar.show_speed(_speed)


func _show_events() -> void:
	for event in _state.events:
		if event.kind != StrongholdEvent.Kind.SHOT:
			continue
		var site := StrongholdBuildings.find(_state, event.id)
		var target := _units.foes.hit_at(event.amount)
		if target.is_finite():
			_buildings.fire(event.id, target)
			var kind := ShotsView.kind_for(site.type)
			var splash: float = RULES.SHOOTERS[site.type].splash
			_shots.add_shot(_buildings.muzzle(site), target, splash, kind, site.level - 1)
