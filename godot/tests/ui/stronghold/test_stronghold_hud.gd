## The HUD in the tree it is drawn in: everything stays on the screen, apart and big enough.
extends GutTest

const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1560, 720)]

var _state: StrongholdState
var _hud: StrongholdHud


func before_each() -> void:
	_state = Stronghold.create(1)


func _open(size: Vector2i) -> void:
	var screen: SubViewport = add_child_autofree(SubViewport.new())
	screen.size = size
	var layer := CanvasLayer.new()
	screen.add_child(layer)
	_hud = StrongholdHud.new()
	layer.add_child(_hud)


func _rooms() -> Array[Rect2]:
	var rooms: Array[Rect2] = []
	for child: Control in _hud.get_children():
		# a row can be wider than the buttons it shows now
		for part: Control in child.get_children() if child is HBoxContainer else [child]:
			if part.is_visible_in_tree():
				rooms.append(part.get_global_rect())
	return rooms


func _check(size: Vector2i) -> void:
	var rooms := _rooms()
	var screen := Rect2(Vector2.ZERO, size)
	for i in rooms.size():
		assert_true(screen.encloses(rooms[i]), "%s on %s" % [rooms[i], size])
		for j in range(i + 1, rooms.size()):
			assert_false(rooms[i].intersects(rooms[j]), "%s, %s" % [rooms[i], rooms[j]])


func test_everything_fits_with_the_longest_words() -> void:
	_state.night = 8
	_state.buttons = 9999
	_state.raid.clear()
	for i in 88:
		_state.raid.append(StrongholdRaid.of(&"scrapGoblin", [0, 2, 4][i % 3], 0.0))
	var tower := StrongholdKit.put(_state, &"thimbleMortar")
	for size in SCREENS:
		_open(size)
		for chosen: StrongholdBuilding in [null, tower, _state.castle]:
			_hud.show_state(_state, chosen)
			await wait_process_frames(2)
			_check(size)


func test_every_button_is_big_enough_for_a_thumb() -> void:
	_open(SCREENS[1])
	_hud.show_state(_state, StrongholdKit.put(_state, &"house"))
	await wait_process_frames(2)
	for button: Button in _hud.find_children("*", "Button", true, false):
		if button.is_visible_in_tree() and not _hud.speed_bar.is_ancestor_of(button):
			assert_gte(minf(button.size.x, button.size.y), HudLayout.TAP, button.text)


func _button(words: String) -> Button:
	for button: Button in _hud.find_children("*", "Button", true, false):
		if button.text.begins_with(words):
			return button
	return null


func test_the_row_names_what_was_pressed_and_shows_what_is_in_hand() -> void:
	_open(SCREENS[0])
	watch_signals(_hud)
	_hud.show_state(_state, null, true, &"house")
	_button("Thimble").pressed.emit()
	assert_signal_emitted_with_parameters(_hud, "placing_called", [&"thimbleMortar"])
	assert_true(_button("House").button_pressed)
	assert_false(_button("Wall").button_pressed)
	_state.buttons = 0
	_hud.show_state(_state, null)
	assert_true(_button("Wall").disabled)


func test_what_stands_offers_its_upgrade_and_its_removal() -> void:
	_open(SCREENS[0])
	watch_signals(_hud)
	_state.buttons = 1000
	_hud.show_state(_state, _state.castle)
	_button("Castle\nUpgrade").pressed.emit()
	assert_signal_emitted(_hud, "upgrade_called")
	assert_null(_button("Remove"))
	_hud.show_state(_state, StrongholdKit.put(_state, &"house"))
	_button("Remove").pressed.emit()
	assert_signal_emitted(_hud, "removal_called")


func test_the_knights_card_shows_health_and_whether_they_are_in_hand() -> void:
	_open(SCREENS[0])
	watch_signals(_hud)
	_hud.show_state(_state, null)
	await wait_process_frames(2)
	_hud.show_state(_state, null)
	var whole := _hud._knight_bar.size.x
	assert_gt(whole, 0.0)
	_state.knight.hp = _state.knight.max_hp / 2.0
	_hud.show_state(_state, null, false)
	assert_almost_eq(_hud._knight_bar.size.x, whole / 2.0, 0.1)
	assert_false(_hud._knight.button_pressed)
	_hud._knight.pressed.emit()
	assert_signal_emitted(_hud, "knight_called")
	StrongholdKnight.hurt(_state, 1e6)
	_hud.show_state(_state, null)
	assert_string_contains(_hud._knight.text, "back in 10")
