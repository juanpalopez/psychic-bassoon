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
	_press(event)


func _press(event: InputEventMouseButton) -> void:
	var controls: ValleyInput = _scene.get_node("Controls")
	event.pressed = true
	controls._unhandled_input(event)
	event.pressed = false
	controls._unhandled_input(event)


func _button(words: String) -> Button:
	for button: Button in _hud.find_children("*", "Button", true, false):
		if button.text.begins_with(words) and not button.is_queued_for_deletion():
			return button
	return null


func test_a_tap_on_open_ground_sends_the_knight_there() -> void:
	var event := InputEventMouseButton.new()
	var camera: FollowCamera = _scene.get_node("Camera")
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = camera.unproject_position(BoardSpace.point_to_world(30.0, 23.0))
	_press(event)
	for i in 60:
		_scene._process(1.0 / 30.0)
	assert_almost_eq(Vector2(_state.knight.x, _state.knight.y), Vector2(30.0, 23.0), Vector2.ONE)


func test_time_goes_on_while_the_player_chooses_what_to_build() -> void:
	StrongholdKit.put(_state, &"spoolGuard")
	_tap(Vector2(29.0, 18.0))
	var before := _state.tick_count
	_scene._process(0.5)
	assert_gt(_state.tick_count, before)
	assert_true(_button("Whirl").is_visible_in_tree())
	assert_not_null(_button("Spool Guard\nUpgrade"))


func test_a_building_goes_up_where_the_player_taps_and_leaves_the_hand() -> void:
	_scene._process(0.1)
	_button("Spool Guard").pressed.emit()
	_tap(Vector2(34.5, 21.5))
	assert_eq(_scene._placing, &"spoolGuard", "the castle stands there")
	_tap(Vector2(29.0, 18.0))
	_scene._process(0.1)
	assert_eq(_state.sites[0].type, &"spoolGuard")
	assert_eq(Vector2(_state.sites[0].x, _state.sites[0].y), Vector2(29.0, 18.0))
	assert_eq(_scene._placing, &"")
	assert_true(_state.knight.path.is_empty())
	assert_not_null(_scene.get_node("Buildings").find_child("Tower", true, false))


func test_a_wall_goes_up_along_the_way_of_the_finger() -> void:
	_scene._on_building_called(1)
	var camera: FollowCamera = _scene.get_node("Camera")
	for x: float in [29.5, 33.5]:
		var seen := BoardSpace.point_to_world(x, 26.5)
		_scene._on_moved(camera.unproject_position(seen), true)
	_scene._process(0.1)
	assert_eq(_state.sites.size(), 5)
	assert_eq(_scene._placing, &"wall", "the wall stays in hand")
	_scene._on_let_go()
	assert_eq(_scene._placing, &"")
	assert_true(_scene._selected)


func test_a_removed_building_is_gone() -> void:
	StrongholdKit.put(_state, &"house")
	_tap(Vector2(29.0, 18.0))
	_scene._process(0.1)
	_button("Remove").pressed.emit()
	_scene._process(0.1)
	assert_true(_state.sites.is_empty())
	assert_null(_scene._chosen)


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
	event.position = camera.unproject_position(
		BoardSpace.point_to_world(_state.castle.x, _state.castle.y) + Vector3.UP * top
	)
	_press(event)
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


func test_a_tap_on_the_knight_lets_go_of_them_and_takes_them_back() -> void:
	_scene._process(0.0)
	var home := Vector2(_state.knight.x, _state.knight.y)
	_tap(home + Vector2(0.0, -0.3))
	assert_false(_scene._selected)
	_tap(home + Vector2(-5.0, 2.0))
	_scene._process(0.1)
	assert_true(_state.knight.path.is_empty(), "a tap on the ground is no order now")
	_tap(home + Vector2(0.0, -0.3))
	assert_true(_scene._selected)


func test_escape_closes_the_building_first_and_then_lets_go_of_the_knight() -> void:
	StrongholdKit.put(_state, &"spoolGuard")
	_tap(Vector2(29.0, 18.0))
	assert_not_null(_scene._chosen)
	var controls: ValleyInput = _scene.get_node("Controls")
	controls.let_go.emit()
	assert_null(_scene._chosen)
	assert_true(_scene._selected)
	controls.let_go.emit()
	assert_false(_scene._selected)


func test_a_tap_beside_an_open_building_only_closes_it() -> void:
	StrongholdKit.put(_state, &"spoolGuard")
	_tap(Vector2(29.0, 18.0))
	_tap(Vector2(33.0, 28.5))
	_scene._process(0.1)
	assert_null(_scene._chosen)
	assert_true(_state.knight.path.is_empty())


func test_a_tap_on_a_foe_sends_the_knight_after_it() -> void:
	StrongholdKit.do(_state, StrongholdCommand.start_night())
	var orc := StrongholdKit.foe_at(_state, &"corrugatedOrc", 40.5, 27.5)
	orc.hp = 1e6
	_scene._process(Stronghold.TICK_SECONDS * 1.01)
	_tap(Vector2(orc.x, orc.y))
	_scene._process(Stronghold.TICK_SECONDS * 1.01)
	assert_eq(_state.knight.target_id, orc.id)
	_scene._process(0.0)
	assert_true((_scene.get_node("Units") as StrongholdUnitsView).mark.visible)


func test_steering_moves_the_knight_and_takes_them_in_hand() -> void:
	_scene._selected = false
	(_scene.get_node("Controls") as ValleyInput).steered.emit(Vector2.LEFT)
	var from := _state.knight.x
	_scene._process(0.2)
	assert_lt(_state.knight.x, from)
	assert_true(_scene._selected)
