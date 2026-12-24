## `SectionSpread` (#661): the layout valley's sockets go where the road is barest.
extends GutTest

const LAYOUT := preload("res://content/valley/layout_rules.gd")


func _road(length: int, row: int) -> Array[Vector2i]:
	var road: Array[Vector2i] = []
	for x in length:
		road.append(Vector2i(x, row))
	return road


## A straight road along row 4 of a 16 by 10 region.
func _region() -> SectionResult:
	var result := SectionResult.new()
	result.rect = Rect2i(0, 0, 16, 10)
	result.road = _road(16, 4)
	return result


func _bare(result: SectionResult) -> int:
	var reach := SectionSockets.coverage_reach(result.road_width)
	var count := 0
	for cell in result.road:
		var hit := result.sockets.any(
			func(anchor: Vector2i) -> bool: return SectionSockets.centre_gap(anchor, cell) <= reach
		)
		count += 0 if hit else 1
	return count


func test_the_best_site_is_the_one_that_covers_the_bare_road() -> void:
	var result := SectionResult.new()
	result.add_socket(Vector2i(1, 3), 0, SectionResult.Tag.LOW)
	var sites: Array[Vector2i] = [Vector2i(1, 0), Vector2i(8, 3)]
	assert_eq(SectionSpread.best_site(result, sites, _road(12, 2), 3.0), Vector2i(8, 3))


func test_no_site_is_given_when_none_keeps_its_gap() -> void:
	var result := SectionResult.new()
	result.add_socket(Vector2i(1, 3), 0, SectionResult.Tag.LOW)
	var sites: Array[Vector2i] = [Vector2i(2, 3)]
	var road: Array[Vector2i] = [Vector2i(2, 2)]
	assert_eq(SectionSpread.best_site(result, sites, road, 3.0), GameMap.NO_SOCKET)


func test_the_blocks_it_places_cover_the_whole_of_a_straight_road() -> void:
	var result := _region()
	SectionSpread.place(result, Vector2i(5, 5), Rng.create(7), [] as Array[Rect2i])
	assert_eq(result.sockets.size(), 5)
	assert_eq(_bare(result), 0)


func test_the_first_block_covers_the_cells_it_is_given() -> void:
	var result := _region()
	var last := result.road.slice(-4)
	SectionSpread.place(result, Vector2i(1, 1), Rng.create(7), [] as Array[Rect2i], last)
	var reach := SectionSockets.coverage_reach(result.road_width)
	for cell: Vector2i in last:
		assert_lte(SectionSockets.centre_gap(result.sockets[0], cell), reach, str(cell))


func test_it_draws_from_the_stream_what_the_shuffled_placer_draws() -> void:
	var spread_rng := Rng.create(3)
	var plain_rng := Rng.create(3)
	SectionSpread.place(_region(), Vector2i(2, 4), spread_rng, [] as Array[Rect2i])
	SectionSockets.place(_region(), Vector2i(2, 4), plain_rng, [] as Array[Rect2i])
	assert_eq(spread_rng.next_int(1000000), plain_rng.next_int(1000000))


## An empty region of 24 by 20 with no bend counted, unless a test asks for bends.
func _open_region(road: Array[Vector2i]) -> SectionResult:
	var result := SectionResult.new()
	result.rect = Rect2i(0, 0, 24, 20)
	result.road = road
	result.bend_run = 100
	return result


func _place(result: SectionResult, blocks: Vector2i, seed: int) -> void:
	SectionSpread.place(result, blocks, Rng.create(seed), [] as Array[Rect2i])


func test_no_block_is_placed_for_first_cells_that_no_site_reaches() -> void:
	var result := _region()
	var far: Array[Vector2i] = [Vector2i(40, 40)]
	SectionSpread.place(result, Vector2i.ZERO, Rng.create(7), [] as Array[Rect2i], far)
	assert_eq(result.sockets.size(), 0)


func test_a_bend_gets_a_block_of_its_own() -> void:
	var road := _road(12, 4)
	for y in range(5, 14):
		road.append(Vector2i(11, y))
	var result := _open_region(road)
	result.bend_run = 3
	_place(result, Vector2i.ZERO, 7)
	assert_eq(result.socket_tags, [SectionResult.Tag.BEND] as Array[int])
	var gap := SectionSockets.centre_gap(result.sockets[0], Vector2i(11, 4))
	assert_lte(gap, SectionSockets.bend_reach(result))


## A road along row 4 whose second lane leaves it at column 2, runs along row 14 and comes back
## at column 20, with a bridge on each lane.
func _forked_region() -> SectionResult:
	var result := _open_region(_road(24, 4))
	# a band, so that a block beside the lower lane alone is a candidate
	result.road_width = 1.0
	for y in range(4, 15):
		result.branch.append(Vector2i(2, y))
	for x in range(3, 21):
		result.branch.append(Vector2i(x, 14))
	for y in range(13, 3, -1):
		result.branch.append(Vector2i(20, y))
	for spot: Array in [[Vector2i(12, 4), false], [Vector2i(12, 14), true]]:
		var bridge := GameMap.Bridge.new()
		bridge.cell = spot[0]
		bridge.on_branch = spot[1]
		result.bridges.append(bridge)
	return result


func test_a_fork_gets_blocks_on_its_lower_lane_and_at_both_bridges() -> void:
	var result := _forked_region()
	_place(result, Vector2i.ZERO, 7)
	var own := SectionSockets.own_branch(result)
	assert_gte(SectionSockets.blocks_reaching(result, own), LAYOUT.BRANCH_MIN_BLOCKS)
	for on_branch in [false, true]:
		var span := SectionSockets.bridge_cells(result, on_branch)
		assert_true(SectionSockets.reaches_cells(result, span, result.sockets), str(on_branch))


func test_the_road_cells_are_the_road_the_lane_and_the_feeder_once_each() -> void:
	var result := SectionResult.new()
	result.road = [Vector2i(0, 0), Vector2i(1, 0)]
	result.branch = [Vector2i(1, 0), Vector2i(1, 1)]
	result.feeder = [Vector2i(0, 1), Vector2i(0, 0)]
	var cells: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	assert_eq(SectionSpread.road_cells(result), cells)


func test_of_sites_with_equal_bare_road_the_one_with_more_road_in_reach_wins() -> void:
	var result := SectionResult.new()
	result.add_socket(Vector2i(0, 0), 0, SectionResult.Tag.LOW)
	# (1, 1) is already covered; only the second site reaches it again
	var road: Array[Vector2i] = [Vector2i(1, 1), Vector2i(12, 1), Vector2i(1, 6)]
	var sites: Array[Vector2i] = [Vector2i(11, 2), Vector2i(0, 3)]
	assert_eq(SectionSpread.best_site(result, sites, road, 3.0), Vector2i(0, 3))


func test_of_equal_sites_the_first_wins() -> void:
	var road: Array[Vector2i] = [Vector2i(1, 1), Vector2i(12, 1)]
	var sites: Array[Vector2i] = [Vector2i(11, 2), Vector2i(0, 2)]
	var result := SectionResult.new()
	assert_eq(SectionSpread.best_site(result, sites, road, 3.0), Vector2i(11, 2))
	sites.reverse()
	assert_eq(SectionSpread.best_site(result, sites, road, 3.0), Vector2i(0, 2))


func test_the_number_of_blocks_is_drawn_from_the_range() -> void:
	var counts: Array[int] = []
	for seed: int in [1, 2, 3, 4, 5, 6]:
		var result := _open_region(_road(24, 4))
		_place(result, Vector2i(2, 4), seed)
		counts.append(result.sockets.size())
	assert_eq(counts, [4, 2, 3, 4, 2, 3] as Array[int])


func test_the_shuffle_breaks_the_ties_so_seeds_differ() -> void:
	var layouts := {}
	for seed: int in [1, 2, 3, 4, 5, 6]:
		var result := _open_region(_road(24, 4))
		_place(result, Vector2i(3, 3), seed)
		layouts[str(result.sockets)] = true
	assert_gt(layouts.size(), 1)
