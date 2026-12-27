## The HUD button that selects the hero and lets it go (#762), in the real node tree.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")
const HEROES := preload("res://content/heroes.gd")
const HUD_THEME := preload("res://ui/hud_theme.tres")
const PHONE_POINTS_PER_PIXEL := 0.54


func _main(canvas: Vector2i = Vector2i(1280, 720)) -> Node:
	var port := SubViewport.new()
	port.size = canvas
	add_child_autofree(port)
	var main := MAIN_SCENE.instantiate()
	main.points_per_pixel = PHONE_POINTS_PER_PIXEL
	port.add_child(main)
	main.set_process(false)
	await get_tree().process_frame
	main._start(main.game().seed)
	main._process(0.0)
	return main


func _button(main: Node) -> HeroSelectButton:
	return main.get_node("Hud/HeroSelect") as HeroSelectButton


func _press(main: Node) -> void:
	_button(main).pressed.emit()
	main._process(0.0)


func test_it_sits_in_the_bottom_right_corner_under_whirl() -> void:
	for canvas in [Vector2i(1280, 720), Vector2i(1560, 720)]:
		var main := await _main(canvas)
		var button := _button(main)
		var rect := button.get_global_rect()
		assert_true(button.visible)
		var corner := HudLayout.hero_rect(Vector2(canvas))
		var whirl: Rect2 = main._whirl.get_global_rect()
		assert_eq(rect.end, corner.end)
		assert_eq(rect.size.y, corner.size.y)
		assert_eq(rect.position.x, whirl.position.x, "the same left edge as Whirl")
		assert_eq(rect.end.x, whirl.end.x, "and the same right edge")
		assert_gte(rect.size.x * PHONE_POINTS_PER_PIXEL, 44.0)
		assert_false(rect.intersects(HudLayout.ability_rect(Vector2(canvas))))
		for other in main.get_node("Hud").get_children():
			var layer := other is EdgeIndicators or other == button
			if other is Control and not layer and other.is_visible_in_tree():
				assert_false(rect.intersects(other.get_global_rect()), String(other.name))


func test_a_tap_selects_the_hero_and_a_second_lets_it_go() -> void:
	var main := await _main()
	var normal := _button(main).theme_type_variation
	_press(main)
	assert_true(main.hero_selected())
	assert_ne(_button(main).theme_type_variation, normal, "it looks selected")
	_press(main)
	assert_false(main.hero_selected())
	assert_eq(_button(main).theme_type_variation, normal)


func test_it_shows_a_selection_made_on_the_map() -> void:
	var main := await _main()
	var normal := _button(main).theme_type_variation
	main._on_tap(main._hero_on_screen(main.game().hero))
	main._process(0.0)
	assert_ne(_button(main).theme_type_variation, normal)
	assert_eq(_button(main).tooltip_text, "Let the %s go" % HEROES.DEFS[HEROES.KNIGHT].name)


func test_selecting_clears_a_selected_cell_and_leaves_the_camera() -> void:
	var main := await _main()
	var road: Vector2i = main.game().map.path[2]
	main.select_cell(road)
	var pan: Vector2 = main._rig.pan
	var zoom: float = main._rig.zoom
	_press(main)
	assert_eq(main.selected_cell(), BoardSpace.NO_CELL)
	assert_true(main.hero_selected())
	assert_eq(main._rig.pan, pan)
	assert_eq(main._rig.zoom, zoom)


func test_it_selects_while_paused() -> void:
	var main := await _main()
	main._speed.paused = true
	_press(main)
	assert_true(main.hero_selected())


func test_it_steps_aside_for_the_build_bar() -> void:
	var main := await _main()
	main.select_cell(main.game().map.sockets[0])
	main._process(0.0)
	assert_false(_button(main).visible)
	main.select_cell(BoardSpace.NO_CELL)
	main._process(0.0)
	assert_true(_button(main).visible)


func test_it_hides_on_a_board_with_no_hero() -> void:
	var main := await _main()
	main.game().hero = null
	main._process(0.0)
	assert_false(_button(main).visible)


func test_a_fallen_hero_is_let_go_and_the_button_counts_down() -> void:
	var main := await _main()
	_press(main)
	var hero: Hero = main.game().hero
	hero.alive = false
	hero.respawn_timer = 9.0
	main._process(0.0)
	assert_false(main.hero_selected())
	assert_true(_button(main).disabled)
	assert_eq(_button(main).seconds_text(), "9s")


func test_it_keeps_whirls_edges_when_whirls_words_change() -> void:
	var main := await _main()
	main.game().hero.ability_cooldown = 15.0
	main._process(0.0)
	await get_tree().process_frame
	var whirl: Rect2 = main._whirl.get_global_rect()
	assert_eq(_button(main).get_global_rect().position.x, whirl.position.x)
	main.game().hero.ability_cooldown = 0.0
	main._process(0.0)
	await get_tree().process_frame
	assert_eq(_button(main).get_global_rect().position.x, main._whirl.get_global_rect().position.x)


func test_the_edge_arrows_keep_clear_of_the_drawn_button() -> void:
	var main := await _main()
	var room := EdgeIndicators.new()
	assert_false(room.room(Vector2(1280.0, 720.0)).intersects(_button(main).get_global_rect()))
	room.free()


## A real click, pushed into the viewport, so what is drawn over the button can catch it.
func _click(main: Node, at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = at
		event.global_position = at
		event.pressed = down
		main.get_viewport().push_input(event, true)
	main._process(0.0)


func _centre(main: Node) -> Vector2:
	return _button(main).get_global_rect().get_center()


func test_a_click_selects_the_hero() -> void:
	var main := await _main()
	_click(main, _centre(main))
	assert_true(main.hero_selected())


func test_the_open_guide_covers_the_button() -> void:
	var main := await _main()
	var at := _centre(main)
	main.get_node("Hud/TowerGuide").pressed.emit()
	await get_tree().process_frame
	main._process(0.0)
	_click(main, at)
	assert_false(main.hero_selected())


func test_an_ended_game_takes_the_buttons_away() -> void:
	for won in [false, true]:
		var main := await _main()
		var at := _centre(main)
		main.game().won = won
		main.game().over = not won
		main._process(0.0)
		await get_tree().process_frame
		_click(main, at)
		assert_false(main.hero_selected())
		assert_false(_button(main).visible)
		assert_false((main._whirl as Control).visible)


func test_the_corner_buttons_are_drawn_under_the_overlays_and_the_intro() -> void:
	var main := await _main()
	for button: Control in [_button(main), main._whirl]:
		for above: Control in [main._game_over, main._guide, main._intro]:
			assert_lt(button.get_index(), above.get_index(), String(above.name))


func test_a_press_during_a_flight_to_a_socket_cancels_it() -> void:
	var main := await _main()
	main._fly_to_socket(main.game().map.sockets[0])
	assert_true(main._rig.flying())
	_press(main)
	assert_false(main._rig.flying())
	assert_eq(main.selected_cell(), BoardSpace.NO_CELL)
	assert_true(main.hero_selected())


func test_the_bar_is_filled_to_the_heros_health() -> void:
	var main := await _main()
	var hero: Hero = main.game().hero
	hero.hp = hero.max_hp * 0.5
	main._process(0.0)
	var button := _button(main)
	assert_almost_eq(button.fill_rect().size.x, button.bar_rect().size.x * 0.5, 0.01)
	assert_true(button.get_rect().size.y >= button.bar_rect().end.y)


func _luminance(colour: Color) -> float:
	var linear := colour.srgb_to_linear()
	return 0.2126 * linear.r + 0.7152 * linear.g + 0.0722 * linear.b


func test_the_health_fill_stands_out_from_its_track() -> void:
	var fill := _luminance(HUD_THEME.get_color(&"health", &"HeroToken"))
	var track := _luminance(HUD_THEME.get_color(&"health_back", &"HeroToken"))
	assert_gte((maxf(fill, track) + 0.05) / (minf(fill, track) + 0.05), 3.0)
