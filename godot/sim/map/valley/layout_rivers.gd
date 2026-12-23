## The geometry of a layout's river (#588): where it meets the board's edges, the waypoints it is
## drawn through and the draws that wobble them. `ValleyLayout` draws with it and `LayoutCheck`
## judges, before any draw, whether a river the file describes can be drawn at all.
class_name LayoutRivers
extends RefCounted

const HALF := 0.5


## The waypoints of a river, drawing from `rng` in the order the layout file fixes: the source's
## place, the mouth's place, then each leg's wobbled points in turn. The legs run from the source
## through the fixed `through` cells to the mouth.
static func draw(board: Vector2i, spec: Dictionary, rng: Rng) -> Array[Vector2]:
	var source_place := LayoutPlaces.between(rng, spec["source"]["range"])
	var mouth_place := LayoutPlaces.between(rng, spec["mouth"]["range"])
	var anchors := anchors_for(board, spec, source_place, mouth_place)
	var wobble: int = spec["wobble"]
	var mids: int = spec["mids"]
	var points: Array[Vector2] = [drawn(board, spec["source"]["edge"], source_place)]
	for leg in anchors.size() - 1:
		for step in range(1, mids + 1):
			var t := float(step) / float(mids + 1)
			var jitter := float(rng.next_int(2 * wobble + 1) - wobble)
			points.append(mid(anchors[leg], anchors[leg + 1], t, jitter))
		if leg + 2 < anchors.size():
			points.append(anchors[leg + 1])
	points.append(drawn(board, spec["mouth"]["edge"], mouth_place))
	return points


## The points the legs are measured between: the source and the mouth on the board line, and
## the middle of each `through` cell.
static func anchors_for(
	board: Vector2i, spec: Dictionary, source_place: int, mouth_place: int
) -> Array[Vector2]:
	var anchors: Array[Vector2] = [anchor(board, spec["source"]["edge"], source_place)]
	for cell: Vector2i in spec.get("through", []):
		anchors.append(Vector2(float(cell.x) + HALF, float(cell.y) + HALF))
	anchors.append(anchor(board, spec["mouth"]["edge"], mouth_place))
	return anchors


## A point `t` of the way from `a` to `b`, moved `jitter` across the leg: along x when the leg
## runs more down than across, else along y. The sum keeps its association, `(a + (b - a) * t) +
## jitter`, which is what the first river's draws were.
static func mid(a: Vector2, b: Vector2, t: float, jitter: float) -> Vector2:
	var x := a.x + (b.x - a.x) * t
	var y := a.y + (b.y - a.y) * t
	if absf(b.y - a.y) >= absf(b.x - a.x):
		x += jitter
	else:
		y += jitter
	return Vector2(x, y)


## Where the river is drawn on an edge: the middle of the edge cell at `place`.
static func drawn(board: Vector2i, edge: String, place: int) -> Vector2:
	match edge:
		"north":
			return Vector2(float(place) + HALF, HALF)
		"south":
			return Vector2(float(place) + HALF, float(board.y) - HALF)
		"west":
			return Vector2(HALF, float(place) + HALF)
	return Vector2(float(board.x) - HALF, float(place) + HALF)


## Where the legs start from on an edge: the same place on the board line itself.
static func anchor(board: Vector2i, edge: String, place: int) -> Vector2:
	match edge:
		"north":
			return Vector2(float(place) + HALF, 0.0)
		"south":
			return Vector2(float(place) + HALF, float(board.y))
		"west":
			return Vector2(0.0, float(place) + HALF)
	return Vector2(float(board.x), float(place) + HALF)


## The unit step off the board from an edge.
static func out(edge: String) -> Vector2i:
	match edge:
		"north":
			return Vector2i.UP
		"south":
			return Vector2i.DOWN
		"west":
			return Vector2i.LEFT
	return Vector2i.RIGHT


## The end of a river at `point` (a drawn edge point) on `edge`.
static func end_at(point: Vector2, edge: String) -> GameMap.RiverEnd:
	var end := GameMap.RiverEnd.new()
	end.cell = Vector2i(int(floor(point.x)), int(floor(point.y)))
	end.out = out(edge)
	return end
