## The winning-back prototype in the real scene: taps and hero cards become commands.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")
const PHONE_POINTS_PER_PIXEL := 0.54


func _main() -> Node:
	var main := MAIN_SCENE.instantiate()
	main.points_per_pixel = PHONE_POINTS_PER_PIXEL
	add_child_autofree(main)
	await get_tree().process_frame
	main._valley_button.pressed.emit()
	await get_tree().process_frame
	return main


func _tap_ink(main: Node, anchor: Vector2i) -> void:
	var at := BoardSpace.footprint_centre(anchor, main.game().map.footprint)
	at.y = main._board.surface_height(anchor)
	main._rig.show_point(at, 0.8)
	main._on_tap(main._camera.unproject_position(at))


func test_the_menu_switches_to_the_prototype_and_back() -> void:
	var main := await _main()
	assert_not_null(main.game().reclaim)
	main._valley_button.pressed.emit()
	assert_null(main.game().reclaim)
	assert_false(main._squad_bar.visible)


func test_a_tap_on_ink_sends_the_nearest_hero() -> void:
	var main := await _main()
	_tap_ink(main, main.game().reclaim.inked[0])
	assert_eq(main.game().pending.size(), 1)
	assert_eq(main.game().pending[0].kind, Command.Kind.MOVE_HERO)


func test_the_picked_hero_goes_to_the_ink() -> void:
	var main := await _main()
	var cook: Hero = main.game().reclaim.heroes[1]
	main._squad_bar.hero_chosen.emit(cook)
	assert_same(main._squad.picked, cook)
	_tap_ink(main, main.game().reclaim.inked[0])
	assert_eq(main.game().pending[0].tower_id, cook.id)


func test_ink_that_is_too_thick_sends_nobody() -> void:
	var main := await _main()
	_tap_ink(main, main.game().reclaim.inked[-1])
	assert_eq(main.game().pending.size(), 0)


func test_an_open_site_still_opens_the_build_bar() -> void:
	var main := await _main()
	_tap_ink(main, main.game().reclaim.ranked[0])
	assert_true(main._menu.visible)
