## The ink that seeps out of a portal onto its road (#621): a flat ribbon that follows the drawn
## road, so a road that turns right after its gate does not leave the ink on the grass.
class_name InkSpill
extends RefCounted

## How far down the road the ink reaches (cells), how far it lies off the bed, and in how many
## pieces the ribbon is cut.
const LENGTH := 4.6
const LIFT := 0.02
const STEPS := 16


## The ribbon's two edges in sim cells, `half` either side of `line` (a road's drawn middle), from
## the point of it nearest `door` on: left and right in turn, `STEPS + 1` pairs.
static func edges(line: PackedVector2Array, door: Vector2, half: float) -> PackedVector2Array:
	var from := _nearest(line, door)
	var middles := PackedVector2Array()
	for step in STEPS + 1:
		middles.append(_along(line, from + LENGTH * step / STEPS))
	var out := PackedVector2Array()
	for step in STEPS + 1:
		var ahead := middles[mini(step + 1, STEPS)] - middles[maxi(step - 1, 0)]
		var side := ahead.normalized().orthogonal() * half
		# in this order the strip faces up
		out.append(middles[step] - side)
		out.append(middles[step] + side)
	return out


## The ribbon along `edges` as a mesh around `origin` (world), UV x down the road and y across.
static func mesh(edges_in_cells: PackedVector2Array, origin: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in edges_in_cells.size():
		var at := BoardSpace.point_to_world(edges_in_cells[k].x, edges_in_cells[k].y)
		tool.set_normal(Vector3.UP)
		tool.set_uv(Vector2(floorf(k / 2.0) / STEPS, float(k % 2)))
		tool.add_vertex(Vector3(at.x - origin.x, LIFT, at.z - origin.z))
	return tool.commit()


## How far along `line` its point nearest `at` lies.
static func _nearest(line: PackedVector2Array, at: Vector2) -> float:
	var walked := 0.0
	var best := 0.0
	var gap := INF
	for k in line.size() - 1:
		var on := Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])
		if at.distance_to(on) < gap:
			gap = at.distance_to(on)
			best = walked + line[k].distance_to(on)
		walked += line[k].distance_to(line[k + 1])
	return best


## The point `far` along `line` (its last point past its end).
static func _along(line: PackedVector2Array, far: float) -> Vector2:
	var left := far
	for k in line.size() - 1:
		var length := line[k].distance_to(line[k + 1])
		if left <= length and length > 0.0:
			return line[k].lerp(line[k + 1], left / length)
		left -= length
	return line[line.size() - 1]
