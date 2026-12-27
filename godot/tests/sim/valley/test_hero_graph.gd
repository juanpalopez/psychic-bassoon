extends GutTest

const SEEDS: Array[int] = [1, 42, 2026, 104729, 4294967295]


func _stub_valley(seed: int) -> Array[SectionResult]:
	var plan := ValleyPlan.create(seed, 32, 20)
	# Straight stand-ins, so the tests do not depend on the real sections' shapes.
	var section := StraightSection.new()
	var results: Array[SectionResult] = []
	for slot in plan.slots:
		results.append(section.generate(slot, ValleyPlan.section_rng(seed, slot.id, 0)))
	return results


func _wall(result: SectionResult, x: int) -> void:
	for y in range(result.rect.position.y, result.rect.end.y):
		result.set_walkable(Vector2i(x, y), false)


func test_an_open_valley_has_no_hero_problems() -> void:
	for seed in SEEDS:
		assert_eq(HeroGraph.problems(_stub_valley(seed)).size(), 0, "seed %d" % seed)


func test_a_wall_across_a_strip_fails_and_names_the_strip_past_it() -> void:
	var results := _stub_valley(42)
	var strip := results[ValleyPlan.Id.BLUEWATER_CROSSING]
	_wall(strip, strip.rect.position.x + 1)
	var problems := HeroGraph.problems(results)
	assert_gt(problems.size(), 0)
	assert_eq(problems[0].section, ValleyPlan.Id.BLUEWATER_CROSSING)


func test_a_wall_across_the_meadow_fails() -> void:
	var results := _stub_valley(2026)
	var meadow := results[ValleyPlan.Id.SUNKEN_MEADOW]
	_wall(meadow, meadow.rect.position.x + 1)
	assert_gt(HeroGraph.problems(results).size(), 0)


func test_the_valley_checks_run_the_hero_graph() -> void:
	var results := _stub_valley(42)
	var strip := results[ValleyPlan.Id.BROKEN_RIDGE]
	_wall(strip, strip.rect.position.x + 1)
	assert_gt(ValleyChecks.valley_problems(results).size(), 0)


func test_unwalkable_cells_that_do_not_cut_the_graph_pass() -> void:
	var results := _stub_valley(42)
	var meadow := results[ValleyPlan.Id.SUNKEN_MEADOW]
	meadow.set_walkable(meadow.rect.position + Vector2i(1, 1), false)
	assert_eq(HeroGraph.problems(results).size(), 0)


func test_travel_steps_counts_steps_and_reports_cut_off_cells() -> void:
	var results := _stub_valley(42)
	var from := results[0].road[0]
	assert_eq(HeroGraph.travel_steps(results, from, from), 0)
	assert_eq(HeroGraph.travel_steps(results, from, from + Vector2i(3, 0)), 3)
	var strip := results[1]
	_wall(strip, strip.rect.position.x + 1)
	assert_eq(HeroGraph.travel_steps(results, from, results[5].road[0]), -1)


func test_a_bridge_cell_stays_walkable() -> void:
	var results := _stub_valley(42)
	var strip := results[ValleyPlan.Id.BLUEWATER_CROSSING]
	var cell := strip.rect.position + Vector2i(1, 5)
	strip.set_walkable(cell, false)
	var bridge := GameMap.Bridge.new()
	bridge.cell = cell
	strip.bridges.append(bridge)
	assert_ne(HeroGraph.travel_steps(results, cell + Vector2i.LEFT, cell + Vector2i.RIGHT), -1)


func test_a_cap_lower_than_the_walk_fails_and_names_the_target() -> void:
	var results := _stub_valley(42)
	var low: Array[Vector2i] = [Vector2i(ValleyPlan.Id.HEARTKEEP_APPROACH, 1)]
	var problems := HeroGraph.problems(results, low)
	assert_eq(problems.size(), 1)
	assert_eq(problems[0].section, ValleyPlan.Id.HEARTKEEP_APPROACH)


func test_the_real_sections_leave_the_hero_a_way_through_for_many_seeds() -> void:
	for seed in range(1, 301):
		var plan := ValleyPlan.create(seed, 32, 20)
		var sections := ValleySections.all()
		var results: Array[SectionResult] = []
		for slot in plan.slots:
			results.append(
				sections[slot.id].generate(slot, ValleyPlan.section_rng(seed, slot.id, 0))
			)
		var problems := HeroGraph.problems(results)
		var texts := problems.map(func(p: ValleyChecks.Problem) -> String: return p.text)
		assert_eq(problems.size(), 0, "seed %d: %s" % [seed, texts])


func test_any_number_of_zones_is_judged() -> void:
	var results := _stub_valley(42)
	results.resize(4)
	var caps: Array[Vector2i] = [Vector2i(ValleyPlan.Id.BLUEWATER_CROSSING, 40)]
	assert_eq(HeroGraph.problems(results, caps).size(), 0, "four zones, no early return")
	var strip := results[ValleyPlan.Id.BLUEWATER_CROSSING]
	_wall(strip, strip.rect.position.x + 1)
	assert_gt(HeroGraph.problems(results, caps).size(), 0, "a wall in four zones is found")


func test_a_cap_names_every_zone_of_its_kit() -> void:
	var results := _stub_valley(42)
	# (`_stub_valley` builds fresh results on each call, so nothing is shared)
	# a second zone of the same kit: the Meadow's result played as another Crossing
	var twin := results[ValleyPlan.Id.SUNKEN_MEADOW]
	twin.role = ValleyPlan.Id.BLUEWATER_CROSSING
	var low: Array[Vector2i] = [Vector2i(ValleyPlan.Id.BLUEWATER_CROSSING, 1)]
	var problems := HeroGraph.problems(results, low, ValleyPlan.Id.OUTER_MARCH)
	var named: Array[int] = []
	for problem in problems:
		named.append(problem.section)
	assert_eq(named, [ValleyPlan.Id.BLUEWATER_CROSSING, ValleyPlan.Id.SUNKEN_MEADOW])


func test_the_walk_starts_in_the_zone_the_layout_names() -> void:
	var results := _stub_valley(42)
	var low: Array[Vector2i] = [Vector2i(ValleyPlan.Id.OUTER_MARCH, 1)]
	# from the Meadow (the default start) the March is far; from the March itself it is 0 steps
	assert_eq(HeroGraph.problems(results, low).size(), 1)
	assert_eq(HeroGraph.problems(results, low, ValleyPlan.Id.OUTER_MARCH).size(), 0)


func test_a_layout_carries_its_start_and_caps_from_its_tuning() -> void:
	var layout := ValleyLayout.generate(7, 40, 24)
	assert_eq(layout.hero_start, ValleyLayout.Region.SUNKEN_MEADOW, "a slot id")
	assert_eq(layout.hero_caps.size(), 3)
	assert_eq(layout.hero_caps[0], Vector2i(ValleyPlan.Id.BROKEN_RIDGE, 37))
	assert_eq(ValleyPlan.create(7, 32, 20).hero_start, -1, "the strip valley starts in its Meadow")


## A 5 by 4 board with a wall in column 2 that is open only in the bottom row, and a closed cell
## off on its own.
func _walled_board() -> HeroGraph:
	var graph := HeroGraph.new()
	graph.cols = 5
	graph.rows = 4
	graph.open.resize(20)
	graph.open.fill(1)
	for y in 3:
		graph.open[y * 5 + 2] = 0
	graph.open[4] = 0
	return graph


func test_distances_walk_round_a_wall_and_stop_at_closed_cells() -> void:
	var graph := _walled_board()
	var expected := PackedInt32Array(
		[0, 1, -1, 9, -1, 1, 2, -1, 8, 9, 2, 3, -1, 7, 8, 3, 4, 5, 6, 7]
	)
	assert_eq(graph._distances(Vector2i.ZERO), expected)
	assert_eq(graph.steps(Vector2i.ZERO, Vector2i(3, 0)), 9)
	assert_eq(graph.steps(Vector2i.ZERO, Vector2i(2, 0)), -1, "a closed end")
	assert_eq(graph.steps(Vector2i(2, 0), Vector2i.ZERO), -1, "a closed start")


func test_distances_from_a_closed_or_off_board_cell_reach_nothing() -> void:
	var graph := _walled_board()
	for start in [Vector2i(2, 0), Vector2i(-1, -1), Vector2i(5, 0)]:
		for steps in graph._distances(start):
			assert_eq(steps, -1, "from %s" % start)
	assert_eq(graph.steps(Vector2i.ZERO, Vector2i(-1, -1)), -1)


func test_a_cap_is_met_by_exactly_the_walk_and_names_the_steps() -> void:
	var results := _stub_valley(42)
	var graph := HeroGraph.create(results)
	var from := graph._anchor(results[ValleyPlan.Id.SUNKEN_MEADOW].rect)
	var walk := graph.steps(from, graph._anchor(results[0].rect))
	var exact: Array[Vector2i] = [Vector2i(ValleyPlan.Id.OUTER_MARCH, walk)]
	assert_eq(HeroGraph.problems(results, exact).size(), 0)
	var short: Array[Vector2i] = [Vector2i(ValleyPlan.Id.OUTER_MARCH, walk - 1)]
	var problems := HeroGraph.problems(results, short)
	assert_eq(problems.size(), 1)
	assert_eq(problems[0].text, "the hero needs %d steps from the start, cap %d" % [walk, walk - 1])


func test_a_cap_on_a_zone_with_no_open_cell_reports_it_unreachable() -> void:
	# the last zone: walling the first would close the spawn, and the caps are not read then
	var results := _stub_valley(42)
	var keep := results[results.size() - 1]
	for x in range(keep.rect.position.x, keep.rect.end.x):
		_wall(keep, x)
	var caps: Array[Vector2i] = [Vector2i(ValleyPlan.Id.HEARTKEEP_APPROACH, 100)]
	var problems := HeroGraph.problems(results, caps, ValleyPlan.Id.SUNKEN_MEADOW)
	assert_eq(problems.size(), 1)
	assert_eq(problems[0].text, "the hero needs -1 steps from the start, cap 100")
