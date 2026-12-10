## Gates, spawn, Heartstone and river of a layout file (#570): each is a range of whole cells on
## a border or an edge, drawn with one `next_int` of the range's width, and `valley` gives the
## cells `ValleyLayout._draw` wrote by hand.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")
## Each zone's entry and exit cell (x, y, x, y) in road order, as `main` builds them for these
## seeds: the spawn, every gate (the Crossing's row, the Ridge exit and the Heartkeep gate among
## them) and the end row. Pinned so the layout file cannot move one without a test saying so.
const PINNED := {
	1: [0, 3, 6, 10, 6, 11, 10, 15, 11, 15, 24, 11, 24, 10, 29, 3, 30, 3, 34, 10, 34, 11, 39, 19],
	2: [0, 2, 6, 9, 6, 10, 11, 15, 12, 15, 23, 10, 23, 9, 28, 3, 29, 3, 33, 10, 33, 11, 39, 21],
	7: [0, 4, 6, 9, 6, 10, 12, 15, 13, 15, 24, 10, 24, 9, 29, 2, 30, 2, 34, 9, 34, 10, 39, 19],
	42: [0, 2, 5, 10, 5, 11, 11, 15, 12, 15, 25, 11, 25, 10, 30, 3, 31, 3, 35, 10, 35, 11, 39, 19],
	300: [0, 3, 5, 9, 5, 10, 12, 15, 13, 15, 23, 11, 23, 10, 28, 2, 29, 2, 33, 9, 33, 10, 39, 19],
	3001: [0, 1, 6, 9, 6, 10, 10, 15, 11, 15, 23, 10, 23, 9, 28, 3, 29, 3, 33, 10, 33, 11, 39, 20],
	3300: [0, 1, 5, 10, 5, 11, 11, 15, 12, 15, 24, 11, 24, 10, 29, 3, 30, 3, 34, 9, 34, 10, 39, 20],
}


func _gate(id: String) -> Dictionary:
	for gate in VALLEY.DATA["gates"]:
		if gate["id"] == id:
			return gate
	return {}


func test_a_gate_lies_on_the_border_two_zones_share() -> void:
	var march := Rect2i(0, 0, 12, 11)
	var meadow := Rect2i(0, 11, 12, 13)
	var cells := LayoutPlaces.gate(_gate("march_gate"), march, meadow, Rng.create(3))
	assert_eq(cells.size(), 2)
	assert_eq(cells[0].y, 10, "the road leaves the March on its last row")
	assert_eq(cells[1], cells[0] + Vector2i.DOWN, "and enters the Meadow just under it")
	assert_true(cells[0].x >= 5 and cells[0].x <= 6, "a column in the gate's range")


func test_a_gate_counted_from_the_far_end_of_the_border() -> void:
	var crossing := Rect2i(12, 11, 18, 13)
	var ridge := Rect2i(12, 0, 18, 11)
	var cells := LayoutPlaces.gate(_gate("ridge_gate"), crossing, ridge, Rng.create(3))
	assert_eq(cells[0], Vector2i(24, 11), "6 cells back from the border's end, on the Crossing")
	assert_eq(cells[1], Vector2i(24, 10), "entering the Ridge above it")


func test_a_gate_on_a_vertical_border() -> void:
	var ridge := Rect2i(12, 0, 18, 11)
	var fold := Rect2i(30, 0, 10, 11)
	for seed in range(1, 20):
		var cells := LayoutPlaces.gate(_gate("ridge_exit"), ridge, fold, Rng.create(seed))
		assert_eq(cells[0].x, 29)
		assert_eq(cells[1], cells[0] + Vector2i.RIGHT)
		assert_true(cells[0].y >= 2 and cells[0].y <= 3)


func test_zones_that_do_not_touch_have_no_gate() -> void:
	var cells := LayoutPlaces.gate(
		_gate("march_gate"), Rect2i(0, 0, 5, 5), Rect2i(10, 10, 5, 5), Rng.create(1)
	)
	assert_true(cells.is_empty())


func test_spawn_and_heartstone_are_on_their_edges() -> void:
	var board: Vector2i = VALLEY.DATA["board"]
	for seed in range(1, 30):
		var rng := Rng.create(seed)
		var spawn := LayoutPlaces.edge_cell(board, VALLEY.DATA["spawn"], rng)
		assert_eq(spawn.x, 0)
		assert_true(spawn.y >= 1 and spawn.y <= 4)
		var keep := LayoutPlaces.edge_cell(board, VALLEY.DATA["heartstone"], rng)
		assert_eq(keep.x, 39)
		assert_true(keep.y >= 19 and keep.y <= 21)


func test_every_edge_places_a_cell_along_it() -> void:
	var board := Vector2i(40, 24)
	var spec := {"range": Vector2i(7, 7)}
	spec["edge"] = "north"
	assert_eq(LayoutPlaces.edge_cell(board, spec, Rng.create(1)), Vector2i(7, 0))
	spec["edge"] = "south"
	assert_eq(LayoutPlaces.edge_cell(board, spec, Rng.create(1)), Vector2i(7, 23))
	spec["edge"] = "west"
	assert_eq(LayoutPlaces.edge_cell(board, spec, Rng.create(1)), Vector2i(0, 7))
	spec["edge"] = "east"
	assert_eq(LayoutPlaces.edge_cell(board, spec, Rng.create(1)), Vector2i(39, 7))


func test_a_range_draws_one_value_of_its_width() -> void:
	var by_hand := Rng.create(9)
	var expected := 11 + by_hand.next_int(4)
	var rng := Rng.create(9)
	assert_eq(LayoutPlaces.between(rng, Vector2i(11, 14)), expected)
	assert_eq(rng.next_int(1000), by_hand.next_int(1000), "exactly one draw")


func test_a_one_cell_range_still_draws_once() -> void:
	var by_hand := Rng.create(4)
	by_hand.next_int(1)
	var rng := Rng.create(4)
	assert_eq(LayoutPlaces.between(rng, Vector2i(6, 6)), 6)
	assert_eq(rng.next_int(1000), by_hand.next_int(1000))


func test_the_valley_gives_the_gates_it_drew_by_hand() -> void:
	var checked := 0
	for seed in [1, 2, 7, 42, 300, 3001, 3300]:
		var by_hand := Rng.derive(seed, Streams.VALLEY_LAYOUT)
		var rects := LayoutCuts.rects(VALLEY.DATA, by_hand)
		var right := rects[ValleyLayout.Region.ANCIENT_FOLD].position.x
		var spawn_row := 1 + by_hand.next_int(4)
		var march_gate := 5 + by_hand.next_int(2)
		var ridge_x := right - 6 + by_hand.next_int(1)
		var layout := ValleyLayout._draw(
			seed, Rng.derive(seed, Streams.VALLEY_LAYOUT), Rng.derive(seed, Streams.VALLEY_FORK)
		)
		if layout == null:
			continue
		checked += 1
		var meadow_top := rects[ValleyLayout.Region.SUNKEN_MEADOW].position.y
		assert_eq(layout.slots[0].entry, Vector2i(0, spawn_row), "seed %d" % seed)
		assert_eq(layout.slots[0].exit, Vector2i(march_gate, meadow_top - 1), "seed %d" % seed)
		assert_eq(layout.slots[1].entry, Vector2i(march_gate, meadow_top), "seed %d" % seed)
		assert_eq(layout.slots[2].exit.x, ridge_x, "seed %d" % seed)
	assert_true(checked > 0, "some seed drew a layout at its first try")


func test_every_gate_and_the_end_row_are_where_main_puts_them() -> void:
	for seed in PINNED:
		var layout := ValleyLayout.generate(seed, 40, 24, true, true)
		var cells: Array[int] = []
		for slot in layout.slots:
			cells.append_array([slot.entry.x, slot.entry.y, slot.exit.x, slot.exit.y])
		assert_eq(cells, PINNED[seed], "seed %d" % seed)
