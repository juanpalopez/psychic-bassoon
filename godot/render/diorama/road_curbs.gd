## The road bed's surface from its outline (`RoadUnion`): round every loop a curb (the outer
## edge on the ground, the lip's crest, the bed at its foot and a strip of bed in from it), then
## the flat bed inside. UV.x runs along the loop and UV.y is how far out across the bed, 1 at the
## outer edge, as `road_bed.gdshader` reads them.
class_name RoadCurbs
extends RefCounted

const LOOKS := preload("res://render/diorama/diorama_looks.gd")
## A point is on a cut's edge within this (cells).
const ON_EDGE := 0.003
## How far into the road a point reads its ground, so one on a cut reads its bank (cells).
const INSET := 0.02


## Adds the bed within `loops` to `ribbon`. `cuts` are where the road stops with no curb, `banks`
## where the water cuts it short (the curb lies flat there, so it never stands in the road),
## `half` the road's half width, and `height_fn(cell)` the ground.
static func add(
	ribbon: RoadBedBuilder.Ribbon,
	loops: Array[PackedVector2Array],
	cuts: Array[Rect2],
	banks: Array[Rect2],
	half: float,
	height_fn: Callable
) -> void:
	# in from the edge to where the shader's curb shade has faded out
	var inner := LOOKS.CURB_WIDTH + 0.13 * half
	var insides: Array[PackedVector2Array] = []
	for loop in loops:
		insides.append(_curb(ribbon, loop, cuts, banks, inner, half, height_fn))
	for piece in pieces(insides):
		var first := ribbon.vertex_count()
		var middle := Vector2.ZERO
		for point in piece:
			middle += point / float(piece.size())
		var indices := Geometry2D.triangulate_polygon(piece)
		if indices.is_empty():
			push_error("road bed piece of %d points could not be filled" % piece.size())
		for point in piece:
			var ground := _ground(point + (middle - point).limit_length(INSET), height_fn)
			ribbon.add(_at(point, ground + LOOKS.BED_LIFT), Vector2(0.0, 1.0 - inner / half))
		for k in range(0, indices.size(), 3):
			ribbon.triangle(first + indices[k], first + indices[k + 1], first + indices[k + 2])


## The curb round one loop; returns the loop `inner` in from it, where the flat bed begins.
static func _curb(
	ribbon: RoadBedBuilder.Ribbon,
	loop: PackedVector2Array,
	cuts: Array[Rect2],
	banks: Array[Rect2],
	inner: float,
	half: float,
	height_fn: Callable
) -> PackedVector2Array:
	var open := open_edges(loop, cuts)
	var bank := open_edges(loop, banks)
	var ways := inward(loop, open)
	var count := loop.size()
	var inside := PackedVector2Array()
	var first := ribbon.vertex_count()
	var along := 0.0
	# the first point comes round again at the end, so the texture runs on to the join
	for k in count + 1:
		var i := k % count
		if k > 0:
			along += loop[i].distance_to(loop[k - 1])
		var foot := loop[i] + ways[i] * inner
		var ground := _ground(foot + ways[i].limit_length(INSET), height_fn)
		var bed := ground + LOOKS.BED_LIFT
		var flat := bank[i] == 1 or bank[(i + count - 1) % count] == 1
		var steps: Array[Vector2] = [
			Vector2(0.0, ground + LOOKS.EDGE_LIFT),
			Vector2(LOOKS.LIP_CREST, bed if flat else bed + LOOKS.LIP_HEIGHT),
			Vector2(LOOKS.LIP_WIDTH, bed),
			Vector2(inner, bed),
		]
		for step in steps:
			var at := _at(loop[i] + ways[i] * step.x, step.y)
			ribbon.add(at, Vector2(along, 1.0 - step.x / half))
		if k < count:
			inside.append(foot)
	for k in count:
		if open[k] == 1:
			continue
		for j in 3:
			var a := first + k * 4 + j
			ribbon.quad(a, a + 1, a + 5, a + 4)
	return inside


## The way into the road at each point of `loop`, long enough that moving a point by it times a
## depth keeps both its edges that depth away. Beside an edge on a cut (no curb there) a point
## moves along that edge, and a point between two such edges stays.
static func inward(loop: PackedVector2Array, open: PackedByteArray) -> PackedVector2Array:
	var result := PackedVector2Array()
	var count := loop.size()
	for i in count:
		var before := (loop[i] - loop[(i + count - 1) % count]).normalized()
		var after := (loop[(i + 1) % count] - loop[i]).normalized()
		var normal_before := Vector2(-before.y, before.x)
		var normal_after := Vector2(-after.y, after.x)
		var open_before := open[(i + count - 1) % count] == 1
		var open_after := open[i] == 1
		var way := Vector2.ZERO
		if open_before and not open_after:
			way = -before / maxf(0.5, (-before).dot(normal_after))
		elif open_after and not open_before:
			way = after / maxf(0.5, after.dot(normal_before))
		elif not open_before:
			way = (normal_before + normal_after) / maxf(0.5, 1.0 + normal_before.dot(normal_after))
		result.append(way)
	return result


## For each edge of `loop` (from its point to the next), 1 where it runs along a cut's edge.
static func open_edges(loop: PackedVector2Array, cuts: Array[Rect2]) -> PackedByteArray:
	var open := PackedByteArray()
	for i in loop.size():
		var middle := (loop[i] + loop[(i + 1) % loop.size()]) / 2.0
		var on := 0
		for cut in cuts:
			if cut.grow(ON_EDGE).has_point(middle) and not cut.grow(-ON_EDGE).has_point(middle):
				on = 1
		open.append(on)
	return open


## The region inside `loops` as polygons without holes: it is sliced through each hole's middle.
static func pieces(loops: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var outers: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	var slices: Array[float] = [-1e4, 1e4]
	for loop in loops:
		if RoadUnion._area(loop) > 0.0:
			outers.append(loop)
			continue
		holes.append(loop)
		var low := INF
		var high := -INF
		for point in loop:
			low = minf(low, point.x)
			high = maxf(high, point.x)
		slices.append((low + high) / 2.0)
	slices.sort()
	var parts: Array[PackedVector2Array] = []
	for outer in outers:
		for k in slices.size() - 1:
			var slab := RoadUnion._corners(Rect2(slices[k], -1e4, slices[k + 1] - slices[k], 2e4))
			var cut: Array[PackedVector2Array] = []
			cut.append_array(Geometry2D.intersect_polygons(outer, slab))
			for hole in holes:
				RoadUnion._subtract(cut, hole)
			parts.append_array(cut)
	return parts


static func _ground(at: Vector2, height_fn: Callable) -> float:
	return float(height_fn.call(Vector2i(floori(at.x), floori(at.y))))


static func _at(at: Vector2, height: float) -> Vector3:
	var world := BoardSpace.point_to_world(at.x, at.y)
	return Vector3(world.x, height, world.z)
