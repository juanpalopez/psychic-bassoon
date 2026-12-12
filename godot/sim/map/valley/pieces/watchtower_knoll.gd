## The watchtower knoll (#574): one high socket (a 2x2 block on the top terrace) on a small hill,
## its ring of ground a terrace lower, beside a long stretch of road. At most one per map.
class_name WatchtowerKnoll
extends MapPiece

const KNOLL := preload("res://content/valley/watchtower_knoll_rules.gd")
const RULES := preload("res://content/map_rules.gd")


func id() -> StringName:
	return KNOLL.ID


func refused_kits() -> Array[int]:
	return KNOLL.REFUSED_KITS


func tries() -> int:
	return KNOLL.TRIES


## The hill: the socket's block and the ring around it.
func footprint(anchor: Vector2i) -> Rect2i:
	return _block(anchor).grow(KNOLL.RING)


func anchors(
	slot: ValleyPlan.Slot, result: SectionResult, blocked: Array[Rect2i], sockets: int
) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	if sockets >= KNOLL.SOCKET_TOTAL_MAX:
		return found
	var size: int = RULES.GAME_SOCKET_FOOTPRINT
	for y in range(slot.rect.position.y, slot.rect.end.y - size - slot.margin.y + 1):
		for x in range(slot.rect.position.x, slot.rect.end.x - size - slot.margin.x + 1):
			if _fits(slot, result, blocked, Vector2i(x, y)):
				found.append(Vector2i(x, y))
	return found


## The block goes up to the top terrace and every ring cell that is plain open ground up to the
## foot; a ring cell on the road band, the road or another socket stays as it is, so the hill
## never covers the road.
func write(result: SectionResult, anchor: Vector2i) -> void:
	var block := _block(anchor)
	var hill := footprint(anchor)
	for y in range(hill.position.y, hill.end.y):
		for x in range(hill.position.x, hill.end.x):
			var cell := Vector2i(x, y)
			if block.has_point(cell):
				result.set_height(cell, KNOLL.SOCKET_LEVEL)
				result.set_walkable(cell, false)
			elif _open(result, cell):
				result.set_height(cell, KNOLL.RING_LEVEL)
	result.add_socket(anchor, KNOLL.SOCKET_LEVEL, SectionResult.Tag.HIGH)
	result.piece_sockets += 1


## Plain ground the hill may rise on: flat, walkable, off every road and off the sockets' blocks.
func _open(result: SectionResult, cell: Vector2i) -> bool:
	if not result.has_cell(cell) or result.height_at(cell) != 0 or not result.is_walkable(cell):
		return false
	if result.road.has(cell) or result.branch.has(cell) or result.feeder.has(cell):
		return false
	for other in result.sockets:
		if _block(other).has_point(cell):
			return false
	return SectionSockets.square_off_band(result, Rect2i(cell, Vector2i.ONE))


func _fits(
	slot: ValleyPlan.Slot, result: SectionResult, blocked: Array[Rect2i], anchor: Vector2i
) -> bool:
	var hill := footprint(anchor)
	var block := _block(anchor)
	if not slot.rect.encloses(hill) or not SectionSockets.off_band(result, block):
		return false
	for rect in blocked:
		if hill.intersects(rect):
			return false
	for other in result.sockets:
		if not SectionSockets.blocks_apart(anchor, other) or hill.intersects(_block(other)):
			return false
	for cell in slot.river:
		if hill.grow(1).has_point(cell):
			return false
	for y in range(block.position.y, block.end.y):
		for x in range(block.position.x, block.end.x):
			if not _open(result, Vector2i(x, y)):
				return false
	return SectionSockets.reaches(result, block) and _long_road(result, anchor)


## At least `ROAD_CELLS` cells of the main road within `ROAD_REACH` of the socket's centre.
func _long_road(result: SectionResult, anchor: Vector2i) -> bool:
	var near := 0
	for cell in result.road:
		near += 1 if SectionSockets.centre_gap(anchor, cell) <= KNOLL.ROAD_REACH else 0
	return near >= KNOLL.ROAD_CELLS


func _block(anchor: Vector2i) -> Rect2i:
	return Rect2i(anchor, Vector2i.ONE * RULES.GAME_SOCKET_FOOTPRINT)
