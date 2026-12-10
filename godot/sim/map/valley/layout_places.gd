## Where a layout file puts its gates, spawn and Heartstone (#570): whole cells, in a range along
## a border or an edge, each drawn with one `next_int` of the range's width, so a layout's list
## of draws (its `draw`) fixes every later draw of the stream.
class_name LayoutPlaces
extends RefCounted


## A whole number from the range's low to its high, both included (one draw).
static func between(rng: Rng, cells_range: Vector2i) -> int:
	return cells_range.x + rng.next_int(cells_range.y - cells_range.x + 1)


## The cell on the board's `edge` ("north", "south", "west" or "east") at a drawn place of the
## spec's `range` along it.
static func edge_cell(board: Vector2i, spec: Dictionary, rng: Rng) -> Vector2i:
	return cell_on(board, spec["edge"], between(rng, spec["range"]))


## The cell on the board's `edge` at `along` (a column on the north and south edges, a row on the
## others).
static func cell_on(board: Vector2i, edge: String, along: int) -> Vector2i:
	match edge:
		"north":
			return Vector2i(along, 0)
		"south":
			return Vector2i(along, board.y - 1)
		"west":
			return Vector2i(0, along)
	return Vector2i(board.x - 1, along)


## The shared border of two zones, or an empty dictionary when they do not touch: `across` is
## the axis the border runs along ("x" for a horizontal border), `first` and `last` its cells
## along it (`last` excluded), and `leave` and `enter` the fixed coordinate of the cell the road
## leaves `a` from and enters `b` on.
static func border(a: Rect2i, b: Rect2i) -> Dictionary:
	var xs := Vector2i(maxi(a.position.x, b.position.x), mini(a.end.x, b.end.x))
	var ys := Vector2i(maxi(a.position.y, b.position.y), mini(a.end.y, b.end.y))
	if xs.x < xs.y and a.end.y == b.position.y:
		return {
			"across": "x", "first": xs.x, "last": xs.y, "leave": a.end.y - 1, "enter": b.position.y
		}
	if xs.x < xs.y and b.end.y == a.position.y:
		return {
			"across": "x", "first": xs.x, "last": xs.y, "leave": a.position.y, "enter": b.end.y - 1
		}
	if ys.x < ys.y and a.end.x == b.position.x:
		return {
			"across": "y", "first": ys.x, "last": ys.y, "leave": a.end.x - 1, "enter": b.position.x
		}
	if ys.x < ys.y and b.end.x == a.position.x:
		return {
			"across": "y", "first": ys.x, "last": ys.y, "leave": a.position.x, "enter": b.end.x - 1
		}
	return {}


## The cells the road leaves `a` from and enters `b` on, at a drawn place in the gate's range
## (counted from the border's start, or back from its end with `"anchor": "end"`); empty when
## the zones share no border.
static func gate(spec: Dictionary, a: Rect2i, b: Rect2i, rng: Rng) -> Array[Vector2i]:
	var shared := border(a, b)
	var cells: Array[Vector2i] = []
	if shared.is_empty():
		return cells
	var cells_range: Vector2i = spec["range"]
	var width := cells_range.y - cells_range.x + 1
	var first: int = shared["first"] + cells_range.x
	if spec.get("anchor", "start") == "end":
		first = shared["last"] - cells_range.y
	var place := first + rng.next_int(width)
	if shared["across"] == "x":
		cells.append(Vector2i(place, shared["leave"]))
		cells.append(Vector2i(place, shared["enter"]))
	else:
		cells.append(Vector2i(shared["leave"], place))
		cells.append(Vector2i(shared["enter"], place))
	return cells
