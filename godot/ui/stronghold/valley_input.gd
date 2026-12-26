## Turns keys, mouse and fingers into what the player means in the open valley: steer the Knight
## (W A S D or the arrows), tap, hold, zoom, let go of what is chosen. It knows nothing of the game.
class_name ValleyInput
extends Node

signal steered(direction: Vector2)
signal tapped(pixel: Vector2)
## A finger or the mouse button stays down; sent again and again.
signal held(pixel: Vector2)
## The pointer moved; `down` while its button or finger is.
signal moved(pixel: Vector2, down: bool)
## The button or finger went up again, and nothing came between.
signal released(pixel: Vector2)
## The key of a building: 1 for the first one.
signal building_called(number: int)
signal zoomed(factor: float)
## Escape or the right mouse button.
signal let_go
signal whirl_called

const HOLD_SECONDS := 0.2
## A finger waits this long before it counts as a tap: a second one makes it a pinch.
const FINGER_WAIT := 0.08
const WHEEL_STEP := 1.12
## Up the screen is up the map: the camera never turns.
const WAYS: Dictionary[Key, Vector2] = {
	KEY_W: Vector2.UP,
	KEY_UP: Vector2.UP,
	KEY_S: Vector2.DOWN,
	KEY_DOWN: Vector2.DOWN,
	KEY_A: Vector2.LEFT,
	KEY_LEFT: Vector2.LEFT,
	KEY_D: Vector2.RIGHT,
	KEY_RIGHT: Vector2.RIGHT,
}

var _way := Vector2.ZERO
var _pixel := Vector2.ZERO
## Where the press began: a tap counts there, also when the finger slid on since.
var _began := Vector2.ZERO
var _down := false
var _tap_waits := false
var _next_in := 0.0
var _fingers: Dictionary[int, Vector2] = {}


func _process(delta: float) -> void:
	var way := Vector2.ZERO
	for key in WAYS:
		if Input.is_physical_key_pressed(key):
			way += WAYS[key]
	# two keys for one way are no faster than one, and a diagonal is no faster than straight on
	way = way.sign().limit_length(1.0)
	if way != _way:
		_way = way
		steered.emit(way)
	if not _down:
		return
	_next_in -= delta
	if _next_in <= 0.0:
		_next_in = HOLD_SECONDS
		if _tap_waits:
			_send_tap()
		else:
			held.emit(_pixel)


## Fingers are counted here, also over buttons, so that none is ever left behind.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		if _fingers.size() > 1 and _down:
			# a second finger ends what the first one began
			_down = false
			moved.emit(_pixel, false)
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		var before := _spread()
		_fingers[event.index] = event.position
		if before > 0.0 and _spread() > 0.0:
			zoomed.emit(_spread() / before)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pixel = event.position
		moved.emit(_pixel, _down and not _tap_waits)
	elif event is InputEventMouseButton:
		_mouse(event)
	elif event is InputEventMagnifyGesture:
		zoomed.emit(event.factor)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			let_go.emit()
		elif event.physical_keycode == KEY_SPACE:
			whirl_called.emit()
		elif event.physical_keycode > KEY_0 and event.physical_keycode <= KEY_9:
			building_called.emit(event.physical_keycode - KEY_0)


func _mouse(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		_pixel = event.position
		if event.pressed:
			_began = _pixel
			var finger := event.device == InputEvent.DEVICE_ID_EMULATION
			_down = true
			_tap_waits = true
			_next_in = FINGER_WAIT if finger else HOLD_SECONDS
			if not finger:
				_send_tap()
		else:
			var whole := _down and not event.canceled
			if _down and not whole:
				moved.emit(_pixel, false)
			_down = false
			if whole and _tap_waits:
				_send_tap()
			if whole:
				released.emit(_pixel)
	elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		let_go.emit()
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
		zoomed.emit(WHEEL_STEP)
	elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		zoomed.emit(1.0 / WHEEL_STEP)


func _send_tap() -> void:
	_tap_waits = false
	tapped.emit(_began)


## How far apart two fingers are, or 0 for any other number of them.
func _spread() -> float:
	if _fingers.size() != 2:
		return 0.0
	var at := _fingers.values()
	return (at[0] as Vector2).distance_to(at[1])
