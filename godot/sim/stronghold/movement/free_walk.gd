## Walking over open ground in any direction: straight at a point, sliding along what blocks it.
class_name FreeWalk
extends RefCounted

const CELL_MIDDLE := Vector2(0.5, 0.5)


## Moves `walker` (anything with `x` and `y`, in cells) at most `reach` cells towards `goal` and
## returns how far it went. Cliffs and water stop it; it slides along them.
static func toward(map: StrongholdMap, walker: RefCounted, goal: Vector2, reach: float) -> float:
	var from := Vector2(walker.x, walker.y)
	var step := (goal - from).limit_length(reach)
	for tried: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var to := from + tried
		if map.is_open(cell_of(to)):
			walker.x = to.x
			walker.y = to.y
			return tried.length()
	return 0.0


static func cell_of(point: Vector2) -> Vector2i:
	return Vector2i(int(floor(point.x)), int(floor(point.y)))
