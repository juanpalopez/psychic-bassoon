## The HUD button that selects the hero and lets it go (#762), in the real node tree.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")
const HEROES := preload("res://content/heroes.gd")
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
		assert_eq(rect, HudLayout.hero_rect(Vector2(canvas)))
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


func test_the_edge_arrows_stop_above_the_button() -> void:
	var canvas := Vector2(1280.0, 720.0)
	var room := EdgeIndicators.new()
	assert_false(room.room(canvas).intersects(HudLayout.hero_rect(canvas)))
	room.free()
