## The road bed's outline (#622): lines that meet are one region, and ground the road goes round
## is a hole in it.
extends GutTest

const HALF := 1.0


func _lines(all: Array) -> Array[PackedVector2Array]:
	var lines: Array[PackedVector2Array] = []
	for points: Array in all:
		lines.append(PackedVector2Array(points))
	return lines


func _area(loop: PackedVector2Array) -> float:
	var sum := 0.0
	for i in loop.size():
		sum += loop[i].cross(loop[(i + 1) % loop.size()])
	return sum / 2.0


func test_lanes_that_part_and_meet_are_one_edge_round_one_hole() -> void:
	var trunk := [Vector2(0, 5), Vector2(5, 5), Vector2(5, 2), Vector2(12, 2), Vector2(12, 5)]
	trunk.append(Vector2(17, 5))
	var lane := [Vector2(5, 5), Vector2(5, 8), Vector2(12, 8), Vector2(12, 5)]
	var loops := RoadUnion.outline(_lines([trunk, lane]), HALF, Vector3.ZERO, [])
	assert_eq(loops.size(), 2)
	var signs := loops.map(func(loop: PackedVector2Array) -> float: return signf(_area(loop)))
	signs.sort()
	assert_eq(signs, [-1.0, 1.0], "one outer edge, one hole")
	# the hole keeps the road's full width
	for loop in loops:
		if _area(loop) < 0.0:
			for point in loop:
				assert_between(point.x, 6.0 - 0.02, 11.0 + 0.02)
				assert_between(point.y, 3.0 - 0.02, 7.0 + 0.02)


func test_a_join_is_one_region_and_a_cut_parts_it() -> void:
	var lines := _lines([[Vector2(0, 5), Vector2(12, 5)], [Vector2(6, 0), Vector2(6, 5)]])
	assert_eq(RoadUnion.outline(lines, HALF, Vector3.ZERO, []).size(), 1)
	var cut: Array[Rect2] = [Rect2(8.0, 3.0, 1.0, 4.0)]
	var parted := RoadUnion.outline(lines, HALF, Vector3.ZERO, cut)
	assert_eq(parted.size(), 2)
	for loop in parted:
		assert_gt(_area(loop), 0.0)


## Inside the outline: outer loops counted up, holes counted down.
func _inside(loops: Array[PackedVector2Array], at: Vector2) -> bool:
	var depth := 0
	for loop in loops:
		if Geometry2D.is_point_in_polygon(at, loop):
			depth += 1 if _area(loop) > 0.0 else -1
	return depth > 0


## A line whose band closes on itself (the review of #652): the ground inside stays ground.
func test_a_line_that_curls_back_on_itself_keeps_its_middle_open() -> void:
	var curl: Array = []
	for step in 35:
		curl.append(Vector2.from_angle(deg_to_rad(10.0 * step)) * 3.0)
	var loops := RoadUnion.outline(_lines([curl]), HALF, Vector3.ZERO, [])
	assert_false(_inside(loops, Vector2.ZERO), "the middle")
	assert_true(_inside(loops, Vector2(3, 0)), "the road")
	assert_eq(loops.size(), 2, "no seams and no crumbs where the pieces meet")


## A U that nearly shuts: the ground it goes round is a hole, though the ends almost touch.
func test_a_nearly_closed_u_is_two_loops() -> void:
	var u := [Vector2(0, 0), Vector2(5, 0), Vector2(5, 5), Vector2(1, 5), Vector2(1, 1.4)]
	var loops := RoadUnion.outline(_lines([u]), 0.45, Vector3.ZERO, [])
	assert_eq(loops.size(), 2)
	assert_false(_inside(loops, Vector2(3, 2.5)))


## These strip seeds curl the road round sockets.
func test_no_socket_of_a_curling_strip_road_lies_under_it() -> void:
	for map_seed: int in [111, 155, 187, 203, 221, 228]:
		var game := Game.create_on_strip_valley(map_seed)
		var field := TerrainField.from_map(game.map, game.routes)
		var yard := RoadBedBuilder.heart_yard(game.map, Callable(field, "top_at"))
		var lines := RoadBedBuilder.centrelines(game.routes)
		var loops := RoadUnion.outline(lines, game.map.road_width / 2.0, yard, [])
		var side := Vector2.ONE * game.map.footprint
		var under: Array[Vector2i] = []
		for anchor in game.map.sockets:
			if _inside(loops, Vector2(anchor) + side / 2.0):
				under.append(anchor)
		assert_eq(under, [] as Array[Vector2i], "seed %d" % map_seed)


func test_the_yard_is_road_round_the_heartstone() -> void:
	var lines := _lines([[Vector2(0, 5), Vector2(10, 5)]])
	var loops := RoadUnion.outline(lines, HALF, Vector3(12, 5, 3), [])
	assert_eq(loops.size(), 1)
	assert_true(_inside(loops, Vector2(14.5, 5)), "the yard reaches past the line")


func test_a_hole_that_a_later_line_covers_is_road() -> void:
	var ring := [Vector2(0, 0), Vector2(6, 0), Vector2(6, 6), Vector2(0, 6), Vector2(0, 0)]
	var across := [Vector2(0, 3), Vector2(6, 3)]
	var down := [Vector2(3, 0), Vector2(3, 6)]
	var loops := RoadUnion.outline(_lines([ring, across, down]), HALF, Vector3.ZERO, [])
	assert_true(_inside(loops, Vector2(3, 3)))
	assert_false(_inside(loops, Vector2(1.5, 1.5)), "a quarter is still open")


func test_a_cut_into_a_hole_opens_it_to_the_outside() -> void:
	var ring := [Vector2(0, 0), Vector2(8, 0), Vector2(8, 8), Vector2(0, 8), Vector2(0, 0)]
	var cut: Array[Rect2] = [Rect2(3.0, -2.0, 2.0, 5.0)]
	var loops := RoadUnion.outline(_lines([ring]), HALF, Vector3.ZERO, cut)
	assert_eq(loops.size(), 1, "the hole is part of the outer edge now")
	assert_gt(_area(loops[0]), 0.0)


func test_a_straight_edge_is_thinned_to_few_points() -> void:
	var loops := RoadUnion.outline(
		_lines([[Vector2(0, 0), Vector2(30, 0)]]), HALF, Vector3.ZERO, []
	)
	assert_eq(loops.size(), 1)
	assert_lt(loops[0].size(), 40)


## A spur drawn from the middle of a ring outwards: its far pieces meet the hole before any of
## them reaches its edge.
func test_a_spur_into_a_ring_is_road_whichever_end_it_is_drawn_from() -> void:
	var ring := [Vector2(0, 0), Vector2(16, 0), Vector2(16, 16), Vector2(0, 16), Vector2(0, 0)]
	for spur: Array in [[Vector2(8, 8), Vector2(0, 8)], [Vector2(0, 8), Vector2(8, 8)]]:
		var loops := RoadUnion.outline(_lines([ring, spur]), HALF, Vector3.ZERO, [])
		for x in [1.5, 3.0, 5.0, 7.0, 8.0]:
			assert_true(_inside(loops, Vector2(x, 8)), "%s from %s" % [x, spur[0]])
		assert_false(_inside(loops, Vector2(8, 4)), "beside the spur")
