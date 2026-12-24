## The bed laid from an outline (#622): two lanes that part and meet leave one hole, filled round
## it and never across it.
extends GutTest

const HALF := 1.0


func _loops() -> Array[PackedVector2Array]:
	var trunk := PackedVector2Array(
		[
			Vector2(0, 5),
			Vector2(5, 5),
			Vector2(5, 2),
			Vector2(12, 2),
			Vector2(12, 5),
			Vector2(17, 5)
		]
	)
	var lane := PackedVector2Array([Vector2(5, 5), Vector2(5, 8), Vector2(12, 8), Vector2(12, 5)])
	var lines: Array[PackedVector2Array] = [trunk, lane]
	return RoadUnion.outline(lines, HALF, Vector3.ZERO, [])


func _hole(loops: Array[PackedVector2Array]) -> PackedVector2Array:
	for loop in loops:
		if RoadUnion.area(loop) < 0.0:
			return loop
	return PackedVector2Array()


func test_the_pieces_fill_the_outline_and_not_its_hole() -> void:
	var loops := _loops()
	var hole := _hole(loops)
	var wanted := 0.0
	for loop in loops:
		wanted += RoadUnion.area(loop)
	var filled := 0.0
	for piece in RoadCurbs.pieces(loops):
		var indices := Geometry2D.triangulate_polygon(piece)
		assert_false(indices.is_empty(), "a piece that cannot be filled")
		for k in range(0, indices.size(), 3):
			var a := piece[indices[k]]
			var b := piece[indices[k + 1]]
			var c := piece[indices[k + 2]]
			filled += absf((b - a).cross(c - a)) / 2.0
			assert_false(Geometry2D.is_point_in_polygon((a + b + c) / 3.0, hole))
	assert_almost_eq(filled, wanted, 0.05)


func test_the_curbs_round_the_hole_face_into_the_road() -> void:
	var hole := _hole(_loops())
	var open := RoadCurbs.open_edges(hole, [])
	var ways := RoadCurbs.inward(hole, open)
	assert_gt(hole.size(), 3)
	for i in hole.size():
		assert_false(Geometry2D.is_point_in_polygon(hole[i] + ways[i] * 0.2, hole), "%d" % i)


func test_the_bed_is_laid_from_the_outline() -> void:
	var ribbon := RoadBedBuilder.Ribbon.new()
	RoadCurbs.add(ribbon, _loops(), [], [], HALF, func(_cell: Vector2i) -> float: return 0.0)
	assert_gt(ribbon.triangle_count(), 0)
	assert_eq(get_errors().size(), 0)
