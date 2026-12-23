## The minimap in the game: a jump of the camera closes what a selected socket opened.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")


func test_a_jump_clears_the_selected_socket_and_closes_the_build_bar() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(1280, 720)
	add_child_autofree(port)
	var main := MAIN_SCENE.instantiate()
	port.add_child(main)
	await get_tree().process_frame
	main.select_cell(main.game().map.sockets[0])
	assert_ne(main.selected_cell(), BoardSpace.NO_CELL)
	main._on_minimap_jump(Vector2.ZERO)
	assert_eq(main.selected_cell(), BoardSpace.NO_CELL)
	assert_false((main.get_node("Hud/BuildMenu") as Control).visible)
	assert_false((main.get_node("Hud/TowerPanel") as Control).visible)


func test_the_frames_outer_edge_lines_up_with_the_stats_bar_in_every_game() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(1280, 720)
	add_child_autofree(port)
	var main := MAIN_SCENE.instantiate()
	port.add_child(main)
	await get_tree().process_frame
	var theme := load("res://ui/hud_theme.tres") as Theme
	var frame := float(theme.get_constant("frame_width", "Minimap"))
	var minimap: Minimap = main._minimap
	assert_eq(minimap.offset_left - frame, HudLayout.EDGE, "the first game")
	main._start(main.game().seed + 1)
	assert_eq(minimap.offset_left - frame, HudLayout.EDGE, "a new game")


func test_the_marks_are_clipped_to_the_maps_ground() -> void:
	var main := MAIN_SCENE.instantiate()
	add_child_autofree(main)
	await get_tree().process_frame
	var minimap: Minimap = main._minimap
	var clip := minimap.marks_layer().get_parent() as Control
	assert_true(clip.clip_contents)
	assert_eq(clip.size, minimap.size)
	assert_eq(clip.position, Vector2.ZERO)
	for layer: Control in [clip, minimap.marks_layer()]:
		assert_eq(layer.mouse_filter, Control.MOUSE_FILTER_IGNORE, "a tap reaches the minimap")
