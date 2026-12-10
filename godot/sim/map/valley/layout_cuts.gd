## Turns a layout's cut tree into the zones' rectangles (#569). The cuts' jitters are drawn from
## the stream in the order the layout's `draw` list names them, then the tree is split from the
## whole board down, so the zones always tile it: no overlap and no hole.
class_name LayoutCuts
extends RefCounted


## The rectangles of the layout's zones in the order of its `zones` list.
static func rects(layout: Dictionary, rng: Rng) -> Array[Rect2i]:
	var by_name := zones(layout, rng)
	var found: Array[Rect2i] = []
	for zone in layout["zones"]:
		found.append(by_name[zone["name"]])
	return found


## The places the cuts land on this draw, by cut id: the base place moved by up to its jitter
## (one `next_int` each, in the layout's `draw` order; the draw names that are not cuts, such as
## the gates, are drawn by the caller). A cut with jitter 0 still draws once, on purpose: the
## draw count is part of the layout, so changing a jitter to 0 never shifts a later draw.
static func places(layout: Dictionary, rng: Rng) -> Dictionary:
	var cuts := {}
	_collect(layout["cuts"], cuts)
	var drawn := {}
	for id in layout["draw"]:
		if cuts.has(id):
			var cut: Dictionary = cuts[id]
			var jitter: int = cut["jitter"]
			drawn[id] = cut["at"] + rng.next_int(2 * jitter + 1) - jitter
	assert(drawn.size() == cuts.size(), "the draw order names every cut once")
	return drawn


## The rectangle of each zone, by zone name.
static func zones(layout: Dictionary, rng: Rng) -> Dictionary:
	return zones_at(layout, places(layout, rng))


## The rectangle of each zone with the cuts at the given places (by cut id).
static func zones_at(layout: Dictionary, drawn: Dictionary) -> Dictionary:
	var board: Vector2i = layout["board"]
	var found := {}
	_split(layout["cuts"], Rect2i(0, 0, board.x, board.y), drawn, found)
	return found


## The two halves of a rectangle cut at `place`: the low side, then the high side.
static func split(cut: Dictionary, rect: Rect2i, place: int) -> Array[Rect2i]:
	var low := rect
	var high := rect
	if cut["axis"] == "x":
		low.size.x = place - rect.position.x
		high.position.x = place
		high.size.x = rect.end.x - place
	else:
		low.size.y = place - rect.position.y
		high.position.y = place
		high.size.y = rect.end.y - place
	return [low, high]


static func _collect(side: Variant, into: Dictionary) -> void:
	if side is Dictionary:
		into[side["id"]] = side
		_collect(side["low"], into)
		_collect(side["high"], into)


static func _split(side: Variant, rect: Rect2i, drawn: Dictionary, found: Dictionary) -> void:
	if side is String:
		found[side] = rect
		return
	var halves := split(side, rect, drawn[side["id"]])
	_split(side["low"], halves[0], drawn, found)
	_split(side["high"], halves[1], drawn, found)
