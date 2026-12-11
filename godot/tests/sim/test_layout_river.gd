## The river of a layout file (#570): its source, mouth, waypoints, wobble and width are the
## layout's data, drawn in the order the hand-written river drew them.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")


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
