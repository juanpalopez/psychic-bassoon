## The pieces a layout lists (#574): which exist, and how they are rolled and placed on a map. A
## piece draws only from its own stream (`Streams.VALLEY_PIECES`), after the sections are drawn.
class_name MapPieces
extends RefCounted

const KNOLL := preload("res://content/valley/watchtower_knoll_rules.gd")
const PERCENT := 100


## True when `id` is a piece a layout may list.
static func known(id: String) -> bool:
	return create(StringName(id)) != null


static func create(id: StringName) -> MapPiece:
	return WatchtowerKnoll.new() if id == KNOLL.ID else null


## The results with the layout's pieces written into them: for each piece, in the listed order,
## the stream rolls its chance (always), shuffles the anchors and keeps the first one that leaves
## every check of the valley passing. A piece with no such anchor is left out, never a reason to
## reject the map. Without pieces it returns `results` itself.
static func apply(
	plan: ValleyPlan, sections: Array[ValleySection], results: Array[SectionResult]
) -> Array[SectionResult]:
	if plan.pieces.is_empty():
		return results
	var rng := Rng.derive(plan.seed, Streams.VALLEY_PIECES)
	var current := results
	for spec in plan.pieces:
		if rng.next_int(PERCENT) >= int(spec.get("chance", 0)):
			continue
		var piece := create(StringName(spec.get("piece", "")))
		if piece == null or not spec.get("slots") is Array:
			continue
		var sockets := 0
		for result in current:
			sockets += result.sockets.size()
		var found: Array[Vector2i] = []
		var owners: Array[int] = []
		for id: int in spec["slots"]:
			if id < 0 or id >= plan.slots.size():
				continue
			var slot: ValleyPlan.Slot = plan.slots[id]
			for anchor in piece.anchors(slot, current[id], sections[id].reserved(slot), sockets):
				found.append(anchor)
				owners.append(id)
		var order: Array[int] = []
		for index in found.size():
			order.append(index)
		for index in range(order.size() - 1, 0, -1):
			var other := rng.next_int(index + 1)
			var held := order[index]
			order[index] = order[other]
			order[other] = held
		for pick in mini(order.size(), piece.tries()):
			var id := owners[order[pick]]
			var trial := current.duplicate()
			var changed := current[id].copy()
			piece.write(changed, found[order[pick]])
			trial[id] = changed
			if ValleyChecks.all_problems(plan, sections, trial).is_empty():
				current = trial
				break
	return current
