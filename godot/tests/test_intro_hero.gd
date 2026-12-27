## The intro's hero steps (#763) in the main scene: the button and the map both select, an
## open tower panel leaves the step waiting, and a selected hero is asked to move.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")


func _main() -> Node:
	var main := MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	return main


func _view(main: Node) -> IntroView:
	for child in main.get_node("Hud").get_children():
		if child is IntroView:
			return child
	return null


## Starts the intro through the Menu and builds its first tower.
func _with_a_tower(main: Node) -> void:
	main.get_node("Hud/HowToPlay").pressed.emit()
	main._process(0.016)
	_view(main).next_button().pressed.emit()
	main.select_cell(main.game().map.sockets[0])
	main._on_tower_chosen("spoolGuard")
	Game.tick(main.game())
	main._after_tick(main.game())


func test_selecting_the_hero_on_the_map_counts_and_letting_go_goes_back() -> void:
	var main := await _main()
	_with_a_tower(main)
	main._on_tap(main._hero_on_screen(main.game().hero))
	assert_eq(main._flow.step(), IntroFlow.Step.SEND_HERO)
	main.get_node("Hud/HeroSelect").pressed.emit()
	assert_eq(main._flow.step(), IntroFlow.Step.SELECT_HERO)


func test_a_tower_panel_leaves_the_hero_step_waiting() -> void:
	var main := await _main()
	_with_a_tower(main)
	main.select_cell(main.game().map.sockets[0])
	main._process(0.016)
	assert_false(_view(main).highlight_visible())
	assert_eq(main._flow.step(), IntroFlow.Step.SELECT_HERO)
	main.select_cell(BoardSpace.NO_CELL)
	main._process(0.016)
	assert_true(_view(main).highlight_visible())


## Real input can have the hero selected when the tower appears only one way: paused, the tower
## is chosen, the hero selected, and the build runs when the game goes on.
func test_a_hero_selected_while_the_build_waits_is_asked_to_move() -> void:
	var main := await _main()
	main.get_node("Hud/HowToPlay").pressed.emit()
	main._process(0.016)
	_view(main).next_button().pressed.emit()
	main._speed.paused = true
	var anchor: Vector2i = main.game().map.sockets[0]
	main._on_tap(main._camera.unproject_position(main._socket_top(anchor)))
	assert_eq(main.selected_cell(), anchor, "the tap opened the build bar")
	(main.get_node("Hud/BuildMenu") as BuildMenu).tower_buttons()[0].pressed.emit()
	main._process(0.016)
	main.get_node("Hud/HeroSelect").pressed.emit()
	assert_eq(main._flow.step(), IntroFlow.Step.PICK_TOWER)
	main._speed.paused = false
	Game.tick(main.game())
	main._after_tick(main.game())
	assert_eq(main._flow.step(), IntroFlow.Step.SEND_HERO)


## The sim's word that the hero fell, as a tick would report it.
func _fell(main: Node) -> void:
	main.game().hero.alive = false
	main.game().hero.respawn_timer = 9.0
	main.game().events.clear()
	main.game().events.append(GameEvent.of(GameEvent.Kind.HERO_FELL))
	main._after_tick(main.game())


func test_how_to_play_with_a_fallen_hero_skips_the_hero_steps() -> void:
	var main := await _main()
	main.game().hero.alive = false
	main.game().hero.respawn_timer = 9.0
	_with_a_tower(main)
	assert_eq(main._flow.step(), IntroFlow.Step.START_WAVE)


func test_a_hero_that_falls_while_asked_for_moves_the_intro_on() -> void:
	for running in [false, true]:
		var main := await _main()
		_with_a_tower(main)
		assert_eq(main._flow.step(), IntroFlow.Step.SELECT_HERO)
		main.game().running = running
		_fell(main)
		assert_eq(main._flow.step(), IntroFlow.Step.WATCH if running else IntroFlow.Step.START_WAVE)


func test_a_board_with_no_hero_goes_from_the_tower_to_the_wave() -> void:
	var main := await _main()
	main.game().hero = null
	_with_a_tower(main)
	assert_eq(main._flow.step(), IntroFlow.Step.START_WAVE)
