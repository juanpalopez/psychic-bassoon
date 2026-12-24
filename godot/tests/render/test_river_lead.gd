## The river carried on past the map from any of the four edges (#584), on hand-made cells and
## one generated board (seed 1) whose river is replaced by a west to east one.
extends GutTest

const COLS := 40
const ROWS := 24
const SEED := 11
const SALT := 703
const FIELD_ORIGIN := Vector2i(-37, -37)
const FIELD_SIZE := Vector2i(COLS + 74, ROWS + 74)


func _lead(from: Vector2i, out: Vector2i) -> Array[Vector2i]:
	return RiverLead.lead(from, out, TerrainField.MARGIN, SEED, SALT, FIELD_ORIGIN, FIELD_SIZE)


func test_the_exit_direction_is_the_edge_the_cell_is_on() -> void:
	assert_eq(RiverLead.exit_direction(Vector2i(5, 0), COLS, ROWS), Vector2i.UP)
	assert_eq(RiverLead.exit_direction(Vector2i(5, ROWS - 1), COLS, ROWS), Vector2i.DOWN)
	assert_eq(RiverLead.exit_direction(Vector2i(0, 7), COLS, ROWS), Vector2i.LEFT)
	assert_eq(RiverLead.exit_direction(Vector2i(COLS - 1, 7), COLS, ROWS), Vector2i.RIGHT)
	assert_eq(RiverLead.exit_direction(Vector2i(5, 7), COLS, ROWS), Vector2i.ZERO)
	assert_eq(RiverLead.exit_direction(Vector2i(0, 0), COLS, ROWS), Vector2i.UP, "corner: top")


func test_the_lead_continues_in_the_direction_of_each_edge() -> void:
	var starts: Dictionary = {
		Vector2i.UP: Vector2i(10, 0),
		Vector2i.DOWN: Vector2i(10, ROWS - 1),
		Vector2i.LEFT: Vector2i(0, 10),
		Vector2i.RIGHT: Vector2i(COLS - 1, 10),
	}
	for out: Vector2i in starts:
		var cells := _lead(starts[out], out)
		assert_gt(cells.size(), TerrainField.MARGIN - 1, "a cell a step, and some aside")
		var previous: Vector2i = starts[out]
		var side := RiverLead.across(out)
		for cell in cells:
			var step := cell - previous
			# each step is one cell along the edge's direction or one aside, never back
			assert_true(step == out or step == side or step == -side, "%s step %s" % [out, step])
			previous = cell
		var last: Vector2i = cells[cells.size() - 1]
		assert_gte(
			RiverLead.away(last, out, COLS, ROWS),
			TerrainField.MARGIN,
			"reaches the far edge of %s" % out
		)
		for cell in cells:
			assert_true(
				FIELD_ORIGIN.x <= cell.x and cell.x < FIELD_ORIGIN.x + FIELD_SIZE.x,
				"inside the field"
			)
			assert_true(
				FIELD_ORIGIN.y <= cell.y and cell.y < FIELD_ORIGIN.y + FIELD_SIZE.y,
				"inside the field"
			)


func test_the_lead_is_the_same_each_time() -> void:
	assert_eq(_lead(Vector2i(0, 10), Vector2i.LEFT), _lead(Vector2i(0, 10), Vector2i.LEFT))


func test_a_west_to_east_river_is_carried_on_past_both_side_edges() -> void:
	var map := MapGen.generate(1)
	map.river.clear()
	var row := map.rows / 2
	for col in map.cols:
		map.river.append(Vector2i(col, row))
	var field := TerrainField.from_map(map)
	assert_lt(field.river[0].x, -TerrainField.MARGIN + 2, "from the west far edge")
	assert_gt(field.river[field.river.size() - 1].x, map.cols + TerrainField.MARGIN - 3)
	for cell in field.river:
		assert_true(field.is_gorge(cell), "gorge at %s" % cell)
	assert_true(field.is_gorge(Vector2i(-10, row)), "the gorge goes on west")
	assert_true(field.is_gorge(Vector2i(map.cols + 10, row)), "the gorge goes on east")


func test_the_game_boards_lead_starts_from_the_rivers_cells_on_the_edge() -> void:
	# seed 1 (the layout valley): the stitcher stores the river zone by zone, so the list's own
	# ends are mid-map; the run past the map starts from the river's cells on the board's edges
	var map := MapGen.game_map(1)
	var field := TerrainField.from_map(map)
	assert_eq(map.river[0], Vector2i(16, 11))
	assert_eq(map.river[map.river.size() - 1], Vector2i(17, 10))
	assert_eq(field._river_ends(), [Vector2i(14, 0), Vector2i.UP, Vector2i(17, 23), Vector2i.DOWN])
