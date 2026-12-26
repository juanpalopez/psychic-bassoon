## The open valley as the sim reads it: what each cell is, which area it belongs to, and which
## cells a walker can step to from it. Built once from the hand-made rows; it never changes.
class_name StrongholdMap
extends RefCounted

enum Ground { CLIFF, OPEN, RIVER, BRIDGE }

const VALLEY := preload("res://content/stronghold/valley_map.gd")
const NO_AREA := -1
const NO_CELL := -1
## The steps out of a cell: the first four are straight, the last four diagonal.
const STEPS: Array[Vector2i] = [
	Vector2i(1, 0),
	Vector2i(-1, 0),
	Vector2i(0, 1),
	Vector2i(0, -1),
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, 1),
	Vector2i(-1, -1),
]
const STRAIGHT_STEPS := 4

var cols: int = 0
var rows: int = 0
## One `Ground` a cell, row by row.
var ground := PackedByteArray()
## The area each cell is in, or `NO_AREA` (cliffs, the river and its bridges).
var areas := PackedInt32Array()
## Eight entries a cell, in the order of `STEPS`: the index of the cell that step reaches, or
## `NO_CELL`. Kept so that finding the way costs no walking checks.
var links := PackedInt32Array()


## The valley the redesign plays on.
static func valley() -> StrongholdMap:
	return from_rows(VALLEY.ROWS)


## A map from rows of characters (see `content/stronghold/valley_map.gd`); tests make small ones.
static func from_rows(text: Array[String]) -> StrongholdMap:
	var map := StrongholdMap.new()
	map.rows = text.size()
	map.cols = text[0].length()
	for row in text:
		assert(row.length() == map.cols, "every row of the map has the same length")
		for symbol in row:
			map.ground.append(_ground_of(symbol))
			map.areas.append(int(symbol) if symbol.is_valid_int() else NO_AREA)
	map._link_cells()
	return map


func index(cell: Vector2i) -> int:
	return cell.y * cols + cell.x


func cell_at(cell_index: int) -> Vector2i:
	@warning_ignore("integer_division")
	return Vector2i(cell_index % cols, cell_index / cols)


func contains(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.y >= 0 and cell.x < cols and cell.y < rows


## Whether a walker can stand on the cell.
func is_open(cell: Vector2i) -> bool:
	if not contains(cell):
		return false
	var kind := ground[index(cell)]
	return kind == Ground.OPEN or kind == Ground.BRIDGE


func area_of(cell: Vector2i) -> int:
	return areas[index(cell)] if contains(cell) else NO_AREA


static func _ground_of(symbol: String) -> Ground:
	match symbol:
		VALLEY.CLIFF:
			return Ground.CLIFF
		VALLEY.RIVER:
			return Ground.RIVER
		VALLEY.BRIDGE:
			return Ground.BRIDGE
	assert(symbol.is_valid_int(), "unknown map symbol " + symbol)
	return Ground.OPEN


func _link_cells() -> void:
	links.resize(ground.size() * STEPS.size())
	links.fill(NO_CELL)
	for from in ground.size():
		var cell := cell_at(from)
		if not is_open(cell):
			continue
		for i in STEPS.size():
			var step := STEPS[i]
			if not is_open(cell + step):
				continue
			# a diagonal step needs both cells beside it, so nobody cuts through a corner
			if i >= STRAIGHT_STEPS:
				if (
					not is_open(cell + Vector2i(step.x, 0))
					or not is_open(cell + Vector2i(0, step.y))
				):
					continue
			links[from * STEPS.size() + i] = index(cell + step)
