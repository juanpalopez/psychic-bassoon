class_name RiverLead
extends RefCounted

## Where the river goes past the map (#584): which way it leaves by an edge cell, and the cells
## it carries on through to the far edge of the terrain field, meandering. Plain functions of
## cells, so a river leaving by any of the four edges is tested without building a field.


## The way out of the map from an edge cell (`Vector2i.UP`, `DOWN`, `LEFT` or `RIGHT`), zero
## when the cell is not on an edge. At a corner the top or bottom edge wins, as it did when the
## river only ran down the board.
static func exit_direction(cell: Vector2i, cols: int, rows: int) -> Vector2i:
	if cell.y == 0:
		return Vector2i.UP
	if cell.y == rows - 1:
		return Vector2i.DOWN
	if cell.x == 0:
		return Vector2i.LEFT
	if cell.x == cols - 1:
		return Vector2i.RIGHT
	return Vector2i.ZERO


## How far a cell is past the map along `out` (negative inside it).
static func away(cell: Vector2i, out: Vector2i, cols: int, rows: int) -> int:
	if out.x != 0:
		return maxi(-cell.x, cell.x - (cols - 1))
	return maxi(-cell.y, cell.y - (rows - 1))


## The across direction of a lead running along `out`, as a unit step.
static func across(out: Vector2i) -> Vector2i:
	return Vector2i(absi(out.y), absi(out.x))


## The river's cells from `from` (an edge cell) out to the field's edge, a cell a step along
## `out`, stepping aside now and then. `origin` and `size` are the field's (map coordinates and
## cells); a step aside never reaches within three cells of its sides.
static func lead(
	from: Vector2i,
	out: Vector2i,
	steps: int,
	seed: int,
	salt: int,
	origin: Vector2i,
	size: Vector2i
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	var side := across(out)
	var at := from
	for step in steps:
		at += out
		cells.append(at)
		var pick := CellHash.of(at.x, at.y, seed, salt)
		if step > 2 and pick < 0.3:
			var next := at + side * (-1 if pick < 0.15 else 1)
			var low := origin.x if side.x != 0 else origin.y
			var span := size.x if side.x != 0 else size.y
			var coord := next.x if side.x != 0 else next.y
			if coord > low + 2 and coord < low + span - 3:
				at = next
				cells.append(at)
	return cells
