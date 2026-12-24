## The river past the map and the waterfall where it comes in: the drawn river is one unbroken
## channel, and the high water never touches the board or spills over its banks.
extends GutTest

const SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 12, 40]


func _field(map_seed: int) -> TerrainField:
	return TerrainField.from_map(MapGen.generate_layout_valley(map_seed))


func test_the_river_runs_on_from_the_boards_edge_without_a_gap() -> void:
	for map_seed in SEEDS:
		var field := _field(map_seed)
		var start: Vector2i = field.river[0]
		var seen := {start: true}
		var open: Array[Vector2i] = [start]
		while not open.is_empty():
			var cell: Vector2i = open.pop_back()
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var next := cell + side
				if field.has_cell(next) and field.is_gorge(next) and not seen.has(next):
					seen[next] = true
					open.append(next)
		assert_true(seen.has(field.river[field.river.size() - 1]), "seed %d" % map_seed)


func test_the_high_water_stays_off_the_board_and_between_its_banks() -> void:
	for map_seed in SEEDS:
		var field := _field(map_seed)
		assert_gt(field.high_water.size(), 0, "seed %d has a waterfall" % map_seed)
		var spills := 0
		for cell: Vector2i in field.high_water:
			assert_false(field.map.in_bounds(cell), "seed %d %s" % [map_seed, cell])
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var bank := cell + side
				if field.has_cell(bank) and not field.is_gorge(bank):
					if field.top_at(bank) <= field.water_at(cell):
						spills += 1
		assert_eq(spills, 0, "seed %d" % map_seed)


func test_the_water_builder_hangs_one_sheet_at_the_fall() -> void:
	var field := _field(7)
	var water := WaterBuilder.new()
	add_child_autofree(water)
	water.build(field)
	assert_eq(water.find_children("Waterfall", "MeshInstance3D", true, false).size(), 1)
