## Pause, and one button that cycles the speed 1x, 2x, 3x: square cardstock buttons in the
## top-right corner. It does not touch the game: it announces the choice and shows which
## speed is active.
class_name SpeedBar
extends HBoxContainer

signal speed_chosen(speed: int)
signal pause_toggled

const SQUARE := Vector2(HudLayout.TAP, HudLayout.TAP)
const PAUSE_ICON := preload("res://assets/icons/pause.svg")
const PLAY_ICON := preload("res://assets/icons/play.svg")

var _pause: Button
var _cycle: Button
var _speed := GameSpeed.SPEEDS[0]


func _ready() -> void:
	theme_type_variation = &"CornerRow"
	_pause = _add_button("", &"CornerButton")
	_pause.icon = PAUSE_ICON
	_pause.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name(_pause, "Pause")
	_pause.pressed.connect(func() -> void: pause_toggled.emit())
	_cycle = _add_button("%dx" % _speed, &"SpeedButton")
	_cycle.toggle_mode = false
	_name(_cycle, "Game speed")
	_cycle.pressed.connect(func() -> void: speed_chosen.emit(next_speed()))


## Pause first, then the speed button.
func buttons() -> Array[Button]:
	return [_pause, _cycle]


## The speed a press of the speed button would choose: the one after the shown speed,
## back to the first after the last.
func next_speed() -> int:
	var at := GameSpeed.SPEEDS.find(_speed)
	return GameSpeed.SPEEDS[(at + 1) % GameSpeed.SPEEDS.size()]


## Shows the speed in use on the speed button, and marks Pause while paused (it then
## offers to resume).
func show_speed(speed: GameSpeed) -> void:
	_speed = speed.speed
	_pause.button_pressed = speed.paused
	_pause.icon = PLAY_ICON if speed.paused else PAUSE_ICON
	_name(_pause, "Play" if speed.paused else "Pause")
	_cycle.text = "%dx" % _speed


## Texts of the buttons that are marked: Pause while paused, else the speed.
func active_labels() -> Array[String]:
	var result: Array[String] = []
	result.append("Pause" if _pause.button_pressed else _cycle.text)
	return result


## An icon says nothing to a screen reader or a hovering mouse: give it its word.
func _name(button: Button, word: String) -> void:
	button.tooltip_text = word
	button.accessibility_name = word


func _add_button(text: String, variation: StringName) -> Button:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	button.theme_type_variation = variation
	button.custom_minimum_size = SQUARE
	add_child(button)
	return button
