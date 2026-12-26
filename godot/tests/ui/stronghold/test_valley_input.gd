extends GutTest

var _controls: ValleyInput


func before_each() -> void:
	_controls = add_child_autofree(ValleyInput.new())
	_controls.set_process(false)
	watch_signals(_controls)


func after_each() -> void:
	for key: Key in [KEY_W, KEY_D, KEY_RIGHT]:
		_key(key, false)


func _key(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _click(down: bool, button := MOUSE_BUTTON_LEFT, finger := false) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = down
	event.position = Vector2(300.0, 200.0)
	event.device = InputEvent.DEVICE_ID_EMULATION if finger else 0
	_controls._unhandled_input(event)


func _finger(index: int, at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = at
	event.pressed = down
	_controls._input(event)


func test_keys_steer_and_letting_go_stops() -> void:
	_key(KEY_W, true)
	_controls._process(0.1)
	assert_signal_emitted_with_parameters(_controls, "steered", [Vector2.UP])
	_key(KEY_D, true)
	_key(KEY_RIGHT, true)
	_controls._process(0.1)
	_controls._process(0.1)
	assert_signal_emit_count(_controls, "steered", 2, "only a change is sent")
	var way: Vector2 = get_signal_parameters(_controls, "steered")[0]
	assert_almost_eq(way, Vector2(1.0, -1.0).normalized(), Vector2.ONE * 0.001)
	for key: Key in [KEY_W, KEY_D, KEY_RIGHT]:
		_key(key, false)
	_controls._process(0.1)
	assert_signal_emitted_with_parameters(_controls, "steered", [Vector2.ZERO])


func test_the_mouse_taps_at_once_and_holding_repeats() -> void:
	_click(true)
	assert_signal_emit_count(_controls, "tapped", 1)
	_controls._process(ValleyInput.HOLD_SECONDS)
	assert_signal_emitted_with_parameters(_controls, "held", [Vector2(300.0, 200.0)])
	_click(false)
	_controls._process(1.0)
	assert_signal_emit_count(_controls, "held", 1)
	assert_signal_emit_count(_controls, "tapped", 1)


func test_two_fingers_zoom_and_give_no_order() -> void:
	_finger(0, Vector2(100.0, 100.0), true)
	_click(true, MOUSE_BUTTON_LEFT, true)
	_finger(1, Vector2(200.0, 100.0), true)
	_controls._process(0.5)
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(300.0, 100.0)
	_controls._input(drag)
	assert_signal_emitted_with_parameters(_controls, "zoomed", [2.0])
	_finger(1, Vector2(300.0, 100.0), false)
	_click(false, MOUSE_BUTTON_LEFT, true)
	assert_signal_not_emitted(_controls, "tapped")


func test_a_quick_finger_taps_when_it_lifts() -> void:
	_click(true, MOUSE_BUTTON_LEFT, true)
	assert_signal_not_emitted(_controls, "tapped")
	_click(false, MOUSE_BUTTON_LEFT, true)
	assert_signal_emit_count(_controls, "tapped", 1)


func test_the_wheel_zooms_and_the_right_button_lets_go() -> void:
	_click(true, MOUSE_BUTTON_WHEEL_UP)
	assert_gt(float(get_signal_parameters(_controls, "zoomed")[0]), 1.0)
	_click(true, MOUSE_BUTTON_WHEEL_DOWN)
	assert_lt(float(get_signal_parameters(_controls, "zoomed")[0]), 1.0)
	_click(true, MOUSE_BUTTON_RIGHT)
	assert_signal_emitted(_controls, "let_go")


func test_a_drag_is_followed_and_a_pinch_never_lets_go_over_the_ground() -> void:
	_click(true)
	var move := InputEventMouseMotion.new()
	move.position = Vector2(320.0, 210.0)
	_controls._unhandled_input(move)
	assert_signal_emitted_with_parameters(_controls, "moved", [Vector2(320.0, 210.0), true])
	_click(false)
	assert_signal_emit_count(_controls, "released", 1)
	_finger(0, Vector2(100.0, 100.0), true)
	_click(true, MOUSE_BUTTON_LEFT, true)
	_finger(1, Vector2(200.0, 100.0), true)
	_click(false, MOUSE_BUTTON_LEFT, true)
	assert_signal_emit_count(_controls, "released", 1)


func test_the_number_keys_call_a_building() -> void:
	var event := InputEventKey.new()
	event.physical_keycode = KEY_3
	event.pressed = true
	_controls._unhandled_input(event)
	assert_signal_emitted_with_parameters(_controls, "building_called", [3])


func test_a_finger_that_may_still_pinch_draws_nothing() -> void:
	_click(true, MOUSE_BUTTON_LEFT, true)
	var move := InputEventMouseMotion.new()
	move.position = Vector2(305.0, 200.0)
	_controls._unhandled_input(move)
	assert_signal_emitted_with_parameters(_controls, "moved", [Vector2(305.0, 200.0), false])
	_controls._process(ValleyInput.FINGER_WAIT)
	_controls._unhandled_input(move)
	assert_signal_emitted_with_parameters(_controls, "moved", [Vector2(305.0, 200.0), true])
	_finger(0, Vector2(300.0, 200.0), true)
	_finger(1, Vector2(200.0, 100.0), true)
	assert_signal_emitted_with_parameters(_controls, "moved", [Vector2(305.0, 200.0), false])


func test_a_touch_the_system_takes_away_ends_the_stroke_and_is_no_tap() -> void:
	_click(true, MOUSE_BUTTON_LEFT, true)
	var lift := InputEventMouseButton.new()
	lift.button_index = MOUSE_BUTTON_LEFT
	lift.position = Vector2(300.0, 200.0)
	lift.canceled = true
	_controls._unhandled_input(lift)
	assert_signal_emitted_with_parameters(_controls, "moved", [Vector2(300.0, 200.0), false])
	assert_signal_not_emitted(_controls, "tapped")
	assert_signal_not_emitted(_controls, "released")


func test_a_tap_counts_where_the_finger_landed() -> void:
	_click(true, MOUSE_BUTTON_LEFT, true)
	var move := InputEventMouseMotion.new()
	move.position = Vector2(340.0, 200.0)
	_controls._unhandled_input(move)
	_controls._process(ValleyInput.FINGER_WAIT)
	assert_signal_emitted_with_parameters(_controls, "tapped", [Vector2(300.0, 200.0)])
