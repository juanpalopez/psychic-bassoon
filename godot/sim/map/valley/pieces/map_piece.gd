## A small authored feature a layout may place (#574, `docs/rfcs/2026-12-10-layout-library.md`,
## section 5): it lists the anchors where it fits a zone's result and writes its layers there
## (heights, walkable ground and sockets). `MapPieces` rolls and picks; a piece never draws.
class_name MapPiece
extends RefCounted


## The key a layout lists the piece under.
func id() -> StringName:
	return &""


## The kinds of zone (`ValleyPlan.Id`) whose kit refuses this piece: a layout may not list them.
func refused_kits() -> Array[int]:
	return []


## How many anchors `MapPieces` tries, in a shuffled order, before the map goes without the piece.
func tries() -> int:
	return 1


## Every anchor where the piece fits the result of the zone in `slot`, in reading order. `blocked`
## is what the zone's kit keeps free; `sockets` is how many socket blocks the whole map holds.
func anchors(
	_slot: ValleyPlan.Slot, _result: SectionResult, _blocked: Array[Rect2i], _sockets: int
) -> Array[Vector2i]:
	return []


## Writes the piece at an anchor `anchors` listed.
func write(_result: SectionResult, _anchor: Vector2i) -> void:
	pass
