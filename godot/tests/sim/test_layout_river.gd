## The river of a layout file (#570): its source, mouth, waypoints, wobble and width are the
## layout's data, drawn in the order the hand-written river drew them.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")

## A river that enters by the west edge, passes four fixed cells and leaves by the east edge.
const BEND := {
	"id": "bend",
	"source": {"edge": "west", "range": Vector2i(6, 8)},
	"mouth": {"edge": "east", "range": Vector2i(1, 2)},
	"through": [Vector2i(12, 9), Vector2i(12, 20), Vector2i(28, 20), Vector2i(28, 2)],
	"mids": 1,
	"wobble": 1,
	"width": 2,
}


func test_the_valley_river_is_one_north_to_south_river() -> void:
	var rivers: Array = VALLEY.DATA["rivers"]
	assert_eq(rivers.size(), 1)
	assert_eq(rivers[0]["source"]["edge"], "north")
	assert_eq(rivers[0]["mouth"]["edge"], "south")


func test_the_river_is_drawn_as_it_was_by_hand() -> void:
	for seed in [1, 2, 7, 42, 300, 3001]:
		var by_hand := Rng.create(seed)
		var from := float(11 + by_hand.next_int(4)) + 0.5
		var to := float(15 + by_hand.next_int(4)) + 0.5
		var points: Array[Vector2] = [Vector2(from, 0.5)]
		for step in range(1, 3):
			var t := float(step) / 3.0
			var x := from + (to - from) * t + float(by_hand.next_int(5) - 2)
			points.append(Vector2(x, 24.0 * t))
		points.append(Vector2(to, 23.5))
		var expected: Array[Vector2i] = []
		var seen := {}
		for cell in RoadSpline.build(points).cells:
			for dx in 2:
				var wet := cell + Vector2i(dx, 0)
				if not seen.has(wet) and wet.x < 40:
					seen[wet] = true
					expected.append(wet)
		var rng := Rng.create(seed)
		var layout := ValleyLayout.new()
		layout._draw_river(rng, VALLEY.DATA["rivers"][0])
		assert_eq(layout.river_cells, expected, "seed %d" % seed)
		assert_eq(rng.next_int(1000), by_hand.next_int(1000), "the same draws")


func _bend(seed: int) -> ValleyLayout:
	var layout := ValleyLayout.new()
	layout._draw_river(Rng.create(seed), BEND)
	return layout


func test_a_bent_river_runs_from_its_source_edge_to_its_mouth_edge_in_unit_steps() -> void:
	for seed in [1, 2, 7, 42, 300]:
		var cells := _bend(seed).rivers[0].cells
		assert_eq(cells[0].x, 0, "starts on the west edge, seed %d" % seed)
		assert_eq(cells[cells.size() - 1].x, 39, "ends on the east edge, seed %d" % seed)
		for index in cells.size() - 1:
			assert_eq((cells[index + 1] - cells[index]).length_squared(), 1, "seed %d" % seed)


func test_a_bent_river_passes_its_waypoints() -> void:
	for seed in [1, 2, 7, 42, 300]:
		var layout := _bend(seed)
		for cell: Vector2i in BEND["through"]:
			assert_true(layout.rivers[0].cells.has(cell), "seed %d, waypoint %s" % [seed, cell])
			assert_true(layout.river_cells.has(cell))


func test_a_bent_river_is_widened_across_each_leg() -> void:
	for seed in [1, 7, 42]:
		var layout := _bend(seed)
		var first := layout.rivers[0].cells[0]
		assert_true(layout.river_cells.has(first + Vector2i.DOWN), "a level leg widens down")
		assert_true(layout.river_cells.has(Vector2i(13, 15)), "a steep leg widens right")
		var seen := {}
		for cell in layout.river_cells:
			assert_false(seen.has(cell), "no cell twice, seed %d" % seed)
			seen[cell] = true
			assert_true(Rect2i(0, 0, 40, 24).has_point(cell))


func test_the_ends_of_a_river_are_on_the_edges_it_names() -> void:
	var layout := _bend(7)
	assert_eq(layout.river_ends.size(), 2)
	assert_eq(layout.river_ends[0].cell.x, 0)
	assert_eq(layout.river_ends[0].out, Vector2i.LEFT)
	assert_eq(layout.river_ends[1].cell.x, 39)
	assert_eq(layout.river_ends[1].out, Vector2i.RIGHT)
	var map := MapGen.generate_layout_valley(7, true)
	assert_eq(map.river_ends.size(), 2)
	assert_eq(map.river_ends[0].cell.y, 0)
	assert_eq(map.river_ends[0].out, Vector2i.UP)
	assert_eq(map.river_ends[1].cell.y, 23)
	assert_eq(map.river_ends[1].out, Vector2i.DOWN)


func test_a_bent_river_draws_the_places_then_each_wobble_in_order() -> void:
	var rng := Rng.create(9)
	var layout := ValleyLayout.new()
	layout._draw_river(rng, BEND)
	var by_hand := Rng.create(9)
	by_hand.next_int(3)
	by_hand.next_int(2)
	for _leg in 5:
		by_hand.next_int(3)
	assert_eq(rng.next_int(1000), by_hand.next_int(1000), "seven draws, no more")
