## `SectionSpread` (#661): the layout valley's sockets go where the road is barest.
extends GutTest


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
