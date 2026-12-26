## The valley laid out as six 2D regions and a winding river (#407, epic #404,
## `docs/lessons/2026-10-21-spline-valley.md`). The regions are rectangles that tile the board:
## the Outer March top left, the Sunken Meadow under it, the Bluewater Crossing in the middle
## under the Broken Ridge, the Ancient Fold top right and the Heartkeep Approach under it. The
## road visits them in that order (their ids), crossing from one to the next at a gate, and a
## river runs from the top edge to the bottom edge; only the Crossing's road may touch it.
## It is a `ValleyPlan`, so the stitcher and the checks take it as they take the strips.
class_name ValleyLayout
extends ValleyPlan

## The regions in road order (the same as the slot ids).
enum Region {
	OUTER_MARCH,
	SUNKEN_MEADOW,
	BLUEWATER_CROSSING,
	BROKEN_RIDGE,
	ANCIENT_FOLD,
	HEARTKEEP_APPROACH,
}

const LAYOUT := preload("res://content/valley/layout_rules.gd")
const SHAPE := preload("res://content/valley/layouts/valley.gd")
const VALLEY := preload("res://content/valley/valley_rules.gd")
const ROAD := preload("res://content/valley/road_rules.gd")
const HALF := 0.5
## The layout's rivers in the order of the file: each one's id, centre line (a spline from its
## source edge to its mouth edge through its waypoints) and cells (the centre line and the cells
## beside it that make it wide).
var river_ids: Array[String] = []
var rivers: Array[RoadCurve] = []
var river_parts: Array[Array] = []
## Every cell of every river, in the order of the file (no cell twice).
var river_cells: Array[Vector2i] = []
## The template ids the road is made of, in road order (`RouteComposer`).
var route_segments: Array[StringName] = []
## The same for the fork's lower lane (#481), over the slots that have one; empty without a fork.
var lane_segments: Array[StringName] = []
## The map `generate` stitched to prove that this layout builds, kept so the caller does not
## stitch the same inputs again.
var stitched: GameMap


## The layout for a seed, or null (with an error) when no draw passes `problems` and stitches with
## the stand-in sections (no error when `quiet`). Each retry draws the next layout from the same
## stream.
static func generate(
	seed: int,
	cols: int,
	rows: int,
	forked: bool = LAYOUT.FORK_LANES,
	quiet: bool = false,
	data: Dictionary = SHAPE.DATA
) -> ValleyLayout:
	assert(
		cols == LAYOUT.COLS and rows == LAYOUT.ROWS,
		"the layout is made for its own size (LAYOUT.COLS by LAYOUT.ROWS)"
	)
	if not LayoutCheck.valid(data):
		return null
	var rng := Rng.derive(seed, Streams.VALLEY_LAYOUT)
	var fork_rng := Rng.derive(seed, Streams.VALLEY_FORK) if forked and data.has("fork") else null
	for attempt in LAYOUT.MAX_ATTEMPTS:
		var layout := _draw(seed, rng, fork_rng, data)
		if layout != null and layout.problems().is_empty() and _stitches(layout, data):
			return layout
	if not quiet:
		push_error("valley layout seed %d: no draw passes its checks" % seed)
	return null


static func _stitches(layout: ValleyLayout, data: Dictionary) -> bool:
	layout.stitched = ValleyStitcher.build(
		layout.seed, layout.cols, layout.rows, sections(data), layout, true
	)
	return layout.stitched != null


## The sections of a layout's zones, in their order: each zone gets the class of its kit.
static func sections(data: Dictionary = SHAPE.DATA) -> Array[ValleySection]:
	var found: Array[ValleySection] = []
	for zone in data["zones"]:
		var section := _kit(zone["role"])
		if section == null:
			push_error("zone %s: %s is not a kit" % [zone["name"], zone["role"]])
			return []
		found.append(section)
	return found


## The region class of a kind of zone (`ValleyPlan.Id`, a zone's role).
static func _kit(role: int) -> ValleySection:
	match role:
		ValleyPlan.Id.OUTER_MARCH:
			return OuterMarchRegion.new()
		ValleyPlan.Id.BROKEN_RIDGE:
			return BrokenRidgeRegion.new()
		ValleyPlan.Id.BLUEWATER_CROSSING:
			return BluewaterCrossingRegion.new()
		ValleyPlan.Id.SUNKEN_MEADOW:
			return SunkenMeadowRegion.new()
		ValleyPlan.Id.ANCIENT_FOLD:
			return AncientFoldRegion.new()
		ValleyPlan.Id.HEARTKEEP_APPROACH:
			return HeartkeepApproachRegion.new()
	return null


## The runs of slots whose roads run end to end across their gates, for the straight-leg rule:
## each stretch of the road between two Bluewater Crossings, which break it.
func straight_groups() -> Array[Array]:
	var groups: Array[Array] = []
	var group: Array[int] = []
	for slot in slots:
		if slot.role == ValleyPlan.Id.BLUEWATER_CROSSING:
			if not group.is_empty():
				groups.append(group)
			group = []
		else:
			group.append(slot.id)
	if not group.is_empty():
		groups.append(group)
	return groups


func rng_for(id: int, attempt: int) -> Rng:
	var stream := Streams.VALLEY_LAYOUT_SECTION + id * VALLEY.SECTION_STREAM_STRIDE + attempt
	assert(attempt < VALLEY.SECTION_STREAM_STRIDE, "too many attempts")
	return Rng.derive(seed, stream)


## What is wrong with this layout, or nothing: every spine inside its region, no gate or road
## cell on the river except the Crossing's road, which must cross it.
func problems() -> Array[String]:
	var found: Array[String] = []
	var wet := {}
	for cell in river_cells:
		wet[cell] = true
	var all_cells: Array[Vector2i] = []
	# each spine is drawn once and its cells shared by the rules below
	var roads: Array[Array] = []
	for slot in slots:
		var cells := RoadSpline.build(slot.spine).cells
		roads.append(cells)
		for cell in cells:
			if not slot.rect.has_point(cell):
				found.append("region %d: the spine leaves it at %s" % [slot.id, cell])
				break
		var dry := slot.role != ValleyPlan.Id.BLUEWATER_CROSSING
		var wades := cells.any(func(cell: Vector2i) -> bool: return wet.has(cell))
		if dry and (wades or wet.has(slot.entry) or wet.has(slot.exit)):
			found.append("region %d: the road touches the river" % slot.id)
		elif not dry and _wet_runs(cells, wet) != 1:
			found.append("region %d: the road must wade the river in exactly one stretch" % slot.id)
		if not dry and (wet.has(slot.entry) or wet.has(slot.exit)):
			found.append("region %d: the gates must be on dry banks" % slot.id)
		all_cells.append_array(cells)
		if not dry:
			found.append_array(_crossing_problems(slot, cells, slot.entry.y))
	found.append_array(_lane_problems(all_cells))
	found.append_array(_straight_problems(roads))
	found.append_array(_fork_problems(wet, roads))
	return found


## What is wrong with the fork's lower lane (#481): it stays in its regions, keeps dry but for
## one wade of the river on its own level row, follows the lane rule and the straight-leg rule
## as a whole road, and keeps `LANE_APART` cells from the upper lane but near the fork and the
## merge.
func _fork_problems(wet: Dictionary, roads: Array[Array]) -> Array[String]:
	var found: Array[String] = []
	if not slots.any(func(slot: Slot) -> bool: return slot.has_branch()):
		return found
	var road: Array[Vector2i] = []
	var own: Array[Vector2i] = []
	var upper: Array[Vector2i] = []
	var lanes := {}
	for slot in slots:
		var cells: Array[Vector2i] = roads[slot.id]
		if not slot.has_branch():
			road.append_array(cells)
			continue
		var lane := RoadSpline.build(slot.branch_spine).cells
		lanes[slot.id] = lane
		for cell in lane:
			if not slot.rect.has_point(cell):
				found.append("region %d: the lower lane leaves it at %s" % [slot.id, cell])
				break
		var dry := slot.role != ValleyPlan.Id.BLUEWATER_CROSSING
		if dry and lane.any(func(cell: Vector2i) -> bool: return wet.has(cell)):
			found.append("region %d: the lower lane touches the river" % slot.id)
		elif not dry:
			if _wet_runs(lane, wet) != 1:
				found.append("region %d: the lower lane must wade the river once" % slot.id)
			found.append_array(_crossing_problems(slot, lane, slot.branch_entry.y))
		road.append_array(lane)
		own.append_array(lane)
		upper.append_array(cells)
	found.append_array(_lane_problems(road))
	found.append_array(_apart_problems(own, upper))
	for group in straight_groups():
		var cells: Array[Vector2i] = []
		for id in group:
			cells.append_array(lanes.get(id, roads[id]))
		if _longest_straight(cells) > LAYOUT.MAX_STRAIGHT:
			found.append("regions %s: the lower lane runs straight for too long" % [group])
	return found


## The lower lane's own cells keep `LANE_APART` cells from the upper lane's, but within
## `LANE_JOIN` cells of either end of the stretch (the fork and the merge).
static func _apart_problems(own: Array[Vector2i], upper: Array[Vector2i]) -> Array[String]:
	var apart: int = LAYOUT.LANE_APART
	for index in range(LAYOUT.LANE_JOIN, own.size() - LAYOUT.LANE_JOIN):
		for cell in upper:
			if (own[index] - cell).length_squared() < apart * apart:
				return ["the lanes run within %d cells of each other at %s" % [apart, own[index]]]
	return []


## No straight leg longer than `MAX_STRAIGHT` cells, also across the gates between regions (the
## Crossing's level approaches to the bridge excepted).
func _straight_problems(roads: Array[Array]) -> Array[String]:
	var found: Array[String] = []
	for group in straight_groups():
		var cells: Array[Vector2i] = []
		for id in group:
			cells.append_array(roads[id])
		if _longest_straight(cells) > LAYOUT.MAX_STRAIGHT:
			found.append("regions %s: the road runs straight for too long" % [group])
	return found


## The first row a Crossing may be entered on: `GATE_INSET` rows inside the zone before it and
## `drop` rows from the top of the Crossing.
static func _first_row(from: Rect2i, crossing: Rect2i, drop: int) -> int:
	return maxi(from.position.y + LAYOUT.GATE_INSET, crossing.position.y + drop)


## The rows where the Crossing can enter: both gate cells dry (in every river), the river `cells`
## it crosses (those from the left edge of the zone before it to the Crossing's right edge) at
## least `APPROACH_STRAIGHT` cells in from the entry and its far side `CROSSING_REACH` plus
## `CROSSING_BEND_ROOM` cells short of the exit's column, inside both zones by `GATE_INSET` and at
## least `drop` rows from the border the exit is on.
func _crossing_rows(
	from: Rect2i, crossing: Rect2i, exit: Vector2i, cells: Array[Vector2i], drop: int
) -> Array[int]:
	var straight: int = BluewaterCrossingRegion.BLUEWATER.APPROACH_STRAIGHT
	var wet := {}
	for cell in river_cells:
		wet[cell] = true
	var span := {}
	for cell in cells:
		# only the river's stretch the road meets: a river that bends back across the same rows
		# further on (its other arm) is not the Crossing's
		if cell.x < from.position.x or cell.x >= crossing.end.x:
			continue
		var old: Vector2i = span.get(cell.y, Vector2i(cell.x, cell.x))
		span[cell.y] = Vector2i(mini(old.x, cell.x), maxi(old.y, cell.x))
	var left := crossing.position.x
	var north := exit.y == crossing.position.y
	var border := crossing.position.y if north else crossing.end.y - 1
	var rows: Array[int] = []
	var low := maxi(from.position.y, crossing.position.y) + LAYOUT.GATE_INSET
	for y in range(low, mini(from.end.y, crossing.end.y) - LAYOUT.GATE_INSET):
		var here: Vector2i = span.get(y, Vector2i(-1, -1))
		if (
			absi(y - border) >= drop
			and not wet.has(Vector2i(left - 1, y))
			and not wet.has(Vector2i(left, y))
			and here.x - left >= straight
			and here.y + LAYOUT.CROSSING_REACH + LAYOUT.CROSSING_BEND_ROOM <= exit.x
		):
			rows.append(y)
	return rows


## The Crossing's road meets the river level on one row, with straight approaches before and
## after the wet stretch and the far bank in reach of the exit (the real section draws that road).
static func _crossing_problems(slot: Slot, cells: Array[Vector2i], row: int) -> Array[String]:
	var span := BluewaterCrossingRegion._span(slot.crossed, row)
	var reach: int = BluewaterCrossingRegion.BLUEWATER.APPROACH_STRAIGHT
	var found: Array[String] = []
	var first := -1
	var last := -1
	for index in cells.size():
		if slot.crossed.has(cells[index]):
			first = index if first < 0 else first
			last = index
	if span.y < 0 or first < reach or last + reach >= cells.size():
		return ["the crossing has no room for straight approaches"]
	for step in range(1, reach + 1):
		if (
			cells[first - step] != cells[first] + Vector2i.LEFT * step
			or cells[last + step] != cells[last] + Vector2i.RIGHT * step
		):
			found.append("the bridge approaches are not straight")
			break
	if cells[last].y != row:
		found.append("the bridge is not level with the entry")
	return found


## The lane rule over the whole road (the six spines end to end): no cell twice, and no two cells
## `lane_run` or more apart along the road closer than `lane_gap` in a straight line.
func _lane_problems(cells: Array[Vector2i]) -> Array[String]:
	var seen := {}
	for cell in cells:
		if seen.has(cell):
			return ["the road visits %s twice" % cell]
		seen[cell] = true
	for later in range(lane_run, cells.size()):
		for earlier in later - lane_run + 1:
			if (cells[later] - cells[earlier]).length_squared() < lane_gap * lane_gap:
				return ["the road at %s runs beside itself at %s" % [cells[later], cells[earlier]]]
	return []


## How many separate stretches of the road are on the river.
static func _wet_runs(cells: Array[Vector2i], wet: Dictionary) -> int:
	var runs := 0
	var inside := false
	for cell in cells:
		if wet.has(cell) and not inside:
			runs += 1
		inside = wet.has(cell)
	return runs


static func _draw(
	seed: int, rng: Rng, fork_rng: Rng = null, data: Dictionary = SHAPE.DATA
) -> ValleyLayout:
	var layout := ValleyLayout.new()
	layout.seed = seed
	layout.cols = LAYOUT.COLS
	layout.rows = LAYOUT.ROWS
	layout.bend_run = LAYOUT.BEND_RUN
	layout.road_width = ROAD.ROAD_WIDTH_CELLS
	layout.lane_gap = LAYOUT.LANE_GAP
	layout.lane_run = LAYOUT.LANE_RUN
	layout.bare_run_max = LAYOUT.MAIN_BARE_RUN_MAX
	layout.section_attempts = LAYOUT.SECTION_ATTEMPTS
	layout.hero_caps.assign(data["tuning"]["hero_caps"])
	for river: Dictionary in data["rivers"]:
		layout._add_river(river["id"])
	layout.hero_start = _zone_index(data, data["tuning"]["hero_start"])
	if layout.hero_start < 0:
		push_error("tuning: hero_start %s is not a zone" % data["tuning"]["hero_start"])
		return null
	var by_name := LayoutCuts.zones(data, rng)
	var rects: Array[Rect2i] = []
	for zone in data["zones"]:
		rects.append(by_name[zone["name"]])
	var gates := {}
	var river_gates: Array[Dictionary] = []
	for gate in data["gates"]:
		gates[gate["id"]] = gate
		if not gate.has("range"):
			river_gates.append(gate)
	# A river gate leaves the zone before the river (the Meadow) and enters a Crossing, whose left
	# edge the river is read from, and it names the river the Crossing is on; the fork's lanes run
	# through the zones its two gates enclose.
	if river_gates.is_empty():
		push_error("gates: the river has no gate without a range")
		return null
	var meadow_of := {}
	var crossing_of := {}
	var river_of := {}
	for gate in river_gates:
		meadow_of[gate["id"]] = _zone_index(data, gate["from"])
		crossing_of[gate["id"]] = _zone_index(data, gate["to"])
		river_of[crossing_of[gate["id"]]] = gate["river"]
		if meadow_of[gate["id"]] < 0 or crossing_of[gate["id"]] < 0:
			push_error("gates: the river's gate names a zone the layout does not have")
			return null
	var lane_first := -1
	var lane_last := -1
	var fork_gate := ""
	if fork_rng != null:
		lane_first = _zone_index(data, gates[data["fork"]["split"]]["to"])
		lane_last = _zone_index(data, gates[data["fork"]["merge"]]["from"])
		if lane_first < 0 or lane_last < 0:
			push_error("fork: a gate names a zone the layout does not have")
			return null
		for gate in river_gates:
			if meadow_of[gate["id"]] == lane_first and crossing_of[gate["id"]] == lane_last:
				fork_gate = gate["id"]
	layout.pieces = piece_specs(data)
	var entries: Array[Vector2i] = []
	var exits: Array[Vector2i] = []
	entries.resize(rects.size())
	exits.resize(rects.size())
	var rows := {}
	var dry_rows := {}
	var lower := -1
	# The layout's draws in order (the cuts, which come first, are drawn above). The Crossings'
	# gates and the rivers are the special handling: only where their inputs come from is data.
	for step in data["draw"]:
		if step == "spawn":
			entries[0] = LayoutPlaces.edge_cell(data["board"], data["spawn"], rng)
		elif step == "heartstone":
			exits[rects.size() - 1] = LayoutPlaces.edge_cell(data["board"], data["heartstone"], rng)
		elif gates.has(step) and gates[step].has("range"):
			var gate: Dictionary = gates[step]
			var source := _zone_index(data, gate["from"])
			var target := _zone_index(data, gate["to"])
			var cells := LayoutPlaces.gate(gate, rects[source], rects[target], rng)
			exits[source] = cells[0]
			entries[target] = cells[1]
		elif gates.has(step):
			# Crossing: right of the Meadow, on a row where the river leaves room for straight
			# approaches and for the bank to turn to the exit.
			var meadow: int = meadow_of[step]
			var crossing: int = crossing_of[step]
			var first := _first_row(rects[meadow], rects[crossing], LAYOUT.CROSSING_DROP)
			var open: Array[int] = rows.get(step, [] as Array[int])
			if open.is_empty():
				if step == fork_gate:
					return null
				open = [first] as Array[int]
			var y: int = open[rng.next_int(open.size())]
			var left := rects[crossing].position.x
			exits[meadow] = Vector2i(left - 1, y)
			entries[crossing] = Vector2i(left, y)
			# The fork's lower lane: it leaves the Meadow's entry gate and reaches the Crossing on
			# the row `gap` rows below, from its own stream.
			if step == fork_gate:
				lower = y + _gap_below(dry_rows[step], y, first, fork_rng)
		elif layout.river_ids.has(step):
			# The river is drawn again until each Crossing on it has a row to enter on.
			var river_spec := _river_named(data, step)
			for _try in LAYOUT.RIVER_TRIES:
				layout._draw_river(rng, river_spec)
				var every := true
				for gate in river_gates:
					if gate["river"] != step:
						continue
					var id: String = gate["id"]
					var meadow: int = meadow_of[id]
					var crossing: int = crossing_of[id]
					var cells: Array[Vector2i] = layout.river_parts[layout.river_ids.find(step)]
					rows[id] = layout._crossing_rows(
						rects[meadow], rects[crossing], exits[crossing], cells, LAYOUT.CROSSING_DROP
					)
					dry_rows[id] = rows[id]
					if id == fork_gate:
						# The upper lane may enter higher; only the lower one needs the drop to
						# turn north.
						dry_rows[id] = layout._crossing_rows(
							rects[meadow],
							rects[crossing],
							exits[crossing],
							cells,
							LAYOUT.FORK_UPPER_DROP
						)
						var first := _first_row(
							rects[meadow], rects[crossing], LAYOUT.CROSSING_DROP
						)
						rows[id] = _with_lower_row(dry_rows[id], first)
					every = every and not rows[id].is_empty()
				if every:
					break
	for index in rects.size():
		var slot := Slot.new()
		slot.id = index
		slot.role = data["zones"][index]["role"]
		slot.rect = rects[index]
		slot.entry = entries[index]
		slot.exit = exits[index]
		slot.margin = LAYOUT.BLOCK_MARGIN
		slot.bend_run = layout.bend_run
		slot.road_width = layout.road_width
		for cell in layout.river_cells:
			if slot.rect.has_point(cell):
				slot.river.append(cell)
		if river_of.has(index):
			for cell: Vector2i in layout.river_parts[layout.river_ids.find(river_of[index])]:
				if slot.rect.has_point(cell):
					slot.crossed.append(cell)
		if lower >= 0 and index == lane_first:
			slot.branch_entry = slot.entry
			slot.branch_exit = Vector2i(rects[lane_last].position.x - 1, lower)
		elif lower >= 0 and index == lane_last:
			slot.branch_entry = Vector2i(rects[lane_last].position.x, lower)
			slot.branch_exit = slot.exit
		layout.slots.append(slot)
	return layout if RouteComposer.compose(layout, rng) else null


## The rows that can enter the Crossing with a second row `FORK_ROW_GAP` below that can too.
static func _with_lower_row(rows: Array[int], lowest: int) -> Array[int]:
	var found: Array[int] = []
	for row in rows:
		if _gaps_below(rows, row, lowest).size() > 0:
			found.append(row)
	return found


## The row gaps (from `FORK_ROW_GAP`) at which `row` has a lower row among `rows`, `lowest` or
## below.
static func _gaps_below(rows: Array[int], row: int, lowest: int) -> Array[int]:
	var gaps: Array[int] = []
	for gap in range(LAYOUT.FORK_ROW_GAP.x, LAYOUT.FORK_ROW_GAP.y + 1):
		if rows.has(row + gap) and row + gap >= lowest:
			gaps.append(gap)
	return gaps


static func _gap_below(rows: Array[int], row: int, lowest: int, fork_rng: Rng) -> int:
	var gaps := _gaps_below(rows, row, lowest)
	return gaps[fork_rng.next_int(gaps.size())]


## The layout's `pieces` as specs with their zones as slot ids. An entry that is not a Dictionary
## with a list of zones is skipped, and so is a zone that is not a String the layout has, so
## nothing crashes on a file that `LayoutCheck` would have refused.
static func piece_specs(data: Dictionary) -> Array[Dictionary]:
	var specs: Array[Dictionary] = []
	var listed: Variant = data.get("pieces", [])
	if not listed is Array:
		return specs
	for piece: Variant in listed:
		if not piece is Dictionary or not piece.get("zones") is Array:
			continue
		var spec: Dictionary = piece.duplicate()
		var slots: Array[int] = []
		for zone: Variant in piece["zones"]:
			if zone is String and _zone_index(data, zone) >= 0:
				slots.append(_zone_index(data, zone))
		spec["slots"] = slots
		specs.append(spec)
	return specs


## The index of a zone (its slot id) in the layout's `zones` list.
static func _zone_index(data: Dictionary, name: String) -> int:
	for index in data["zones"].size():
		if data["zones"][index]["name"] == name:
			return index
	return -1


## The river `id` of a layout file, or an empty dictionary.
static func _river_named(data: Dictionary, id: String) -> Dictionary:
	for river: Dictionary in data["rivers"]:
		if river["id"] == id:
			return river
	return {}


func _add_river(id: String) -> int:
	river_ids.append(id)
	rivers.append(RoadCurve.new())
	river_parts.append([] as Array[Vector2i])
	river_ends.append(GameMap.RiverEnd.new())
	river_ends.append(GameMap.RiverEnd.new())
	return river_ids.size() - 1


## Draws a river (again, when it has been drawn): source and mouth (a range each along an edge),
## the waypoints it passes and a wobble in between, as a spline (`LayoutRivers`); the cells beside
## the centre line make it wide, to the right of a leg that runs down and below one that runs
## across.
func _draw_river(rng: Rng, spec: Dictionary) -> void:
	var board := Vector2i(LAYOUT.COLS, LAYOUT.ROWS)
	var points := LayoutRivers.draw(board, spec, rng)
	var curve := RoadSpline.build(points)
	var at := river_ids.find(spec["id"])
	if at < 0:
		at = _add_river(spec["id"])
	var cells: Array[Vector2i] = []
	var seen := {}
	var segment := 0
	for index in curve.cells.size():
		while (
			segment + 1 < curve.segment_starts.size()
			and curve.segment_starts[segment + 1] <= curve.cell_points[index]
		):
			segment += 1
		var chord := points[segment + 1] - points[segment]
		var beside := Vector2i.RIGHT if absf(chord.y) >= absf(chord.x) else Vector2i.DOWN
		for step in int(spec["width"]):
			var wet := curve.cells[index] + beside * step
			if not seen.has(wet) and wet.x < LAYOUT.COLS and wet.y < LAYOUT.ROWS:
				seen[wet] = true
				cells.append(wet)
	rivers[at] = curve
	river_parts[at] = cells
	river_ends[2 * at] = LayoutRivers.end_at(points[0], spec["source"]["edge"])
	river_ends[2 * at + 1] = LayoutRivers.end_at(points[-1], spec["mouth"]["edge"])
	river_cells.clear()
	var union := {}
	for part in river_parts:
		for cell: Vector2i in part:
			if not union.has(cell):
				union[cell] = true
				river_cells.append(cell)


## The longest straight run of road cells (steps in one direction), for the rule that a region's
## road has no long straight leg.
static func _longest_straight(cells: Array[Vector2i]) -> int:
	var longest := 1
	var run := 1
	for index in range(2, cells.size()):
		run = (
			run + 1 if cells[index] - cells[index - 1] == cells[index - 1] - cells[index - 2] else 1
		)
		longest = maxi(longest, run)
	return longest


## The share of the six roads on a diagonal: the heading over a cell's reach either side is
## between 20 and 70 degrees off an axis (the ratio of its steps, no trig).
func diagonal_share() -> float:
	var diagonal := 0
	var total := 0
	for slot in slots:
		var curve := RoadSpline.build(slot.spine)
		for index in range(2, curve.xs.size() - 2):
			var across := absf(curve.xs[index + 2] - curve.xs[index - 2])
			var down := absf(curve.ys[index + 2] - curve.ys[index - 2])
			total += 1
			if (
				down * 1000.0 > LAYOUT.DIAGONAL.x * across
				and down * 1000.0 < LAYOUT.DIAGONAL.y * across
			):
				diagonal += 1
	return float(diagonal) / float(maxi(total, 1))


## The direction into the region from the border edge a gate cell is on.
static func _inward(rect: Rect2i, cell: Vector2i) -> Vector2i:
	if cell.x == rect.position.x:
		return Vector2i.RIGHT
	if cell.x == rect.end.x - 1:
		return Vector2i.LEFT
	if cell.y == rect.position.y:
		return Vector2i.DOWN
	return Vector2i.UP


## A whole number from `low` to `high`, both included.
static func _between(rng: Rng, low: int, high: int) -> int:
	return low + rng.next_int(high - low + 1)
