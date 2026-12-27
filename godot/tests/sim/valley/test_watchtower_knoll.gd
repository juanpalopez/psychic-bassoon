## The piece interface and the watchtower knoll (#574, `docs/rfcs/2026-12-10-layout-library.md`,
## sections 5 and 9): the piece alone on a hand-made section, then on the layout valley with a test
## layout that lists it (the game board's layout lists no piece).
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")
const LAYOUT := preload("res://content/valley/layout_rules.gd")
const KNOLL := preload("res://content/valley/watchtower_knoll_rules.gd")
const MAP_RULES := preload("res://content/map_rules.gd")
## The zones the test layout lists the knoll in, and the least seeds of the 30 it must be placed on
## (24 of 30 measured; the report line prints the real number).
const ZONES: Array[String] = [
	"outer_march", "sunken_meadow", "bluewater_crossing", "ancient_fold", "heartkeep_approach"
]
const PLACED_LEAST := 22
const SEEDS: Array[int] = [
	1,
	2,
	3,
	4,
	5,
	6,
	7,
	8,
	9,
	10,
	11,
	12,
	13,
	14,
	15,
	16,
	17,
	18,
	19,
	20,
	21,
	22,
	23,
	24,
	25,
	26,
	27,
	28,
	29,
	30,
]  # gdlint: disable=max-line-length

var _on := _data(100)
var _off := VALLEY.DATA
## The maps with and without the piece by seed, for the tests that only read them.
var _built := {}


func _data(chance: int) -> Dictionary:
	var data := VALLEY.DATA.duplicate(true)
	data["pieces"] = [{"piece": "watchtowerKnoll", "zones": ZONES, "chance": chance}]
	return data


func _build(seed: int, data: Dictionary) -> GameMap:
	var layout := ValleyLayout.generate(seed, 40, 24, true, true, data)
	if layout == null:
		return null
	return ValleyStitcher.build(seed, 40, 24, ValleyLayout.sections(data), layout, true)


## `_build`, made once: not for a test that compares two generations.
func _shared(seed: int, data: Dictionary) -> GameMap:
	var key := [seed, data]
	if not _built.has(key):
		_built[key] = _build(seed, data)
	return _built[key]


## A flat section 14 by 24 with its road straight along row 12.
func _flat() -> Array:
	var slot := ValleyPlan.Slot.new()
	slot.rect = Rect2i(0, 0, 14, 24)
	slot.margin = Vector2i(1, 1)
	slot.road_width = 2.0
	var result := SectionResult.create(slot)
	result.road_width = 2.0
	for x in 14:
		result.road.append(Vector2i(x, 12))
	result.road_curve = RoadCurve.from_cells(result.road)
	return [slot, result]


## True when a road cell of the footprint stands above the ground (the hill covers the road).
func _raised_road(map: GameMap, footprint: Rect2i) -> bool:
	for y in range(footprint.position.y, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			if map.tiles[y][x] == GameMap.Tile.ROAD and map.heights[y][x] != 0:
				return true
	return false


## The knoll's socket in a map built with it: the one socket the same seed lacks without it.
func _knoll_anchor(on: GameMap, off: GameMap) -> Vector2i:
	for anchor in on.sockets:
		if not off.sockets.has(anchor):
			return anchor
	return Vector2i(-1, -1)


func _components(map: GameMap) -> int:
	var graph := HeroGraph.from_map(map)
	var seen := {}
	var found := 0
	for y in map.rows:
		for x in map.cols:
			var cell := Vector2i(x, y)
			if seen.has(cell) or not graph.is_open(cell):
				continue
			found += 1
			var open: Array[Vector2i] = [cell]
			seen[cell] = true
			while not open.is_empty():
				var here: Vector2i = open.pop_back()
				for side in HeroGraph.NEIGHBOURS:
					if graph.is_open(here + side) and not seen.has(here + side):
						seen[here + side] = true
						open.append(here + side)
	return found


func test_the_piece_fits_its_footprint_and_keeps_off_the_road() -> void:
	var made := _flat()
	var slot: ValleyPlan.Slot = made[0]
	var result: SectionResult = made[1]
	var piece := WatchtowerKnoll.new()
	var anchors := piece.anchors(slot, result, [] as Array[Rect2i], 0)
	assert_false(anchors.is_empty(), "a flat section beside a straight road has room")
	for anchor in anchors:
		var footprint := piece.footprint(anchor)
		assert_eq(footprint.size, Vector2i.ONE * (MAP_RULES.GAME_SOCKET_FOOTPRINT + 2 * KNOLL.RING))
		assert_true(
			slot.rect.encloses(footprint), "the footprint is inside the zone at %s" % anchor
		)
		var block := Rect2i(anchor, Vector2i.ONE * MAP_RULES.GAME_SOCKET_FOOTPRINT)
		assert_true(
			SectionSockets.off_band(result, block), "the socket is off the band at %s" % anchor
		)
		assert_true(
			SectionSockets.reaches(result, block), "the socket reaches the road at %s" % anchor
		)


func test_the_piece_keeps_off_the_river_and_other_sockets() -> void:
	var made := _flat()
	var slot: ValleyPlan.Slot = made[0]
	var result: SectionResult = made[1]
	for y in 24:
		slot.river.append(Vector2i(7, y))
	result.add_socket(Vector2i(2, 8), 0, SectionResult.Tag.LOW)
	var piece := WatchtowerKnoll.new()
	for anchor in piece.anchors(slot, result, [] as Array[Rect2i], 1):
		var footprint := piece.footprint(anchor)
		for cell in slot.river:
			assert_false(footprint.grow(1).has_point(cell), "river cell %s at %s" % [cell, anchor])
		assert_true(SectionSockets.blocks_apart(anchor, Vector2i(2, 8)), "anchor %s" % anchor)
		assert_false(footprint.intersects(Rect2i(Vector2i(2, 8), Vector2i(2, 2))))


func test_the_piece_declines_when_the_map_is_at_its_socket_ceiling() -> void:
	var made := _flat()
	var slot: ValleyPlan.Slot = made[0]
	var result: SectionResult = made[1]
	var piece := WatchtowerKnoll.new()
	assert_false(
		piece.anchors(slot, result, [] as Array[Rect2i], KNOLL.SOCKET_TOTAL_MAX - 1).is_empty()
	)
	assert_true(piece.anchors(slot, result, [] as Array[Rect2i], KNOLL.SOCKET_TOTAL_MAX).is_empty())


func test_writing_the_piece_raises_a_high_socket_on_a_hill() -> void:
	var made := _flat()
	var slot: ValleyPlan.Slot = made[0]
	var result: SectionResult = made[1]
	var piece := WatchtowerKnoll.new()
	var anchor := piece.anchors(slot, result, [] as Array[Rect2i], 0)[0]
	piece.write(result, anchor)
	assert_eq(result.sockets, [anchor] as Array[Vector2i])
	assert_eq(result.socket_tags, [SectionResult.Tag.HIGH] as Array[int])
	assert_eq(result.socket_levels, [KNOLL.SOCKET_LEVEL] as Array[int])
	assert_eq(result.piece_sockets, 1)
	var footprint := piece.footprint(anchor)
	var block := Rect2i(anchor, Vector2i.ONE * MAP_RULES.GAME_SOCKET_FOOTPRINT)
	var raised := 0
	for y in range(footprint.position.y, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			var cell := Vector2i(x, y)
			var inside := block.has_point(cell)
			if inside:
				assert_eq(result.height_at(cell), KNOLL.SOCKET_LEVEL)
			else:
				raised += 1 if result.height_at(cell) == KNOLL.RING_LEVEL else 0
			assert_eq(result.is_walkable(cell), not inside, "only the socket is closed to the hero")
			assert_false(result.road.has(cell) and result.height_at(cell) != 0, "no road is raised")
	assert_gt(raised, 0, "the socket stands on a hill")


func test_a_short_stretch_of_road_is_no_place_for_the_knoll() -> void:
	var made := _flat()
	var slot: ValleyPlan.Slot = made[0]
	var result: SectionResult = made[1]
	result.road = [Vector2i(5, 12), Vector2i(6, 12), Vector2i(7, 12), Vector2i(8, 12)]
	result.road_curve = RoadCurve.from_cells(result.road)
	var piece := WatchtowerKnoll.new()
	assert_true(piece.anchors(slot, result, [] as Array[Rect2i], 0).is_empty())


func test_the_socket_ceiling_is_the_sum_of_the_kits_maxima() -> void:
	var most := 0
	for section in ValleyLayout.sections():
		most += section.socket_range().y
	assert_eq(KNOLL.SOCKET_TOTAL_MAX, most, "the board's top is what the six kits can place")


func test_a_copy_of_a_result_is_independent() -> void:
	var made := _flat()
	var result: SectionResult = made[1]
	var copy := result.copy()
	copy.add_socket(Vector2i(2, 2), 0, SectionResult.Tag.LOW)
	copy.set_height(Vector2i(3, 3), 2)
	copy.set_walkable(Vector2i(3, 3), false)
	assert_true(result.sockets.is_empty())
	assert_eq(result.height_at(Vector2i(3, 3)), 0)
	assert_true(result.is_walkable(Vector2i(3, 3)))
	assert_eq(copy.road, result.road)


func test_the_knoll_is_placed_on_most_of_30_seeds_and_every_seed_stitches() -> void:
	var placed := 0
	for seed in SEEDS:
		var on := _shared(seed, _on)
		var off := _shared(seed, _off)
		assert_not_null(on, "seed %d stitches with the piece on" % seed)
		assert_not_null(off, "seed %d stitches" % seed)
		if on == null or off == null:
			continue
		var anchor := _knoll_anchor(on, off)
		if anchor.x < 0:
			assert_eq(on.sockets, off.sockets, "seed %d: no knoll, the map is the plain one" % seed)
			continue
		placed += 1
		assert_eq(on.sockets.size(), off.sockets.size() + 1, "seed %d: one socket more" % seed)
		assert_between(on.sockets.size(), LAYOUT.SOCKET_TOTAL_RANGE.x, KNOLL.SOCKET_TOTAL_MAX)
	gut.p("the knoll was placed on %d of %d seeds" % [placed, SEEDS.size()])
	assert_gte(placed, PLACED_LEAST, "placed on %d of %d seeds" % [placed, SEEDS.size()])


func test_a_placed_knoll_is_high_and_keeps_to_the_rules() -> void:
	for seed in SEEDS:
		var on := _shared(seed, _on)
		var off := _shared(seed, _off)
		var anchor := _knoll_anchor(on, off)
		if anchor.x < 0:
			continue
		var footprint := Rect2i(anchor, Vector2i.ONE * 2).grow(KNOLL.RING)
		assert_true(Rect2i(0, 0, on.cols, on.rows).encloses(footprint), "seed %d fits" % seed)
		assert_eq(on.elevation[anchor.y][anchor.x], KNOLL.SOCKET_LEVEL, "seed %d: high" % seed)
		assert_false(_raised_road(on, footprint), "seed %d: the road band is not raised" % seed)
		for cell in on.river:
			assert_false(footprint.grow(1).has_point(cell), "seed %d: the river is free" % seed)
		var high := 0
		for socket in on.sockets:
			high += 1 if on.elevation[socket.y][socket.x] > 0 else 0
		assert_lte(high * 100, on.sockets.size() * 20, "seed %d: the high-ground share" % seed)
		assert_eq(
			_components(on), _components(off), "seed %d: the walkable ground stays whole" % seed
		)
		var graph := HeroGraph.from_map(on)
		assert_gte(
			graph.steps(on.path[0], on.path[on.path.size() - 1]),
			0,
			"seed %d: the hero walks" % seed
		)


func test_the_knoll_is_deterministic_from_the_seed() -> void:
	for seed in [1, 2, 3]:
		var one := _build(seed, _on)
		var two := _build(seed, _on)
		assert_eq(one.sockets, two.sockets)
		assert_eq(one.heights, two.heights)
		assert_eq(one.walkable, two.walkable)


func test_a_chance_of_zero_and_a_layout_without_pieces_draw_the_same_map() -> void:
	for seed in [1, 2, 3, 4]:
		var zero := _build(seed, _data(0))
		var none := _build(seed, _off)
		assert_eq(zero.sockets, none.sockets)
		assert_eq(zero.heights, none.heights)
		assert_eq(zero.walkable, none.walkable)
		assert_eq(zero.tiles, none.tiles)


func test_a_piece_the_checks_refuse_leaves_the_map_as_it_was() -> void:
	# The Ridge wants exactly one high block, so a knoll there is never kept. `LayoutCheck`
	# refuses a layout that lists it, so the plan is built by hand to reach the fallback.
	for seed in [1, 2, 3]:
		var layout := ValleyLayout.generate(seed, 40, 24, true, true)
		var sections := ValleyLayout.sections()
		var plain := ValleyStitcher.build(seed, 40, 24, sections, layout, true)
		var slots: Array[int] = []
		for slot in layout.slots:
			if slot.role == ValleyPlan.Id.BROKEN_RIDGE:
				slots.append(slot.id)
		layout.pieces = [{"piece": "watchtowerKnoll", "chance": 100, "slots": slots}]
		var with_piece := ValleyStitcher.build(seed, 40, 24, sections, layout, true)
		assert_not_null(with_piece, "seed %d still builds" % seed)
		assert_eq(with_piece.sockets, plain.sockets)
		assert_eq(with_piece.heights, plain.heights)


func test_a_square_is_off_the_band_when_no_cell_of_it_is_within_the_band() -> void:
	var result: SectionResult = _flat()[1]
	# the band is 2 wide around the centre line through y = 12.5
	assert_true(SectionSockets.square_off_band(result, Rect2i(4, 7, 4, 4)))
	assert_false(SectionSockets.square_off_band(result, Rect2i(4, 8, 4, 4)))
	assert_eq(SectionSockets.square_gap(result, Rect2i(4, 7, 4, 4)), 1.5)


func test_the_game_board_places_no_piece() -> void:
	var layout := ValleyLayout.generate(1, 40, 24, true, true)
	assert_true(layout.pieces.is_empty())
