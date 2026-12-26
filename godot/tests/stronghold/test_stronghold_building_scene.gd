## Building in the greybox scene: in a paused game, and strokes of wall.
extends GutTest

const SCENE := preload("res://stronghold.tscn")

var _scene: Node3D
var _state: StrongholdState


func before_each() -> void:
	_scene = add_child_autofree(SCENE.instantiate())
	_state = _scene._state


func test_an_upgrade_pressed_in_a_paused_game_shows_at_once() -> void:
	_state.buttons = 1000
	_scene._on_pause_toggled()
	var ticks := _state.tick_count
	_scene._choose(_state.castle)
	_scene._on_upgrade_called()
	_scene._process(0.1)
	assert_eq(_state.castle.level, 2)
	assert_eq(_state.tick_count, ticks)


func test_a_wall_stroke_ended_by_a_second_finger_starts_afresh() -> void:
	_scene._on_placing_called(&"wall")
	var controls: ValleyInput = _scene.get_node("Controls")
	var camera: FollowCamera = _scene.get_node("Camera")
	camera.follow(BoardSpace.point_to_world(34.0, 26.5), 0.0, true)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.device = InputEvent.DEVICE_ID_EMULATION
	press.position = camera.unproject_position(BoardSpace.point_to_world(30.5, 26.5))
	press.pressed = true
	controls._unhandled_input(press)
	controls._process(ValleyInput.FINGER_WAIT)
	for index in 2:
		var finger := InputEventScreenTouch.new()
		finger.index = index
		finger.pressed = true
		controls._input(finger)
	_scene._process(0.0)
	press.position = camera.unproject_position(BoardSpace.point_to_world(37.5, 26.5))
	for down: bool in [true, false]:
		press.pressed = down
		controls._unhandled_input(press)
	_scene._process(0.1)
	assert_eq(_state.sites.size(), 2)
