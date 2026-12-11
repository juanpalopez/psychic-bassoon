## Turns a layout's cut tree into the zones' rectangles (#569). The cuts' jitters are drawn from
## the stream in the order the layout's `draw` list names, then the tree is split from the whole
## board down, so the zones always tile it: no overlap and no hole.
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
## (one `next_int` each, in the layout's `draw` order; the other names in it, the gates for
## one, are drawn by the caller).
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
	var board: Vector2i = layout["board"]
	var found := {}
	_split(layout["cuts"], Rect2i(0, 0, board.x, board.y), places(layout, rng), found)
	return found


static func _collect(side: Variant, into: Dictionary) -> void:
	if side is Dictionary:
		into[side["id"]] = side
		_collect(side["low"], into)
		_collect(side["high"], into)


static func _split(side: Variant, rect: Rect2i, drawn: Dictionary, found: Dictionary) -> void:
	if side is String:
		found[side] = rect
		return
	var place: int = drawn[side["id"]]
	var low := rect
	var high := rect
	if side["axis"] == "x":
		low.size.x = place - rect.position.x
		high.position.x = place
		high.size.x = rect.end.x - place
	else:
		low.size.y = place - rect.position.y
		high.position.y = place
		high.size.y = rect.end.y - place
	_split(side["low"], low, drawn, found)
	_split(side["high"], high, drawn, found)
