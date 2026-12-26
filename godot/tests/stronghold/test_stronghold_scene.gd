## The greybox scene as the player meets it: taps, buttons and the way in and out.
extends GutTest

const SCENE := preload("res://stronghold.tscn")
const MAIN := preload("res://main.tscn")

var _scene: Node3D
var _hud: StrongholdHud
var _state: StrongholdState


func before_each() -> void:
	_scene = add_child_autofree(SCENE.instantiate())
	_hud = _scene.get_node("Hud/Hud")
	_state = _scene._state


func _tap(cell: Vector2) -> void:
	var camera: FollowCamera = _scene.get_node("Camera")
	camera.follow(BoardSpace.point_to_world(cell.x, cell.y), 0.0, true)
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = camera.unproject_position(BoardSpace.point_to_world(cell.x, cell.y))
	event.pressed = true
	_scene._unhandled_input(event)
	event.pressed = false
	_scene._unhandled_input(event)


func _button(words: String) -> Button:
	for button: Button in _hud.find_children("*", "Button", true, false):
		if button.text.begins_with(words) and not button.is_queued_for_deletion():
			return button
	return null


func test_a_tap_on_open_ground_sends_the_knight_there() -> void:
	var event := InputEventMouseButton.new()
	var camera: FollowCamera = _scene.get_node("Camera")
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = camera.unproject_position(BoardSpace.point_to_world(30.0, 23.0))
	_scene._unhandled_input(event)
	for i in 60:
		_scene._process(1.0 / 30.0)
		if i == 0:
			event.pressed = false
			_scene._unhandled_input(event)
	assert_almost_eq(Vector2(_state.knight.x, _state.knight.y), Vector2(30.0, 23.0), Vector2.ONE)


func test_choosing_a_site_stops_time_and_offers_what_fits_there() -> void:
	_tap(Vector2(29.0, 18.0))
	var before := _state.tick_count
	_scene._process(0.5)
	assert_eq(_state.tick_count, before)
	assert_not_null(_button("Spool Guard"))
	assert_not_null(_button("Thimble Mortar"))
	assert_null(_button("House"))


func test_a_press_on_an_offer_builds_it_and_time_goes_on() -> void:
	_tap(Vector2(29.0, 18.0))
	_scene._process(0.1)
	_button("Spool Guard").pressed.emit()
	_scene._process(0.1)
	assert_eq(_state.sites[0].type, &"spoolGuard")
	assert_gt(_state.tick_count, 0)
	assert_not_null(_scene.get_node("Buildings").find_child("Tower", true, false))


func test_start_the_night_and_the_whirl_are_buttons() -> void:
	_button("Start the night").pressed.emit()
	_button("Whirl").pressed.emit()
	_scene._process(0.1)
	assert_eq(_state.phase, StrongholdState.Phase.NIGHT)
	assert_gt(_state.knight.whirl_wait, 0.0)
	assert_true(_button("Whirl").disabled)


func test_three_times_the_speed_runs_three_times_the_ticks() -> void:
	assert_eq(_ticks_in_ten_frames(), 10)
	_hud.speed_bar.speed_chosen.emit(3)
	assert_eq(_ticks_in_ten_frames(), 30)
	_hud.speed_bar.pause_toggled.emit()
	assert_eq(_ticks_in_ten_frames(), 0)


func _ticks_in_ten_frames() -> int:
	var before := _state.tick_count
	for i in 10:
		_scene._process(Stronghold.TICK_SECONDS * 1.01)
	return _state.tick_count - before


func test_the_castles_roof_opens_its_upgrade() -> void:
	_state.buttons = 1000
	var camera: FollowCamera = _scene.get_node("Camera")
	var top := BuildingsView.height_of(_state.castle) * 0.9
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = camera.unproject_position(
		BoardSpace.point_to_world(_state.castle.x, _state.castle.y) + Vector3.UP * top
	)
	_scene._unhandled_input(event)
	_scene._process(0.1)
	_button("Castle").pressed.emit()
	_scene._process(0.1)
	assert_eq(_state.castle.level, 2)


func test_on_the_map_a_tap_sends_the_knight_and_builds_nothing() -> void:
	_button("Map").pressed.emit()
	var camera: FollowCamera = _scene.get_node("Camera")
	assert_true(camera.overview)
	_tap(Vector2(29.0, 18.0))
	assert_null(_scene._chosen)


func test_the_view_draws_the_knight_foes_and_shots() -> void:
	StrongholdKit.do(_state, StrongholdCommand.start_night())
	var orc := StrongholdKit.foe_at(_state, &"corrugatedOrc", 38.5, 21.5)
	orc.hp = 1e6
	var shots: ShotsView = _scene.get_node("Shots")
	var most := 0
	for i in 40:
		_scene._process(Stronghold.TICK_SECONDS * 1.01)
		most = maxi(most, shots.visible_shots())
	var units: StrongholdUnitsView = _scene.get_node("Units")
	assert_true(units.foes.hit_at(orc.id).is_finite())
	assert_gt(most, 0)


func test_leaving_goes_to_the_menu_and_gives_todays_board_back() -> void:
	assert_gt(_hud.left.get_connections().size(), 0)
	assert_true(ResourceLoader.exists(_scene.HOME_SCENE))
	assert_eq(BoardSpace.size(), Vector2(_state.map.cols, _state.map.rows))
	remove_child(_scene)
	assert_ne(BoardSpace.size(), Vector2(_state.map.cols, _state.map.rows))
	add_child(_scene)


func test_the_end_of_the_game_offers_another() -> void:
	_state.outcome = StrongholdState.Outcome.WON
	_scene._process(0.0)
	assert_true(_button("Play again").is_visible_in_tree())


func test_the_menu_has_a_way_in() -> void:
	_scene.queue_free()
	var main: Node = add_child_autofree(MAIN.instantiate())
	var way_in: Button = main.get_node("Hud/Stronghold")
	assert_false(way_in.visible)
	(main.get_node("Hud/MenuButton") as Button).button_pressed = true
	assert_true(way_in.visible)
