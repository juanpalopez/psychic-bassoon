## The road cover of the Crossing, the Ridge and the Fold (#661): each region, over fixed seeds,
## leaves less road with no socket in reach than the shuffled placer (`SectionSockets.place`) does
## with the same number of blocks to draw, and the Fold's merge blocks are spread.
extends GutTest

const FOLD := preload("res://content/valley/ancient_fold_region_rules.gd")
const RIDGE := preload("res://content/valley/broken_ridge_region_rules.gd")
const SEEDS := 30
const ATTEMPTS := 20
## The share of the shuffled placer's bare cells a region may leave at most (percent).
const MOST_OF_SHUFFLED := {
	ValleyLayout.Region.BLUEWATER_CROSSING: 85,
	ValleyLayout.Region.BROKEN_RIDGE: 85,
	ValleyLayout.Region.ANCIENT_FOLD: 95,
}

var _layouts: Array[ValleyLayout] = []
var _drawn := {}


func before_all() -> void:
	for map_seed in range(1, SEEDS + 1):
		_layouts.append(ValleyLayout.generate(map_seed, 40, 24))


## Each seed's first draw of the region that passes its checks, as [slot, section, result].
func _draws(region: int) -> Array:
	if not _drawn.has(region):
		var found := []
		for layout in _layouts:
			var slot := layout.slots[region]
			var section := ValleyLayout.sections()[region]
			for attempt in ATTEMPTS:
				var result := section.generate(slot, layout.rng_for(region, attempt))
				if ValleyChecks.section_problems(slot, result, section).is_empty():
					found.append([slot, section, result])
					break
		_drawn[region] = found
	return _drawn[region]


func _bare(result: SectionResult, anchors: Array[Vector2i]) -> int:
	var reach := SectionSockets.coverage_reach(result.road_width)
	var count := 0
	for cell in SectionSpread.road_cells(result):
		var hit := anchors.any(
			func(anchor: Vector2i) -> bool: return SectionSockets.centre_gap(anchor, cell) <= reach
		)
		count += 0 if hit else 1
	return count


func _solid(slot: ValleyPlan.Slot, section: ValleySection, result: SectionResult) -> Array[Rect2i]:
	var blocked := section.reserved(slot)
	for cell in slot.river + result.feeder:
		blocked.append(Rect2i(cell, Vector2i.ONE))
	return blocked


## The region's result with its blocks placed by the shuffled placer instead: the high block of
## the Ridge and the merge blocks of the Fold stay where they are.
func _shuffled(region: int, draw: Array, seed: int) -> Array[Vector2i]:
	var result: SectionResult = draw[2]
	var other := result.copy()
	other.sockets.clear()
	other.socket_levels.clear()
	other.socket_tags.clear()
	var wanted: Vector2i = draw[1].socket_range()
	for index in result.sockets.size():
		var tag := result.socket_tags[index]
		if tag == SectionResult.Tag.HIGH or tag == SectionResult.Tag.MERGE:
			other.add_socket(result.sockets[index], result.socket_levels[index], tag)
	if region == ValleyLayout.Region.BROKEN_RIDGE:
		wanted = RIDGE.LOW_BLOCKS
		wanted += Vector2i(other.sockets.size(), other.sockets.size())
	SectionSockets.place(other, wanted, Rng.create(seed), _solid(draw[0], draw[1], result))
	return other.sockets


func _assert_covers_more(region: int) -> void:
	var placed := 0
	var shuffled := 0
	var draws := _draws(region)
	assert_eq(draws.size(), SEEDS)
	for index in draws.size():
		var result: SectionResult = draws[index][2]
		placed += _bare(result, result.sockets)
		shuffled += _bare(result, _shuffled(region, draws[index], index + 1))
	gut.p("region %d: %d bare cells, %d shuffled" % [region, placed, shuffled])
	assert_lte(placed * 100, shuffled * MOST_OF_SHUFFLED[region])


func test_the_crossing_leaves_less_road_bare_than_the_shuffled_placer() -> void:
	_assert_covers_more(ValleyLayout.Region.BLUEWATER_CROSSING)


func test_the_ridge_leaves_less_road_bare_than_the_shuffled_placer() -> void:
	_assert_covers_more(ValleyLayout.Region.BROKEN_RIDGE)


func test_the_fold_leaves_less_road_bare_than_the_shuffled_placer() -> void:
	_assert_covers_more(ValleyLayout.Region.ANCIENT_FOLD)


## The road cells the merge blocks reach together, against the first blocks near the join that
## keep their gaps (in reading order).
func test_the_merge_blocks_cover_more_road_than_packed_ones() -> void:
	var spread := 0
	var packed := 0
	for draw: Array in _draws(ValleyLayout.Region.ANCIENT_FOLD):
		var result: SectionResult = draw[2]
		var merge: Array[Vector2i] = []
		for index in result.sockets.size():
			if result.socket_tags[index] == SectionResult.Tag.MERGE:
				merge.append(result.sockets[index])
		var bare_result := result.copy()
		bare_result.sockets.clear()
		var reach := FOLD.MERGE_COVER_REACH + SectionSockets.reach_extra(result)
		var near: Array[Vector2i] = []
		for site in SectionSockets.candidates(bare_result, _solid(draw[0], draw[1], result)):
			if SectionSockets.centre_gap(site, result.feeder_join) <= reach:
				near.append(site)
		var first: Array[Vector2i] = []
		(draw[1] as AncientFoldRegion)._pack(near, 0, first)
		var road := SectionSpread.road_cells(result).size()
		spread += road - _bare(result, merge)
		packed += road - _bare(result, first)
	gut.p("merge blocks: %d cells in reach, %d packed" % [spread, packed])
	assert_gt(spread, packed)
