## Walking over open ground in any direction: straight at a point, sliding along what blocks it.
class_name FreeWalk
extends RefCounted

const CELL_MIDDLE := Vector2(0.5, 0.5)
## This near a point counts as there, and how finely a straight line is checked, in cells.
const ARRIVED := 0.05
const LOOK_STEP := 0.2


## Moves `walker` (anything with `x` and `y`, in cells) at most `reach` cells towards `goal` and
## returns how far it went. Cliffs, water and `solid` cells stop it; it slides along them. Inside
## a solid cell (something went up round it) only the ground counts, so that it can get out.
static func toward(
	map: StrongholdMap,
	walker: RefCounted,
	goal: Vector2,
	reach: float,
	solid: Dictionary[int, int] = {}
) -> float:
	var from := Vector2(walker.x, walker.y)
	var inside := solid.has(map.index(cell_of(from)))
	var step := (goal - from).limit_length(reach)
	for tried: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var to := from + tried
		if map.is_open(cell_of(to)) and (inside or not solid.has(map.index(cell_of(to)))):
			walker.x = to.x
			walker.y = to.y
			return tried.length()
	return 0.0


## The points to walk through from one point to another, as few and as straight as the ground
## allows; empty when there is no way. It goes round `solid` cells (each with a high price). Own
## walls have gates, so they are not in the way.
static func path(
	map: StrongholdMap, from: Vector2, to: Vector2, solid: Dictionary[int, int] = {}
) -> Array[Vector2]:
	var points: Array[Vector2] = []
	var goal := cell_of(to)
	if not map.is_open(goal) or solid.has(map.index(goal)):
		return points
	var way := FlowField.toward(map, PackedInt32Array([map.index(goal)]), solid)
	var cell := cell_of(from)
	if not way.is_reached(cell):
		return points
	var here := from
	var last := from
	while cell != goal:
		cell = way.next_cell(cell)
		var next := to if cell == goal else Vector2(cell) + CELL_MIDDLE
		if not sees(map, here, next, solid):
			points.append(last)
			here = last
		last = next
	points.append(to)
	return points


## Whether the straight line between two points stays on open ground, off `solid` cells.
static func sees(
	map: StrongholdMap, from: Vector2, to: Vector2, solid: Dictionary[int, int] = {}
) -> bool:
	var steps := int(ceil(from.distance_to(to) / LOOK_STEP))
	for i in range(1, steps + 1):
		var cell := cell_of(from.lerp(to, float(i) / float(steps)))
		if not map.is_open(cell) or solid.has(map.index(cell)):
			return false
	return true


static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i(int(floor(point.x)), int(floor(point.y)))
