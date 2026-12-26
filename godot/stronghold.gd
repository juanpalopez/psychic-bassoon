## The stronghold greybox: runs the game by the frame, sends the player's taps as commands and
## hands the state to the views. Run it alone with
## `godot --path godot res://stronghold.tscn -- --seed=7`.
extends Node3D

const RULES := preload("res://content/stronghold/rules.gd")
const HOME_SCENE := "res://main.tscn"
const SEEDS := 1000000

var _state: StrongholdState
var _clock := Clock.new()
var _speed := GameSpeed.new()
var _chosen: StrongholdBuilding = null
## Whether taps on the ground and on foes are orders to the Knight.
var _selected := true
## Whether the finger that is down gave such an order, so that holding it repeats it.
var _leading := false

@onready var _ground: OpenGround = $Ground
@onready var _buildings: BuildingsView = $Buildings
@onready var _units: StrongholdUnitsView = $Units
@onready var _shots: ShotsView = $Shots
@onready var _camera: FollowCamera = $Camera
@onready var _hud: StrongholdHud = $Hud/Hud
@onready var _controls: ValleyInput = $Controls


func _ready() -> void:
	var asked: Variant = LaunchArgs.seed_value(OS.get_cmdline_user_args())
	_start(asked if asked is int else int(Time.get_unix_time_from_system()) % SEEDS)
	_hud.build_chosen.connect(_on_build_chosen)
	_hud.closed.connect(_choose.bind(null))
	_hud.night_called.connect(_send.bind(StrongholdCommand.start_night))
	_hud.whirl_called.connect(_send.bind(StrongholdCommand.whirl))
	_hud.knight_called.connect(_on_knight_called)
	_hud.map_toggled.connect(_on_map_toggled)
	_hud.left.connect(func() -> void: get_tree().change_scene_to_file(HOME_SCENE))
	_hud.play_again.connect(func() -> void: get_tree().reload_current_scene())
	_hud.speed_bar.pause_toggled.connect(_on_pause_toggled)
	_hud.speed_bar.speed_chosen.connect(_on_speed_chosen)
	_controls.steered.connect(_on_steered)
	_controls.tapped.connect(_on_tapped)
	_controls.held.connect(_on_held)
	_controls.zoomed.connect(_camera.zoom_by)
	_controls.let_go.connect(_on_let_go)
	_controls.whirl_called.connect(_send.bind(StrongholdCommand.whirl))


func _exit_tree() -> void:
	BoardSpace.reset()


func _process(delta: float) -> void:
	var ticks := 0 if _speed.paused else _clock.advance(delta, _speed.speed)
	for i in ticks:
		Stronghold.tick(_state)
		_units.take(_state)
		_show_events()
	var alpha := _clock.accumulator / Stronghold.TICK_SECONDS
	_units.update(_state, alpha, ticks * Stronghold.TICK_SECONDS, _selected)
	_shots.update(ticks * Stronghold.TICK_SECONDS)
	_buildings.sync(_state, _chosen.id if _chosen != null else -1)
	_hud.show_state(_state, _chosen, _selected)
	_camera.follow(_units.knight_at(), delta)


func _start(seed: int) -> void:
	_state = Stronghold.create(seed)
	BoardSpace.use_map(_state.map.cols, _state.map.rows)
	_ground.show_map(_state.map)
	_camera.follow(BoardSpace.point_to_world(_state.knight.x, _state.knight.y), 0.0, true)


## A tap means the Knight, a foe, a building or the ground, in this order. On the map everything is
## too small for a thumb, so there a tap only sends the Knight.
func _on_tapped(pixel: Vector2) -> void:
	_leading = false
	var from := _camera.project_ray_origin(pixel)
	var normal := _camera.project_ray_normal(pixel)
	if not _camera.overview:
		var foe := _units.foe_under(from, normal) if _selected else -1
		if _state.knight.alive() and _units.knight_under(from, normal, foe):
			_selected = not _selected
			_choose(null)
			return
		if foe >= 0:
			Stronghold.submit(_state, StrongholdCommand.attack(foe))
			_choose(null)
			return
		var site := SitePicker.along(_state, from, normal)
		# with a building open, a tap beside it only closes it
		if site != null or _chosen != null:
			_choose(site)
			return
	_leading = _selected
	_on_held(pixel)


func _on_held(pixel: Vector2) -> void:
	var point := _camera.cell_point(pixel)
	if _leading and point.is_finite():
		Stronghold.submit(_state, StrongholdCommand.move(point))


## Steering takes the Knight in hand again.
func _on_steered(direction: Vector2) -> void:
	_selected = true
	_leading = false
	Stronghold.submit(_state, StrongholdCommand.steer(direction))


func _on_knight_called() -> void:
	_selected = not _selected


## Closes the open building, or lets go of the Knight when none is.
func _on_let_go() -> void:
	_leading = false
	if _chosen == null:
		_selected = false
	_choose(null)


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
