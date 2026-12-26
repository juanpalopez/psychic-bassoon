## The stronghold greybox: runs the game by the frame, sends the player's taps as commands and
## hands the state to the views. Run it alone with
## `godot --path godot res://stronghold.tscn -- --seed=7`.
extends Node3D

const RULES := preload("res://content/stronghold/rules.gd")
const HOME_SCENE := "res://main.tscn"
const SEEDS := 1000000
const NOWHERE := Vector2i(-1, -1)

var _state: StrongholdState
var _clock := Clock.new()
var _speed := GameSpeed.new()
var _chosen: StrongholdBuilding = null
## What the player is about to put up, or empty, and the last cell of the wall being drawn.
var _placing: StringName = &""
var _drawn_to := NOWHERE
## The cell under the pointer while a building is in hand.
var _aimed_at := NOWHERE
## Whether taps on the ground and on foes are orders to the Knight.
var _selected := true
## Whether the finger that is down gave such an order, so that holding it repeats it.
var _leading := false

@onready var _ground: OpenGround = $Ground
@onready var _buildings: BuildingsView = $Buildings
@onready var _ghost: PlacingView = $Placing
@onready var _units: StrongholdUnitsView = $Units
@onready var _shots: ShotsView = $Shots
@onready var _camera: FollowCamera = $Camera
@onready var _hud: StrongholdHud = $Hud/Hud
@onready var _controls: ValleyInput = $Controls


func _ready() -> void:
	var asked: Variant = LaunchArgs.seed_value(OS.get_cmdline_user_args())
	_start(asked if asked is int else int(Time.get_unix_time_from_system()) % SEEDS)
	_hud.placing_called.connect(_on_placing_called)
	_hud.upgrade_called.connect(_on_upgrade_called)
	_hud.removal_called.connect(_on_removal_called)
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
	_controls.moved.connect(_on_moved)
	_controls.released.connect(_on_released)
	_controls.building_called.connect(_on_building_called)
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
	if _speed.paused:
		Stronghold.settle(_state)
	var alpha := _clock.accumulator / Stronghold.TICK_SECONDS
	_units.update(_state, alpha, ticks * Stronghold.TICK_SECONDS, _selected)
	_shots.update(ticks * Stronghold.TICK_SECONDS)
	_buildings.sync(_state, _chosen)
	if _ghost.visible:
		_ghost.show_at(_state, _placing, _aimed_at)
	_hud.show_state(_state, _chosen, _selected, _placing)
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
	if _placing != &"":
		_on_moved(pixel, true)
		return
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
	if _chosen == null and _placing == &"":
		_selected = false
	_choose(null)


func _choose(site: StrongholdBuilding) -> void:
	_chosen = site
	_placing = &""
	_ghost.visible = false


func _send(make: Callable) -> void:
	Stronghold.submit(_state, make.call())


## The building stays open for the next upgrade.
func _on_upgrade_called() -> void:
	Stronghold.submit(_state, StrongholdCommand.upgrade(_chosen.id))


func _on_removal_called() -> void:
	Stronghold.submit(_state, StrongholdCommand.remove(_chosen.id))
	_choose(null)


## Takes a building in hand to put up, or puts it away when it was already.
func _on_placing_called(type: StringName) -> void:
	var again := type == _placing
	_choose(null)
	if not again:
		_placing = type
		_drawn_to = NOWHERE
		_camera.overview = false


func _on_building_called(number: int) -> void:
	var types := StrongholdHud.buildings()
	if number <= types.size():
		_on_placing_called(types[number - 1])


## Shows where the building would stand; a wall goes up along the way of the finger.
func _on_moved(pixel: Vector2, down: bool) -> void:
	var point := _camera.cell_point(pixel)
	if _placing == &"" or not point.is_finite():
		return
	var cell := PlacingView.cell_for(_placing, point)
	_aimed_at = cell
	_ghost.show_at(_state, _placing, cell)
	if _placing != &"wall" or not down:
		_drawn_to = NOWHERE
		return
	if _drawn_to == NOWHERE:
		_drawn_to = cell
	for passed in Geometry2D.bresenham_line(_drawn_to, cell):
		_place(passed)
	_drawn_to = cell


## Everything but a wall goes up where the finger lets go.
func _on_released(pixel: Vector2) -> void:
	_drawn_to = NOWHERE
	var point := _camera.cell_point(pixel)
	if _placing == &"" or _placing == &"wall" or not point.is_finite():
		return
	if _place(PlacingView.cell_for(_placing, point)):
		_choose(null)


func _place(cell: Vector2i) -> bool:
	var refusal := StrongholdBuildings.refusal_to_place(_state, _placing, cell)
	if refusal == StrongholdEvent.Refusal.NONE:
		Stronghold.submit(_state, StrongholdCommand.place(_placing, cell))
	return refusal == StrongholdEvent.Refusal.NONE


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
		if site == null:
			continue
		var target := _units.foes.hit_at(event.amount)
		if target.is_finite():
			_buildings.fire(event.id, target)
			var kind := ShotsView.kind_for(site.type)
			var splash: float = RULES.SHOOTERS[site.type].splash
			_shots.add_shot(_buildings.muzzle(site), target, splash, kind, site.level - 1)
