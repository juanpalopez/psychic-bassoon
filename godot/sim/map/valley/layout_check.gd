## The validator of a layout file (#570): what is wrong with it, before a draw reads it. It
## reports problems and `valid` logs them with `push_error`, because an `assert` is stripped from
## a release build. Borders are judged on the zones at their base places; a jitter keeps a cut
## strictly inside its rectangle, and the gate ranges leave room for it.
class_name LayoutCheck
extends RefCounted

const EDGES: Array[String] = ["north", "south", "west", "east"]


## True when the layout has no problem; each problem is logged.
static func valid(layout: Dictionary) -> bool:
	var found := problems(layout)
	# `push_error` even when the caller is quiet, on purpose: an invalid layout file is a bug in
	# the data, not a seed that failed to draw.
	for text in found:
		push_error("layout %s: %s" % [layout.get("id", "?"), text])
	return found.is_empty()


## What is wrong with the layout, or nothing.
static func problems(layout: Dictionary) -> Array[String]:
	var found: Array[String] = []
	_shape_problems(layout, found)
	if not found.is_empty():
		return found
	var board: Vector2i = layout["board"]
	var names := {}
	for zone in layout["zones"]:
		if names.has(zone["name"]):
			found.append("zone name %s is used twice" % zone["name"])
		names[zone["name"]] = true
	var cuts := {}
	var leaves := {}
	_walk(layout["cuts"], Rect2i(0, 0, board.x, board.y), cuts, leaves, found)
	for leaf in leaves:
		if not names.has(leaf):
			found.append("the cuts end in %s, which is not a zone" % leaf)
	for name in names:
		if not leaves.has(name):
			found.append("zone %s is in no cut" % name)
	_draw_problems(layout, cuts, found)
	if found.is_empty():
		var rects := LayoutCuts.zones_at(layout, _base(cuts))
		_road_problems(layout, rects, found)
		_kit_problems(layout, found)
		_piece_problems(layout, found)
		if found.is_empty():
			_tie_problems(layout, rects, found)
		_fork_problems(layout, rects, found)
		_edge_problems("spawn", layout["spawn"], board, null, found)
		var keep: Dictionary = layout["heartstone"]
		_edge_problems("heartstone", keep, board, rects.get(keep["zone"]), found)
		_river_problems(layout["rivers"], board, found)
	return found


## Every key the generator reads is there with its type, so a malformed file reports a message
## and never stops the draw with an invalid access.
static func _shape_problems(layout: Dictionary, found: Array[String]) -> void:
	var types := {
		"board": TYPE_VECTOR2I,
		"cuts": TYPE_DICTIONARY,
		"draw": TYPE_ARRAY,
		"zones": TYPE_ARRAY,
		"road": TYPE_ARRAY,
		"gates": TYPE_ARRAY,
		"spawn": TYPE_DICTIONARY,
		"heartstone": TYPE_DICTIONARY,
		"rivers": TYPE_ARRAY,
		"tuning": TYPE_DICTIONARY,
	}
	for key in types:
		if not layout.has(key):
			found.append("the layout has no %s" % key)
		elif typeof(layout[key]) != types[key]:
			found.append("%s is not a %s" % [key, type_string(types[key])])
	if layout.has("pieces") and not layout["pieces"] is Array:
		found.append("pieces is not a %s" % type_string(TYPE_ARRAY))
	if not found.is_empty():
		return
	var tuning: Dictionary = layout["tuning"]
	if not tuning.get("hero_start") is String:
		found.append("tuning: hero_start must be a zone name (a String)")
	var caps: Variant = tuning.get("hero_caps")
	if not caps is Array or caps.any(func(cap: Variant) -> bool: return not cap is Vector2i):
		found.append("tuning: hero_caps must be an Array of Vector2i")
	if not found.is_empty():
		return
	for gate in layout["gates"]:
		if (
			not gate is Dictionary
			or not (
				gate.get("id") is String and gate.get("from") is String and gate.get("to") is String
			)
		):
			found.append("gates: each gate needs an id, a from and a to (Strings)")
			return
		if gate.has("range") and not gate["range"] is Vector2i:
			found.append("gates: gate %s has a range that is not a Vector2i" % gate["id"])
			return
	for river: Variant in layout["rivers"]:
		if not river is Dictionary or not river.get("id") is String:
			found.append("rivers: each river needs an id (a String)")
			return
	for zone in layout["zones"]:
		if not zone is Dictionary or not zone.get("name") is String or not zone.get("role") is int:
			found.append("zones: each zone needs a name (a String) and a role (an int)")
			return


## Every cut and zone of the tree; a cut must keep each of its sides at least one cell wide
## whatever its jitter draws.
static func _walk(
	side: Variant, rect: Rect2i, cuts: Dictionary, leaves: Dictionary, found: Array[String]
) -> void:
	if side is String:
		leaves[side] = true
		return
	var id: String = side["id"]
	if cuts.has(id):
		found.append("cut %s is used twice" % id)
	cuts[id] = side
	var jitter: int = side["jitter"]
	var x: bool = side["axis"] == "x"
	var low := rect.position.x if x else rect.position.y
	var high := rect.end.x if x else rect.end.y
	if jitter < 0 or side["at"] - jitter <= low or side["at"] + jitter >= high:
		found.append("cut %s can leave its rectangle (jitter %d at %d)" % [id, jitter, side["at"]])
		return
	var halves := LayoutCuts.split(side, rect, side["at"])
	_walk(side["low"], halves[0], cuts, leaves, found)
	_walk(side["high"], halves[1], cuts, leaves, found)


## `draw` is a permutation of every draw the layout makes: its cuts, spawn, gates, rivers and
## Heartstone.
static func _draw_problems(layout: Dictionary, cuts: Dictionary, found: Array[String]) -> void:
	var expected: Array = cuts.keys() + ["spawn", "heartstone"]
	for gate in layout["gates"]:
		expected.append(gate["id"])
	for river in layout["rivers"]:
		expected.append(river["id"])
	var taken := {}
	for id in cuts:
		taken[id] = "cut"
	for gate in layout["gates"]:
		taken[gate["id"]] = "gate"
	for river in layout["rivers"]:
		if taken.has(river["id"]):
			found.append("river %s: the id is already a %s" % [river["id"], taken[river["id"]]])
		taken[river["id"]] = "river"
	var counts := {}
	for name in layout["draw"]:
		counts[name] = counts.get(name, 0) + 1
	for name in expected:
		if counts.get(name, 0) != 1:
			found.append("draw names %s %d times, not once" % [name, counts.get(name, 0)])
		counts.erase(name)
	for index in mini(cuts.size(), layout["draw"].size()):
		if not cuts.has(layout["draw"][index]):
			found.append(
				"draw lists the cuts first, but %s comes before them" % layout["draw"][index]
			)
			break
	for name in counts:
		found.append("draw names %s, which is no cut, gate, river, spawn or heartstone" % name)
	_river_order_problems(layout, found)


## A gate without a range takes its row from the river it names, so it is drawn after that river;
## the gate that leaves the zone it enters (the river's far bank) is read by the river loop, so
## it is drawn before the river.
static func _river_order_problems(layout: Dictionary, found: Array[String]) -> void:
	var draw: Array = layout["draw"]
	for gate in layout["gates"]:
		var at := draw.find(gate["id"])
		var river := draw.find(gate.get("river", ""))
		if gate.has("range") or river < 0 or at < 0:
			continue
		if at < river:
			found.append(
				"draw: %s has no range, so it follows the river, but comes before it" % gate["id"]
			)
		for other in layout["gates"]:
			var before := draw.find(other["id"])
			if other["from"] == gate["to"] and other.has("range") and before > river:
				found.append(
					(
						"draw: %s leaves the zone %s enters, so the river reads it first"
						% [other["id"], gate["id"]]
					)
				)


static func _road_problems(layout: Dictionary, rects: Dictionary, found: Array[String]) -> void:
	var road: Array = layout["road"]
	for name in road:
		if not rects.has(name):
			found.append("the road visits %s, which is not a zone" % name)
	var gates: Array = layout["gates"]
	if found.size() > 0 or gates.size() != road.size() - 1:
		found.append("the road needs one gate between each pair of neighbours")
		return
	for index in gates.size():
		var gate: Dictionary = gates[index]
		var id: String = gate["id"]
		if gate["from"] != road[index] or gate["to"] != road[index + 1]:
			found.append("gate %s is not between %s and %s" % [id, road[index], road[index + 1]])
			continue
		var shared := LayoutPlaces.border(rects[gate["from"]], rects[gate["to"]])
		if shared.is_empty():
			found.append("gate %s: its zones share no border" % id)
		elif gate.has("range"):
			var span: int = shared["last"] - shared["first"]
			var cells: Vector2i = gate["range"]
			if cells.x < 0 or cells.x > cells.y or cells.y > span - 1:
				found.append(
					"gate %s: the range %s does not fit its border of %d cells" % [id, cells, span]
				)
			elif gate.get("anchor", "start") == "end" and cells.x < 1:
				found.append("gate %s: counted from the end, a range starts at 1" % id)


## Each zone is a known kit, the zones list follows the road, the road ends in its one Heartkeep
## Approach, and a layout with a river has a Bluewater Crossing for the road to cross it. (That
## the road wades only in a Crossing, and once, is checked on each drawn layout.)
static func _kit_problems(layout: Dictionary, found: Array[String]) -> void:
	var kits := {}
	var names: Array = []
	var crossings := 0
	var keeps := 0
	for zone in layout["zones"]:
		names.append(zone["name"])
		kits[zone["name"]] = zone["role"]
		if not zone["role"] in range(ValleyPlan.Id.size()):
			found.append("zone %s: %s is not a kit" % [zone["name"], zone["role"]])
		crossings += 1 if zone["role"] == ValleyPlan.Id.BLUEWATER_CROSSING else 0
	var road: Array = layout["road"]
	if names != road:
		found.append("zones: the list must follow the road order")
	for name in road:
		keeps += 1 if kits.get(name) == ValleyPlan.Id.HEARTKEEP_APPROACH else 0
	if keeps != 1:
		found.append("the road has %d Heartkeep Approaches, not exactly one" % keeps)
	elif kits.get(road.back()) != ValleyPlan.Id.HEARTKEEP_APPROACH:
		found.append("the Heartkeep Approach is not last on the road")
	if not layout["rivers"].is_empty() and crossings == 0:
		found.append("the layout has a river and no Bluewater Crossing zone")
	var tuning: Dictionary = layout["tuning"]
	if not kits.has(tuning["hero_start"]):
		found.append("tuning: hero_start %s is not a zone" % tuning["hero_start"])
	for cap: Vector2i in tuning["hero_caps"]:
		if not kits.values().has(cap.x):
			found.append("tuning: hero_caps names kit %d, which no zone has" % cap.x)
		if cap.y < 1:
			found.append("tuning: hero_caps for kit %d allows no steps" % cap.x)


## The optional `pieces`: each entry names a known piece, the zones of the layout it may sit in
## and a chance in whole percent, and a piece is listed once (at most one per map).
static func _piece_problems(layout: Dictionary, found: Array[String]) -> void:
	var kits := {}
	for zone in layout["zones"]:
		kits[zone["name"]] = zone["role"]
	var listed := {}
	for entry: Variant in layout.get("pieces", []):
		if (
			not entry is Dictionary
			or not entry.get("piece") is String
			or not entry.get("chance") is int
			or not entry.get("zones") is Array
			or entry["zones"].any(func(zone: Variant) -> bool: return not zone is String)
		):
			found.append(
				"pieces: each piece needs a piece id, zones (Strings) and a chance (an int)"
			)
			return
		var id: String = entry["piece"]
		if not MapPieces.known(id):
			found.append("pieces: %s is not a piece" % id)
		elif listed.has(id):
			found.append("pieces: %s is listed twice, at most one per map" % id)
		if entry["zones"].is_empty():
			found.append("pieces: %s lists no zone" % id)
		var piece := MapPieces.create(StringName(id))
		var refused: Array[int] = []
		if piece != null:
			refused = piece.refused_kits()
		var seen := {}
		for zone: String in entry["zones"]:
			if seen.has(zone):
				found.append("pieces: %s lists the zone %s twice" % [id, zone])
			seen[zone] = true
			if not kits.has(zone):
				found.append(
					"pieces: %s names the zone %s, which the layout does not have" % [id, zone]
				)
			elif kits[zone] in refused:
				found.append(
					"pieces: %s cannot sit in the zone %s, whose kit refuses it" % [id, zone]
				)
		if entry["chance"] < 0 or entry["chance"] > MapPieces.PERCENT:
			found.append("pieces: %s has a chance of %d, want 0 to 100" % [id, entry["chance"]])
		listed[id] = true


## Each gate without a range (a river gate) names the river its Crossing is on and leads into a
## Bluewater Crossing from the zone right of it (its west neighbour), a Crossing is entered by one
## river gate, a river is named by one, and a Crossing leaves by a gate with a range through its
## north or south border.
static func _tie_problems(layout: Dictionary, rects: Dictionary, found: Array[String]) -> void:
	var kits := {}
	for zone in layout["zones"]:
		kits[zone["name"]] = zone["role"]
	var ids := {}
	for river in layout["rivers"]:
		ids[river["id"]] = false
	var entered := {}
	for gate in layout["gates"]:
		if gate.has("range"):
			continue
		var id: String = gate["id"]
		if not gate.get("river") is String or not ids.has(gate["river"]):
			found.append("gate %s: needs the river it crosses, one the layout has" % id)
		else:
			ids[gate["river"]] = true
		if kits[gate["to"]] != ValleyPlan.Id.BLUEWATER_CROSSING:
			found.append(
				"gate %s: leads into %s, which is not a Bluewater Crossing" % [id, gate["to"]]
			)
		entered[gate["to"]] = entered.get(gate["to"], 0) + 1
		if rects[gate["from"]].end.x != rects[gate["to"]].position.x:
			found.append(
				"gate %s: %s must lie directly west of %s" % [id, gate["from"], gate["to"]]
			)
	for river in ids:
		if not ids[river]:
			found.append("river %s: no gate crosses it" % river)
	for zone in kits:
		if kits[zone] != ValleyPlan.Id.BLUEWATER_CROSSING:
			continue
		var count: int = entered.get(zone, 0)
		if count != 1:
			found.append("zone %s: is entered by %d river gates, not one" % [zone, count])
		var exit := _exit_gate(layout, zone)
		if exit.is_empty() or not exit.has("range"):
			found.append("zone %s: needs an exit gate with a range" % zone)
		elif _leaves_by(rects, exit) == "":
			found.append(
				"gate %s: leaves %s by neither its north nor its south border" % [exit["id"], zone]
			)


## The gate that leaves a zone, or an empty dictionary.
static func _exit_gate(layout: Dictionary, zone: String) -> Dictionary:
	for gate: Dictionary in layout["gates"]:
		if gate["from"] == zone:
			return gate
	return {}


## The border of a gate's `from` zone it leaves by: "north", "south", or "" for a side border.
static func _leaves_by(rects: Dictionary, gate: Dictionary) -> String:
	var from: Rect2i = rects[gate["from"]]
	var to: Rect2i = rects[gate["to"]]
	if from.position.y == to.end.y:
		return "north"
	if from.end.y == to.position.y:
		return "south"
	return ""


## A fork runs from a gate to a gate: it leads into the zone before one river gate and leaves the
## zone after it, so it encloses exactly that one, and its Crossing leaves by the north border (the
## lower lane turns north).
static func _fork_problems(layout: Dictionary, rects: Dictionary, found: Array[String]) -> void:
	var gates := {}
	var open: Array = []
	for gate in layout["gates"]:
		gates[gate["id"]] = gate
		if not gate.has("range"):
			open.append(gate)
	if open.is_empty() and not layout["rivers"].is_empty():
		found.append("gates: the river has no gate without a range")
	if not layout.has("fork") or open.is_empty():
		return
	var fork: Variant = layout["fork"]
	if not fork is Dictionary or not fork.get("split") is String or not fork.get("merge") is String:
		found.append("fork: needs a split gate and a merge gate (Strings)")
		return
	for end in ["split", "merge"]:
		if not gates.has(fork[end]):
			found.append("fork: %s gate %s is not a gate" % [end, fork[end]])
			return
	var enclosed := open.filter(
		func(gate: Dictionary) -> bool:
			return (
				gates[fork["split"]]["to"] == gate["from"]
				and gates[fork["merge"]]["from"] == gate["to"]
			)
	)
	if open.size() > 1 and enclosed.size() != 1:
		found.append("fork: it encloses %d river gates, not one" % enclosed.size())
	elif open.size() == 1 and gates[fork["split"]]["to"] != open[0]["from"]:
		found.append(
			"fork: the split gate %s must lead into the zone before the river" % fork["split"]
		)
	elif open.size() == 1 and gates[fork["merge"]]["from"] != open[0]["to"]:
		found.append("fork: the merge gate %s must leave the zone after the river" % fork["merge"])
	elif enclosed.size() == 1 and rects.has(enclosed[0]["to"]):
		if _leaves_by(rects, gates[fork["merge"]]) != "north":
			found.append("fork: the Crossing %s must leave by its north border" % enclosed[0]["to"])


## A spawn or Heartstone: a known edge and a range of cells on it (inside `zone`'s side of it,
## for the Heartstone).
static func _edge_problems(
	label: String, spec: Dictionary, board: Vector2i, zone: Variant, found: Array[String]
) -> void:
	if not EDGES.has(spec["edge"]):
		found.append("%s: %s is not an edge" % [label, spec["edge"]])
		return
	var length := board.x if spec["edge"] in ["north", "south"] else board.y
	var cells: Vector2i = spec["range"]
	if cells.x < 0 or cells.x > cells.y or cells.y >= length:
		found.append("%s: the range %s does not fit its edge" % [label, cells])
		return
	if spec.has("zone") and zone == null:
		found.append("%s: %s is not a zone" % [label, spec["zone"]])
	elif zone != null:
		for end in [cells.x, cells.y]:
			var cell := LayoutPlaces.cell_on(board, spec["edge"], end)
			if not (zone as Rect2i).has_point(cell):
				found.append("%s: %s is not on the edge of %s" % [label, cell, spec["zone"]])


## The rivers: a layout has a river (for now exactly one), and each one is a river the data can
## draw (#588): an id of its own, a source and a mouth on edges with ranges that fit them, whole
## numbers for its mids, wobble and width, optional waypoints on the board, a leg at every turn of
## some length and no wobbled point that can leave the board.
static func _river_problems(rivers: Array, board: Vector2i, found: Array[String]) -> void:
	if rivers.is_empty():
		found.append("rivers: a layout needs a river, none is listed")
		return
	for river: Dictionary in rivers:
		if _river_shape_problems(river, board, found):
			_river_leg_problems(river, board, found)


## Whether the river is whole (every key there, with its type and range); the problems are added.
static func _river_shape_problems(river: Dictionary, board: Vector2i, found: Array[String]) -> bool:
	var id: String = river["id"]
	var whole := true
	for key in ["source", "mouth"]:
		var end: Variant = river.get(key)
		if (
			not end is Dictionary
			or not end.get("edge") is String
			or not end.get("range") is Vector2i
		):
			found.append(
				"river %s: its %s needs an edge (a String) and a range (a Vector2i)" % [id, key]
			)
			whole = false
		elif not EDGES.has(end["edge"]):
			found.append("river %s: %s is not an edge" % [id, end["edge"]])
			whole = false
		else:
			var length := board.x if end["edge"] in ["north", "south"] else board.y
			var cells: Vector2i = end["range"]
			if cells.x < 0 or cells.x > cells.y or cells.y >= length:
				found.append("river %s: the range %s does not fit its edge" % [id, cells])
				whole = false
	for key in ["mids", "wobble", "width"]:
		if not river.get(key) is int:
			found.append("river %s: %s must be a whole number" % [id, key])
			whole = false
	if not whole:
		return false
	if river["mids"] < 0 or river["wobble"] < 0 or river["width"] < 1:
		found.append("river %s: mids and wobble are at least 0 and width at least 1" % id)
		whole = false
	if not _cells_on(river.get("through", []), board):
		found.append("river %s: through must be an Array of cells on the board" % id)
		whole = false
	return whole


## Whether `cells` is an Array of Vector2i on the board.
static func _cells_on(cells: Variant, board: Vector2i) -> bool:
	if not cells is Array:
		return false
	for cell: Variant in cells:
		if not cell is Vector2i or not Rect2i(Vector2i.ZERO, board).has_point(cell):
			return false
	return true


## A leg of no length, and a wobbled point off the board at either end of the ranges (the points
## are linear in the places drawn, so the corners of the ranges are the worst cases).
static func _river_leg_problems(river: Dictionary, board: Vector2i, found: Array[String]) -> void:
	var id: String = river["id"]
	var through: Array = river.get("through", [])
	if through.is_empty() and river["source"]["edge"] == river["mouth"]["edge"]:
		found.append("river %s: source and mouth are on the same edge, with no through cell" % id)
		return
	for index in range(1, through.size()):
		if through[index] == through[index - 1]:
			found.append(
				"river %s: the through cell %s repeats, a leg of no length" % [id, through[index]]
			)
			return
	var wobble: int = river["wobble"]
	for source_place: int in [river["source"]["range"].x, river["source"]["range"].y]:
		for mouth_place: int in [river["mouth"]["range"].x, river["mouth"]["range"].y]:
			var anchors := LayoutRivers.anchors_for(board, river, source_place, mouth_place)
			for leg in anchors.size() - 1:
				for step in range(1, river["mids"] + 1):
					var t := float(step) / float(river["mids"] + 1)
					for jitter in [-wobble, wobble]:
						var point := LayoutRivers.mid(
							anchors[leg], anchors[leg + 1], t, float(jitter)
						)
						if (
							point.x < 0.0
							or point.y < 0.0
							or point.x >= float(board.x)
							or point.y >= float(board.y)
						):
							found.append("river %s: a wobbled point can leave the board" % id)
							return


static func _base(cuts: Dictionary) -> Dictionary:
	var base := {}
	for id in cuts:
		base[id] = cuts[id]["at"]
	return base
