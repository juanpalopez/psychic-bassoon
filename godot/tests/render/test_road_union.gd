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
