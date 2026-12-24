## The sockets of the layout valley are few (16 to 20, #661) and spread over the road: how much of
## it is left with no socket in a level 1 Spool Guard's range, over fixed seeds.
extends GutTest

const KEEP := preload("res://content/valley/heartkeep_region_rules.gd")
const SEEDS := 60
## The share of road cells with no socket in reach, over all the seeds (percent). Before #661,
## with 24 to 31 sockets, it was 26.
const MOST_BARE_PERCENT := 28
## The longest bare run of the main road: on average over the seeds, and on any seed (cells).
const MOST_RUN_AVERAGE := 6.0
const MOST_RUN := 15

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


func test_every_seed_builds_with_16_to_20_sockets() -> void:
	for index in _maps.size():
		assert_not_null(_maps[index], "seed %d" % (index + 1))
		assert_between(_maps[index].sockets.size(), 16, 20, "seed %d" % (index + 1))


func test_little_of_the_road_has_no_socket_in_reach() -> void:
	var road := 0
	var bare := 0
	for map in _maps:
		for cell: Vector2i in _road(map):
			road += 1
			bare += 1 if _bare(map, cell) else 0
	assert_lte(bare * 100, road * MOST_BARE_PERCENT, "%d of %d cells bare" % [bare, road])


func test_the_main_road_has_no_long_bare_run() -> void:
	var total := 0
	for index in _maps.size():
		var run := 0
		var longest := 0
		for cell in _maps[index].path:
			run = run + 1 if _bare(_maps[index], cell) else 0
			longest = maxi(longest, run)
		assert_lte(longest, MOST_RUN, "seed %d" % (index + 1))
		total += longest
	assert_lte(float(total) / _maps.size(), MOST_RUN_AVERAGE)


func test_the_last_cells_before_the_heartstone_are_mostly_in_reach() -> void:
	var total := 0
	for map in _maps:
		for cell in map.path.slice(-KEEP.HEART_STRETCH):
			total += 1 if _bare(map, cell) else 0
	assert_lte(float(total) / _maps.size(), 1.0, "bare cells of the stretch, on average")
