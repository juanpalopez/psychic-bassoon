## The board maps onto the minimap and a pixel maps back to a world point.
extends GutTest

const SIZE := Vector2(320.0, 200.0)


func test_the_minimap_keeps_the_boards_shape_inside_its_box() -> void:
	var size := MinimapMap.fit(32, 20, Vector2(240.0, 150.0))
	assert_almost_eq(size.x, 240.0, 0.001)
	assert_almost_eq(size.y, 150.0, 0.001)
	var square := MinimapMap.fit(20, 20, Vector2(240.0, 150.0))
	assert_almost_eq(square.x, 150.0, 0.001)
	assert_almost_eq(square.y, 150.0, 0.001)


func test_a_sim_position_scales_to_a_pixel() -> void:
	assert_eq(MinimapMap.to_pixel(Vector2(16.0, 10.0), 32, 20, SIZE), SIZE / 2.0)
	assert_eq(MinimapMap.to_pixel(Vector2.ZERO, 32, 20, SIZE), Vector2.ZERO)


func test_the_middle_pixel_is_the_world_origin() -> void:
	assert_eq(MinimapMap.to_world(SIZE / 2.0, 32, 20, SIZE), Vector2.ZERO)


func test_a_pixel_gives_the_world_point_the_board_space_gives_for_it() -> void:
	BoardSpace.use_map(32, 20)
	var pixel := Vector2(80.0, 150.0)
	var back := MinimapMap.to_world(pixel, 32, 20, SIZE)
	var sim := pixel / SIZE * Vector2(32.0, 20.0)
	var world := BoardSpace.point_to_world(sim.x, sim.y)
	BoardSpace.reset()
	assert_almost_eq(world.x, back.x, 0.0001)
	assert_almost_eq(world.z, back.y, 0.0001)


func test_a_pixel_off_the_minimap_is_held_to_the_board() -> void:
	assert_eq(MinimapMap.to_world(Vector2(-50.0, 9999.0), 32, 20, SIZE), Vector2(-16.0, 10.0))


func test_a_drawn_position_comes_back_through_the_pixel() -> void:
	var sim := Vector2(7.5, 3.25)
	var pixel := MinimapMap.to_pixel(sim, 32, 20, SIZE)
	var world := MinimapMap.to_world(pixel, 32, 20, SIZE)
	assert_almost_eq(world.x, sim.x - 16.0, 0.0001)
	assert_almost_eq(world.y, sim.y - 10.0, 0.0001)


func test_a_jump_on_the_layout_valley_centres_the_tapped_cell() -> void:
	# #550: the 40 by 24 layout valley is the game board, the board space follows the map
	var map := MapGen.generate_layout_valley(1)
	assert_eq([map.cols, map.rows], [40, 24])
	BoardSpace.use_map(map.cols, map.rows)
	var fitted := MinimapMap.fit(map.cols, map.rows, SIZE)
	var cell := Vector2i(30, 5)
	var pixel := MinimapMap.to_pixel(Vector2(cell) + Vector2(0.5, 0.5), map.cols, map.rows, fitted)
	var jump := MinimapMap.to_world(pixel, map.cols, map.rows, fitted)
	var centre := BoardSpace.cell_to_world(cell.x, cell.y)
	BoardSpace.reset()
	assert_almost_eq(jump.x, centre.x, 0.0001)
	assert_almost_eq(jump.y, centre.z, 0.0001)


func test_a_socket_block_covers_its_cells() -> void:
	var rect := MinimapMap.block(Vector2i(16, 10), 2, 32, 20, SIZE)
	assert_eq(rect.position, SIZE / 2.0)
	assert_eq(rect.size, Vector2(20.0, 20.0))


func _marks_of(marks: Array[Dictionary], colour: StringName) -> Array[Dictionary]:
	return marks.filter(func(mark: Dictionary) -> bool: return mark.colour == colour)


func test_the_marks_hold_a_block_for_every_socket_and_tower() -> void:
	var game := Game.create(3)
	var socket: Vector2i = game.map.sockets[0]
	GameTestKit.run(game, [Command.build("spoolGuard", socket.x, socket.y)])
	var marks := MinimapMap.marks(game, SIZE, Vector2.ZERO)
	assert_eq(_marks_of(marks, &"socket").size(), game.map.sockets.size())
	var towers := _marks_of(marks, &"tower")
	assert_eq(towers.size(), 1)
	var block := MinimapMap.block(socket, game.map.footprint, game.map.cols, game.map.rows, SIZE)
	assert_eq(towers[0].rect, block.grow(-1.0))


func test_the_hero_has_a_rim_under_it() -> void:
	var game := Game.create(3)
	var marks := MinimapMap.marks(game, SIZE, Vector2.ZERO)
	var rim := _marks_of(marks, &"hero_edge")
	var hero := _marks_of(marks, &"hero")
	assert_eq([rim.size(), hero.size()], [1, 1])
	assert_eq(rim[0].at, hero[0].at)
	assert_gt(rim[0].radius, hero[0].radius)
	assert_lt(marks.find(rim[0]), marks.find(hero[0]), "drawn first, so under the dot")


func test_the_view_ring_is_drawn_last_over_a_dark_edge() -> void:
	var game := Game.create(3)
	var marks := MinimapMap.marks(game, SIZE, Vector2.ZERO)
	var ring: Dictionary = marks[-1]
	var edge: Dictionary = marks[-2]
	assert_eq([edge.colour, ring.colour], [&"view_edge", &"view"])
	assert_eq(ring.at, SIZE / 2.0, "the world origin is the middle of the board")
	assert_gt(edge.width, ring.width)
