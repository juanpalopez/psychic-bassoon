## The sockets of the layout valley are few (18 to 20, #661) and spread over the road: how much of
## it is left with no socket in a level 1 Spool Guard's range, over fixed seeds.
extends GutTest

const KEEP := preload("res://content/valley/heartkeep_region_rules.gd")
const LAYOUT := preload("res://content/valley/layout_rules.gd")
const SEEDS := 60
## Seeds whose longest bare run was over the cap before the valley checks rejected it (#661).
const LONG_RUN_SEEDS: Array[int] = [661, 699]
## The share of road cells with no socket in reach, over all the seeds (percent). Before #661,
## with 24 to 31 sockets, it was 26.
const MOST_BARE_PERCENT := 28
## The longest bare run of the main road: on average over the seeds, and on any seed (cells).
const MOST_RUN_AVERAGE := 6.0

var _maps: Array[GameMap] = []


func before_all() -> void:
	for map_seed in range(1, SEEDS + 1):
		_maps.append(MapGen.generate_layout_valley(map_seed))


func _bare(map: GameMap, cell: Vector2i) -> bool:
	var reach := SectionSockets.coverage_reach(map.road_width)
	return not map.sockets.any(
		func(anchor: Vector2i) -> bool: return SectionSockets.centre_gap(anchor, cell) <= reach
	)


func _road(map: GameMap) -> Dictionary:
	var cells := {}
	for route: Array in map.routes:
		for cell: Vector2i in route:
			cells[cell] = true
	return cells


func _longest_run(map: GameMap) -> int:
	var run := 0
	var longest := 0
	for cell in map.path:
		run = run + 1 if _bare(map, cell) else 0
		longest = maxi(longest, run)
	return longest


func test_every_seed_builds_with_18_to_20_sockets() -> void:
	for index in _maps.size():
		assert_not_null(_maps[index], "seed %d" % (index + 1))
		var count := _maps[index].sockets.size()
		var range := LAYOUT.SOCKET_TOTAL_RANGE
		assert_between(count, range.x, range.y, "seed %d" % (index + 1))


func test_little_of_the_road_has_no_socket_in_reach() -> void:
	var road := 0
	var bare := 0
	for map in _maps:
		for cell: Vector2i in _road(map):
			road += 1
			bare += 1 if _bare(map, cell) else 0
	assert_lte(bare * 100, road * MOST_BARE_PERCENT, "%d of %d cells bare" % [bare, road])


func test_the_main_road_has_no_long_bare_run() -> void:
	assert_eq(LAYOUT.MAIN_BARE_RUN_MAX, 15, "the owner's cap")
	var total := 0
	for index in _maps.size():
		var longest := _longest_run(_maps[index])
		assert_lte(longest, LAYOUT.MAIN_BARE_RUN_MAX, "seed %d" % (index + 1))
		total += longest
	assert_lte(float(total) / _maps.size(), MOST_RUN_AVERAGE)
	for map_seed in LONG_RUN_SEEDS:
		var map := MapGen.generate_layout_valley(map_seed)
		assert_lte(_longest_run(map), LAYOUT.MAIN_BARE_RUN_MAX, "seed %d" % map_seed)


func test_a_valley_with_a_longer_bare_run_draws_the_section_that_holds_it() -> void:
	var near := SectionResult.new()
	near.id = 0
	near.road_width = 1.0
	for x in 8:
		near.road.append(Vector2i(x, 4))
	near.add_socket(Vector2i(0, 5), 0, SectionResult.Tag.LOW)
	var far := SectionResult.new()
	far.id = 1
	far.road_width = 1.0
	for x in range(8, 30):
		far.road.append(Vector2i(x, 4))
	var results: Array[SectionResult] = [near, far]
	var reach := SectionSockets.coverage_reach(1.0)
	var bare := 0
	for cell in near.road + far.road:
		bare += 0 if SectionSockets.centre_gap(Vector2i(0, 5), cell) <= reach else 1
	assert_eq(ValleyChecks._bare_run_problems(results, bare), [] as Array[ValleyChecks.Problem])
	var found := ValleyChecks._bare_run_problems(results, bare - 1)
	assert_eq(found.size(), 1)
	assert_eq(found[0].section, 1)


func test_the_last_cells_before_the_heartstone_are_mostly_in_reach() -> void:
	var total := 0
	for map in _maps:
		for cell in map.path.slice(-KEEP.HEART_STRETCH):
			total += 1 if _bare(map, cell) else 0
	assert_lte(float(total) / _maps.size(), 1.0, "bare cells of the stretch, on average")
