## A layout with a bent river and two Bluewater Crossings, and one with two rivers (#588): the
## data is defined in `bend_layouts.gd`, not in `godot/content`, so no seed or flag can pick them.
## Seeds 1..300 take about 2.4 s a seed (12 minutes a layout), too slow for the suite: the suite
## sweeps seeds 100..129 and `tools/layout_sweep.gd` runs the whole range (its output is in the
## pull request).
extends GutTest

const BEND := preload("res://tests/sim/valley/bend_layouts.gd")
const SEEDS: Array[int] = [1, 2, 3, 7, 42]
## A sweep of seeds in the suite, inside 1..300: every one builds, so a seed that stops building
## is a change that costs a kit something, and it is named in the failure.
const SWEEP := 30
const SWEEP_FROM := 100


func _layout(seed: int, data: Dictionary) -> ValleyLayout:
	return ValleyLayout.generate(seed, 40, 24, true, true, data)


func _build(seed: int, data: Dictionary) -> GameMap:
	var layout := _layout(seed, data)
	if layout == null:
		return null
	return ValleyStitcher.build(seed, 40, 24, ValleyLayout.sections(data), layout, true)


func test_the_bend_and_twin_layouts_are_valid_layout_files() -> void:
	assert_eq(LayoutCheck.problems(BEND.bend()), [] as Array[String])
	assert_eq(LayoutCheck.problems(BEND.twin()), [] as Array[String])


func test_the_bend_is_one_river_crossed_by_two_crossings_on_its_own_cells() -> void:
	for seed in SEEDS:
		var layout := _layout(seed, BEND.bend())
		assert_not_null(layout, "seed %d" % seed)
		if layout == null:
			continue
		assert_eq(layout.rivers.size(), 1)
		assert_true(layout.problems().is_empty(), "seed %d" % seed)
		var crossings: Array[ValleyPlan.Slot] = []
		for slot in layout.slots:
			if slot.role == ValleyPlan.Id.BLUEWATER_CROSSING:
				crossings.append(slot)
		assert_eq(crossings.size(), 2)
		for slot in crossings:
			assert_false(slot.crossed.is_empty(), "seed %d: the Crossing has its river" % seed)
			for cell in slot.crossed:
				assert_true(layout.river_parts[0].has(cell))
		assert_ne(crossings[0].crossed, crossings[1].crossed, "the two arms of the river")


func test_the_bend_stitches_and_both_crossings_have_a_bridge() -> void:
	for seed in SEEDS:
		var map := _build(seed, BEND.bend())
		assert_not_null(map, "seed %d: the zones stitch and pass ValleyChecks" % seed)
		if map == null:
			continue
		assert_true(map.forks.is_empty(), "no fork")
		assert_eq(map.river_ends.size(), 2)
		assert_eq(map.river_ends[0].cell.x, 0, "the river enters by the west edge")
		assert_eq(map.river_ends[0].out, Vector2i.LEFT)
		assert_eq(map.river_ends[1].cell.x, 39, "and leaves by the east edge")
		assert_eq(map.river_ends[1].out, Vector2i.RIGHT)
		var banks := {}
		for bridge in map.bridges:
			banks[bridge.cell.y < 12] = true
			assert_true(bridge.horizontal)
		assert_eq(banks.size(), 2, "a bridge on each arm, seed %d" % seed)
		var graph := HeroGraph.from_map(map)
		var last := map.path[map.path.size() - 1]
		# `steps` is -1 when the ends are cut off, and 0 only when they are the same cell
		assert_gt(graph.steps(map.path[0], last), 0, "the hero can walk the road's length")


func test_the_twin_rivers_are_each_crossed_by_their_own_crossing() -> void:
	for seed in SEEDS:
		var layout := _layout(seed, BEND.twin())
		assert_not_null(layout, "seed %d" % seed)
		if layout == null:
			continue
		assert_eq(layout.rivers.size(), 2)
		assert_true(layout.problems().is_empty(), "seed %d" % seed)
		var crossings: Array[ValleyPlan.Slot] = []
		for slot in layout.slots:
			if slot.role == ValleyPlan.Id.BLUEWATER_CROSSING:
				crossings.append(slot)
		assert_eq(crossings.size(), 2)
		if crossings.size() != 2:
			continue
		var first := crossings[0]
		var second := crossings[1]
		for cell in first.crossed:
			assert_true(layout.river_parts[0].has(cell))
		for cell in second.crossed:
			assert_true(layout.river_parts[1].has(cell))
		assert_false(first.crossed.is_empty())
		assert_false(second.crossed.is_empty())
		var map := ValleyStitcher.build(
			seed, 40, 24, ValleyLayout.sections(BEND.twin()), layout, true
		)
		assert_not_null(map, "seed %d" % seed)
		if map != null:
			assert_eq(map.river_ends.size(), 4, "two rivers, a source and a mouth each")


func test_both_layouts_keep_building_across_many_seeds() -> void:
	for data in [BEND.bend(), BEND.twin()]:
		var failed: Array[int] = []
		for seed in range(SWEEP_FROM, SWEEP_FROM + SWEEP):
			if _build(seed, data) == null:
				failed.append(seed)
		assert_eq(failed, [] as Array[int], "%s: seeds that do not build" % data["id"])


func _ties(rects_changed: Callable) -> Array[String]:
	var data := BEND.bend()
	var base := {"west_east": 8, "middle_east": 26, "ridge_first": 10, "second_keep": 12}
	var rects := LayoutCuts.zones_at(data, base)
	rects_changed.call(rects)
	var found: Array[String] = []
	LayoutCheck._tie_problems(data, rects, found)
	return found


func test_a_zone_that_is_not_west_of_its_crossing_is_refused() -> void:
	var found := _ties(func(rects: Dictionary) -> void: rects["outer_march"] = Rect2i(0, 0, 5, 24))
	assert_has(found, "gate first_gate: outer_march must lie directly west of first_crossing")
	assert_eq(_ties(func(_rects: Dictionary) -> void: pass), [] as Array[String])


func test_a_crossing_that_leaves_by_a_side_border_is_refused() -> void:
	var found := _ties(
		func(rects: Dictionary) -> void:
			rects["second_crossing"] = Rect2i(26, 0, 6, 12)
			rects["heartkeep_approach"] = Rect2i(32, 0, 8, 12)
	)
	assert_has(
		found, "gate second_exit: leaves second_crossing by neither its north nor its south border"
	)


func test_a_fork_whose_crossing_leaves_by_the_south_is_refused() -> void:
	var data := BEND.bend()
	data["fork"] = {"split": "first_exit", "merge": "second_exit"}
	var found := LayoutCheck.problems(data)
	assert_has(found, "fork: the Crossing second_crossing must leave by its north border")
