## Sockets of the layout valley's regions, spread to cover the road (#661): the candidate sites
## of `SectionSockets`, but each block is the one that puts the most road cells with none in reach
## under a tower, not the next of a shuffle. Its main road sites do not go first, so a block that
## reaches only the fork's lower lane competes equally with one on the main road. The shuffle
## still breaks ties, so it draws from the section's stream exactly what `SectionSockets.place`
## draws.
class_name SectionSpread
extends RefCounted

const RULES := preload("res://content/map_rules.gd")
const LAYOUT := preload("res://content/valley/layout_rules.gd")


## Fills the result's sockets up to `blocks.x` to `blocks.y`: one over `first` when given, one for
## each bend no block covers yet, then the fork's lower lane and its bridges, then the rest where
## the road is barest.
static func place(
	result: SectionResult,
	blocks: Vector2i,
	rng: Rng,
	blocked: Array[Rect2i],
	first: Array[Vector2i] = []
) -> void:
	var sites := SectionSockets.candidates(result, blocked)
	SectionSockets.draw_order(sites, rng)
	var target: int = blocks.x + rng.next_int(blocks.y - blocks.x + 1)
	var road := road_cells(result)
	var reach := SectionSockets.coverage_reach(result.road_width)
	if not first.is_empty():
		var site := best_site(result, _reaching(result, sites, first), first, reach)
		if site != GameMap.NO_SOCKET:
			result.add_socket(site, 0, SectionResult.Tag.LOW)
	for bend in SectionSockets.bends(result.road, result.bend_run):
		_cover_bend(result, sites, bend, road, reach)
	for bend in SectionSockets.bends(result.branch, result.bend_run):
		_cover_bend(result, sites, bend, road, reach)
	if not result.branch.is_empty():
		_reach_lanes(result, sites, road, reach)
	while result.sockets.size() < target:
		var site := best_site(result, sites, road, reach)
		if site == GameMap.NO_SOCKET:
			return
		result.add_socket(site, 0, SectionResult.Tag.LOW)


## Every road cell of the region once: the road, the fork's lane and the feeder.
static func road_cells(result: SectionResult) -> Array[Vector2i]:
	var seen := {}
	var cells: Array[Vector2i] = []
	for list: Array[Vector2i] in [result.road, result.branch, result.feeder]:
		for cell in list:
			if not seen.has(cell):
				seen[cell] = true
				cells.append(cell)
	return cells


## Of the `sites` that keep their gap to the result's blocks, the first with the most cells of
## `road` in reach that no block has yet; then the most in reach at all. `NO_SOCKET` when none
## keeps its gap.
static func best_site(
	result: SectionResult, sites: Array[Vector2i], road: Array[Vector2i], reach: float
) -> Vector2i:
	var bare: Array[Vector2i] = []
	for cell in road:
		if not _any_reaches(result.sockets, cell, reach):
			bare.append(cell)
	var best := GameMap.NO_SOCKET
	var best_new := -1
	var best_all := -1
	for site in sites:
		if not SectionSockets.keeps_distance(site, result.sockets):
			continue
		var new := _count(site, bare, reach)
		if new < best_new:
			continue
		var all := _count(site, road, reach)
		if new > best_new or all > best_all:
			best = site
			best_new = new
			best_all = all
	return best


## The sites with one of the `cells` in coverage reach, in the same order.
static func _reaching(
	result: SectionResult, sites: Array[Vector2i], cells: Array[Vector2i]
) -> Array[Vector2i]:
	var near: Array[Vector2i] = []
	for site in sites:
		if SectionSockets.reaches_cells(result, cells, [site] as Array[Vector2i]):
			near.append(site)
	return near


static func _count(site: Vector2i, cells: Array[Vector2i], reach: float) -> int:
	var count := 0
	for cell in cells:
		if SectionSockets.centre_gap(site, cell) <= reach:
			count += 1
	return count


static func _any_reaches(anchors: Array[Vector2i], cell: Vector2i, reach: float) -> bool:
	for anchor in anchors:
		if SectionSockets.centre_gap(anchor, cell) <= reach:
			return true
	return false


static func _cover_bend(
	result: SectionResult,
	sites: Array[Vector2i],
	bend: Vector2i,
	road: Array[Vector2i],
	reach: float
) -> void:
	var cover := SectionSockets.bend_reach(result)
	if _any_reaches(result.sockets, bend, cover):
		return
	var near: Array[Vector2i] = []
	for site in sites:
		if SectionSockets.centre_gap(site, bend) <= cover:
			near.append(site)
	var site := best_site(result, near, road, reach)
	if site != GameMap.NO_SOCKET:
		result.add_socket(site, 0, SectionResult.Tag.BEND)


## `BRANCH_MIN_BLOCKS` blocks that reach the lower lane's own stretch, then one in reach of each
## lane's bridge (#516).
static func _reach_lanes(
	result: SectionResult, sites: Array[Vector2i], road: Array[Vector2i], reach: float
) -> void:
	var own := SectionSockets.own_branch(result)
	var on_lane: Array[Vector2i] = []
	for site in sites:
		var block := Rect2i(site, Vector2i.ONE * RULES.GAME_SOCKET_FOOTPRINT)
		if SectionSockets.covers(block, own, 0.0, reach):
			on_lane.append(site)
	while SectionSockets.blocks_reaching(result, own) < LAYOUT.BRANCH_MIN_BLOCKS:
		var site := best_site(result, on_lane, road, reach)
		if site == GameMap.NO_SOCKET:
			break
		result.add_socket(site, 0, SectionResult.Tag.LOW)
	for on_branch in [false, true]:
		var span := SectionSockets.bridge_cells(result, on_branch)
		if span.is_empty() or SectionSockets.reaches_cells(result, span, result.sockets):
			continue
		var site := best_site(result, _reaching(result, sites, span), road, reach)
		if site != GameMap.NO_SOCKET:
			result.add_socket(site, 0, SectionResult.Tag.LOW)
