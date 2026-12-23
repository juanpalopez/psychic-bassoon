## A layout's data turned over before any draw (#572, `docs/rfcs/2026-12-10-layout-library.md`,
## section 3, `mirror`): `x` swaps left and right, `y` top and bottom, `xy` both. The cuts, the
## gate ranges, the spawn, the Heartstone and the rivers are rewritten and the draw list, road
## and zones stay, so the generator draws a flipped layout as a layout of its own: the map is
## generated, never a finished map turned over. A flip is allowed by a layout only when it passes
## the gates (its `mirror` list); the debug flag may ask for any.
class_name LayoutFlip
extends RefCounted

const NONE := &""
## Asked for, not applied: no flip, whatever the seed would pick (an empty ask is the seed's pick).
## A recording of an unflipped board says this, so it stays unflipped once a layout allows flips.
const OFF := &"none"
const X := &"x"
const Y := &"y"
const XY := &"xy"
const ALL: Array[StringName] = [X, Y, XY]


## The layout with the flip applied (a copy); `data` itself when `flip` is NONE or unknown.
static func apply(data: Dictionary, flip: StringName) -> Dictionary:
	if not ALL.has(flip):
		return data
	var across := flip == X or flip == XY
	var down := flip == Y or flip == XY
	var board: Vector2i = data["board"]
	var base := {}
	_bases(data["cuts"], base)
	var rects := LayoutCuts.zones_at(data, base)
	var out := data.duplicate(true)
	out["cuts"] = _cuts(data["cuts"], across, down, board)
	for gate in out["gates"]:
		if gate.has("range"):
			_flip_gate(gate, rects, across, down)
	for key in ["spawn", "heartstone"]:
		_flip_edge(out[key], across, down, board)
	for river in out["rivers"]:
		if across:
			_flip_edge(river["source"], true, false, board)
			_flip_edge(river["mouth"], true, false, board)
		if down:
			var source: Dictionary = river["source"]
			river["source"] = river["mouth"]
			river["mouth"] = source
			river["source"]["edge"] = "north"
			river["mouth"]["edge"] = "south"
	return out


static func _bases(side: Variant, into: Dictionary) -> void:
	if side is Dictionary:
		into[side["id"]] = side["at"]
		_bases(side["low"], into)
		_bases(side["high"], into)


static func _cuts(side: Variant, across: bool, down: bool, board: Vector2i) -> Variant:
	if side is String:
		return side
	var cut: Dictionary = side.duplicate()
	var low: Variant = _cuts(side["low"], across, down, board)
	var high: Variant = _cuts(side["high"], across, down, board)
	var turned: bool = across if side["axis"] == "x" else down
	cut["low"] = high if turned else low
	cut["high"] = low if turned else high
	if turned:
		cut["at"] = (board.x if side["axis"] == "x" else board.y) - int(side["at"])
	return cut


## A range counted from a border's start (0 is its first cell) becomes one counted from its end
## (1 is its last cell) and the other way round, when the border's own axis is turned over.
static func _flip_gate(gate: Dictionary, rects: Dictionary, across: bool, down: bool) -> void:
	var border := LayoutPlaces.border(rects[gate["from"]], rects[gate["to"]])
	var turned: bool = across if border["across"] == "x" else down
	if not turned:
		return
	var step := 1 if gate.get("anchor", "start") == "start" else -1
	var low: Vector2i = gate["range"]
	gate["range"] = low + Vector2i(step, step)
	if step == 1:
		gate["anchor"] = "end"
	else:
		gate.erase("anchor")


## An edge and the range of cells along it, turned over.
static func _flip_edge(spec: Dictionary, across: bool, down: bool, board: Vector2i) -> void:
	var cells: Vector2i = spec["range"]
	var edge: String = spec["edge"]
	var along := board.x if edge in ["north", "south"] else board.y
	var turned_along: bool = across if edge in ["north", "south"] else down
	if turned_along:
		spec["range"] = Vector2i(along - 1 - cells.y, along - 1 - cells.x)
	if across and edge in ["west", "east"]:
		spec["edge"] = "east" if edge == "west" else "west"
	if down and edge in ["north", "south"]:
		spec["edge"] = "south" if edge == "north" else "north"
