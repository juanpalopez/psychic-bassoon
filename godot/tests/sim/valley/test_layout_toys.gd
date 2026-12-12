## Layouts that are not the valley (#571, `docs/rfcs/2026-12-10-layout-library.md`, sections 4
## and 9): the data is defined here, not in `godot/content`. One has five zones in another order
## and no fork; the other is the valley without its fork.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")
const SEEDS: Array[int] = [1, 2, 3, 7, 42]
## Measured on 20 seeds of 60 draws each: the toy passes its checks and stitches in about half of
## the draws (622 of 1200), so a seed finds one within its 60 draws almost always. The sweep fails
## if that rate collapses.
const SWEEP := 30
const SWEEP_LEAST := 27


## The Sunken Meadow first and alone on the west (no Outer March), with the spawn on the south
## edge, then the Crossing, the Ridge, the Fold and the Heartkeep Approach: five zones, the kits in
## the order 3, 2, 1, 4, 5. (Every kit's road turns a quarter, so the Meadow cannot be entered
## and left in the same direction.)
func _toy() -> Dictionary:
	var data := VALLEY.DATA.duplicate(true)
	data.erase("fork")
	data["cuts"]["low"] = "sunken_meadow"
	data["draw"].erase("march_meadow")
	data["draw"].erase("march_gate")
	data["road"].remove_at(0)
	data["gates"].remove_at(0)
	data["zones"].remove_at(0)
	data["spawn"] = {"edge": "south", "range": Vector2i(3, 8)}
	return data


func _no_fork() -> Dictionary:
	var data := VALLEY.DATA.duplicate(true)
	data.erase("fork")
	return data


func _build(seed: int, data: Dictionary) -> GameMap:
	var layout := ValleyLayout.generate(seed, 40, 24, true, true, data)
	if layout == null:
		return null
	return ValleyStitcher.build(seed, 40, 24, ValleyLayout.sections(data), layout, true)


func test_the_toy_layouts_are_valid_layout_files() -> void:
	assert_eq(LayoutCheck.problems(_toy()), [] as Array[String])
	assert_eq(LayoutCheck.problems(_no_fork()), [] as Array[String])


func test_five_zones_in_another_order_build_stitch_and_pass_the_checks() -> void:
	for seed in SEEDS:
		var data := _toy()
		var layout := ValleyLayout.generate(seed, 40, 24, true, true, data)
		assert_not_null(layout, "seed %d: the layout draws" % seed)
		if layout == null:
			continue
		assert_eq(layout.slots.size(), 5)
		assert_eq(layout.slots[0].role, ValleyPlan.Id.SUNKEN_MEADOW)
		assert_eq(layout.slots[1].role, ValleyPlan.Id.BLUEWATER_CROSSING)
		assert_eq(layout.hero_start, 0, "the hero starts in the Meadow, slot 0")
		assert_true(layout.problems().is_empty(), "seed %d" % seed)
		var sections := ValleyLayout.sections(data)
		assert_true(sections[0] is SunkenMeadowRegion)
		assert_true(sections[1] is BluewaterCrossingRegion)
		var map := ValleyStitcher.build(seed, 40, 24, sections, layout, true)
		assert_not_null(map, "seed %d: the zones stitch and pass ValleyChecks" % seed)
		if map != null:
			assert_true(map.forks.is_empty(), "no fork")


func test_a_layout_with_no_fork_has_one_road_and_the_hero_crosses_on_its_bridge() -> void:
	for data in [_toy(), _no_fork()]:
		for seed in SEEDS:
			var map := _build(seed, data)
			assert_not_null(map, "seed %d" % seed)
			if map == null:
				continue
			assert_eq(map.routes.size(), 2, "the main road and the feeder")
			assert_true(map.forks.is_empty(), "no fork")
			assert_false(map.bridges.is_empty(), "the road bridges the river")
			var bridge: GameMap.Bridge = map.bridges[0]
			assert_false(bridge.on_branch)
			var graph := HeroGraph.from_map(map)
			assert_true(graph.is_open(bridge.cell), "the road's bridge is walkable")
			assert_gte(graph.steps(map.path[0], map.path[map.path.size() - 1]), 0, "seed %d" % seed)
			var west := bridge.cell
			while map.river.has(west):
				west += Vector2i.LEFT
			assert_gte(graph.steps(west, map.path[map.path.size() - 1]), 0, "across the river")


func test_the_toy_keeps_building_across_many_seeds() -> void:
	var built := 0
	for seed in range(100, 100 + SWEEP):
		built += 1 if _build(seed, _toy()) != null else 0
	assert_gte(built, SWEEP_LEAST, "%d of %d seeds build" % [built, SWEEP])


func test_the_valley_without_a_fork_asked_for_unforked_builds_with_the_hero_on_the_bridge() -> void:
	# `MapGen` has no `forked` argument (it reads `LAYOUT.FORK_LANES`), so this is its path
	# through `ValleyLayout.generate` with `forked` false.
	for seed in SEEDS:
		var layout := ValleyLayout.generate(seed, 40, 24, false, true)
		assert_not_null(layout, "seed %d" % seed)
		var map := ValleyStitcher.build(seed, 40, 24, ValleyLayout.sections(), layout, true)
		assert_not_null(map, "seed %d" % seed)
		if map == null:
			continue
		assert_true(map.forks.is_empty())
		var graph := HeroGraph.from_map(map)
		assert_gte(graph.steps(map.path[0], map.path[map.path.size() - 1]), 0, "seed %d" % seed)
