## The greybox HUD of the open valley: stores and castle, the clock, speed, the Knight's whirl and
## a row of choices for the chosen site. It only shows the game and says what was pressed.
class_name StrongholdHud
extends Control

signal build_chosen(type: StringName)
signal closed
signal night_called
signal whirl_called
## The Knight's card was pressed: take them in hand, or let go.
signal knight_called
signal map_toggled
signal left
signal play_again

const THEME := preload("res://ui/hud_theme.tres")
const WIDE := Vector2(230.0, HudLayout.ROW)

## How tall the health bar on the Knight's card is.
const KNIGHT_BAR := 8.0

var speed_bar := SpeedBar.new()

var _stores := Label.new()
var _clock := Label.new()
var _choices := HBoxContainer.new()
var _actions := HBoxContainer.new()
var _night: Button
var _whirl: Button
var _knight: Button
var _knight_bar := ColorRect.new()
var _over := PanelContainer.new()
var _over_text := Label.new()
var _shown := ""


func _ready() -> void:
	theme = THEME
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_card(_stores, PRESET_TOP_LEFT)
	_card(_clock, PRESET_CENTER_TOP)
	var corner := HBoxContainer.new()
	corner.theme_type_variation = &"CornerRow"
	_button(corner, "Map", &"IconButton", func() -> void: map_toggled.emit())
	corner.add_child(speed_bar)
	_button(corner, "Leave", &"IconButton", func() -> void: left.emit())
	_pin(corner, PRESET_TOP_RIGHT)
	# the Whirl keeps its place at the edge when the night's button goes
	_actions.alignment = BoxContainer.ALIGNMENT_END
	_actions.mouse_filter = MOUSE_FILTER_IGNORE
	_night = _button(
		_actions, "Start the night", &"ActionButton", func() -> void: night_called.emit(), WIDE
	)
	_whirl = _button(_actions, "Whirl", &"", func() -> void: whirl_called.emit(), WIDE)
	_pin(_actions, PRESET_BOTTOM_RIGHT)
	_pin(_choices, PRESET_CENTER_BOTTOM)
	_make_knight_card()
	_over.theme_type_variation = &"Card"
	var box := VBoxContainer.new()
	_over.add_child(box)
	_over_text.theme_type_variation = &"Title"
	box.add_child(_over_text)
	_button(box, "Play again", &"ActionButton", func() -> void: play_again.emit(), WIDE)
	_pin(_over, PRESET_CENTER)
	_over.visible = false


func show_state(state: StrongholdState, chosen: StrongholdBuilding, selected: bool = true) -> void:
	var share := FoeBars.share(state.knight.hp, state.knight.max_hp)
	_knight_bar.size.x = (_knight.size.x - 2.0 * HudLayout.GAP) * share
	_knight.text = StrongholdWords.knight(state)
	_knight.set_pressed_no_signal(selected)
	_stores.text = StrongholdWords.stores(state) + "\n" + StrongholdWords.castle(state)
	_clock.text = StrongholdWords.clock(state)
	var wait := int(ceil(state.knight.whirl_wait))
	_whirl.text = "Whirl" if wait <= 0 else "Whirl %d" % wait
	_whirl.disabled = wait > 0 or not state.knight.alive()
	# the Whirl stays: the game goes on while the player builds
	_night.visible = state.phase == StrongholdState.Phase.DAY and chosen == null
	_show_choices(state, chosen)
	_over.visible = state.outcome != StrongholdState.Outcome.PLAYING
	var won := state.outcome == StrongholdState.Outcome.WON
	_over_text.text = "The valley holds" if won else "The castle fell on night %d" % state.night


## The choices are made again only when what they say changes, so a press is never lost.
func _show_choices(state: StrongholdState, chosen: StrongholdBuilding) -> void:
	var types: Array[StringName] = []
	var words := ""
	if chosen != null:
		# a typed array: one made in a plain `if` expression cannot be assigned here
		types.assign([chosen.type] if chosen.level > 0 else chosen.types)
		for type in types:
			words += StrongholdWords.offer(state, chosen, type)
			words += str(StrongholdBuildings.refusal_of(state, chosen, type), chosen.id)
	if words == _shown:
		return
	_shown = words
	for child in _choices.get_children():
		_choices.remove_child(child)
		child.queue_free()
	for type in types:
		var text := StrongholdWords.offer(state, chosen, type)
		var press := func() -> void: build_chosen.emit(type)
		var button := _button(_choices, text, &"ActionButton", press, WIDE)
		var refusal := StrongholdBuildings.refusal_of(state, chosen, type)
		button.disabled = refusal != StrongholdEvent.Refusal.NONE
	if chosen != null:
		_button(_choices, "Close", &"", func() -> void: closed.emit())


## The Knight's name and health; lit while taps are their orders.
func _make_knight_card() -> void:
	var row := HBoxContainer.new()
	_knight = _button(row, "Knight", &"", func() -> void: knight_called.emit(), WIDE)
	_knight.toggle_mode = true
	_knight_bar.color = FoeBars.ALLY_COLOUR
	_knight_bar.mouse_filter = MOUSE_FILTER_IGNORE
	_knight_bar.position = Vector2(HudLayout.GAP, HudLayout.ROW - KNIGHT_BAR - HudLayout.GAP)
	_knight_bar.size.y = KNIGHT_BAR
	_knight.add_child(_knight_bar)
	_pin(row, PRESET_BOTTOM_LEFT)


func _card(label: Label, corner: LayoutPreset) -> void:
	var card := PanelContainer.new()
	card.theme_type_variation = &"Card"
	card.mouse_filter = MOUSE_FILTER_IGNORE
	label.theme_type_variation = &"BarSmall"
	card.add_child(label)
	_pin(card, corner)


func _pin(control: Control, corner: LayoutPreset) -> void:
	add_child(control)
	control.set_anchors_and_offsets_preset(corner, PRESET_MODE_MINSIZE, int(HudLayout.EDGE))
	# the texts change length: grow away from the edge the control is pinned to
	control.grow_horizontal = GROW_DIRECTION_BOTH
	if corner in [PRESET_TOP_LEFT, PRESET_BOTTOM_LEFT]:
		control.grow_horizontal = GROW_DIRECTION_END
	elif corner in [PRESET_TOP_RIGHT, PRESET_BOTTOM_RIGHT]:
		control.grow_horizontal = GROW_DIRECTION_BEGIN
	if corner in [PRESET_BOTTOM_LEFT, PRESET_BOTTOM_RIGHT, PRESET_CENTER_BOTTOM]:
		control.grow_vertical = GROW_DIRECTION_BEGIN


func _button(
	parent: Node,
	text: String,
	variation: StringName,
	pressed: Callable,
	size_wanted := Vector2(HudLayout.TAP, HudLayout.TAP)
) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.custom_minimum_size = size_wanted
	button.focus_mode = FOCUS_NONE
	button.pressed.connect(pressed)
	parent.add_child(button)
	return button
