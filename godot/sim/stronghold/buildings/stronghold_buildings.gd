## Building anywhere on open ground, upgrading and losing buildings, and the ways round them.
class_name StrongholdBuildings
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
const VALLEY := preload("res://content/stronghold/valley_map.gd")


## Puts the castle and the free sites of the valley map on the board.
static func place(state: StrongholdState) -> void:
	state.castle = _site(state, [&"castle"], 0, VALLEY.CASTLE)
	_raise_to(state.castle, &"castle", 1)
	for site in VALLEY.SITES:
		state.sites.append(_site(state, site.types, site.area, site.cells))


static func find(state: StrongholdState, id: int) -> StrongholdBuilding:
	if id == state.castle.id:
		return state.castle
	for site in state.sites:
		if site.id == id:
			return site
	return null


## What the next level of `type` (never empty) costs on this site, or -1 when it stands at its
## last level.
static func cost_of(site: StrongholdBuilding, type: StringName) -> int:
	var costs: Array = RULES.BUILDINGS[type].cost
	return costs[site.level] if site.level < costs.size() else -1


## Why `type` cannot be built or upgraded here now, or `NONE`. An empty `type` is what stands here.
static func refusal_of(
	state: StrongholdState, site: StrongholdBuilding, type: StringName = &""
) -> StrongholdEvent.Refusal:
	var wanted := site.type if type == &"" else type
	if not site.types.has(wanted) or (site.level > 0 and wanted != site.type):
		return StrongholdEvent.Refusal.NOT_HERE
	if cost_of(site, wanted) < 0:
		return StrongholdEvent.Refusal.TOP_LEVEL
	if site.level > 0 and not site.standing:
		return StrongholdEvent.Refusal.FOLDED
	# nothing is upgraded past the castle's own level
	if site != state.castle and site.level > 0 and site.level >= state.castle.level:
		return StrongholdEvent.Refusal.CASTLE_FIRST
	if state.buttons < cost_of(site, wanted):
		return StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS
	return StrongholdEvent.Refusal.NONE


static func build(state: StrongholdState, command: StrongholdCommand) -> void:
	var site := find(state, command.building_id)
	var refusal := StrongholdEvent.Refusal.NOT_HERE
	if site != null:
		refusal = refusal_of(state, site, command.type)
	if refusal != StrongholdEvent.Refusal.NONE:
		var event := StrongholdEvent.of(StrongholdEvent.Kind.REFUSED, command.building_id)
		event.refusal = refusal
		state.events.append(event)
		return
	var type := site.type if command.type == &"" else command.type
	state.buttons -= cost_of(site, type)
	_raise_to(site, type, site.level + 1)
	if site == state.castle:
		StrongholdKnight.grow(state)
	state.ways_changed = true
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.BUILT, site.id))


## What a new building of `type` costs now.
static func price_of(state: StrongholdState, type: StringName) -> int:
	var price: int = RULES.BUILDINGS[type].cost[0]
	if type == &"house":
		for site in state.sites:
			price += RULES.DEARER_HOUSE if site.type == type else 0
	return price


## The cells a building of `type` covers with its top left one on `cell`.
static func room_of(type: StringName, cell: Vector2i) -> Rect2i:
	var side: int = RULES.BUILDINGS[type].size
	return Rect2i(cell, Vector2i(side, side))


## Whether a new building of `type` has room on `cell`: open ground all under it, nothing built,
## no foe there, and neither a cave nor the castle right beside it.
static func fits(state: StrongholdState, type: StringName, cell: Vector2i) -> bool:
	var room := room_of(type, cell)
	if room.intersects(VALLEY.CASTLE.grow(RULES.CASTLE_ROOM)):
		return false
	for cave in VALLEY.CAVES:
		if room.intersects(Rect2i(cave.cell, Vector2i.ONE).grow(RULES.CAVE_ROOM)):
			return false
	for index in _cells_of(state.map, room):
		if state.built.has(index):
			return false
		# a bridge only holds a wall
		if room.size.x > 1 and state.map.ground[index] == StrongholdMap.Ground.BRIDGE:
			return false
	for foe in state.foes:
		if room.has_point(FreeWalk.cell_of(Vector2(foe.x, foe.y))):
			return false
	return _cells_of(state.map, room).size() == room.get_area()


## Why `type` cannot go up on `cell` now, or `NONE`.
static func refusal_to_place(
	state: StrongholdState, type: StringName, cell: Vector2i
) -> StrongholdEvent.Refusal:
	if type == &"castle" or not RULES.BUILDINGS.has(type) or not fits(state, type, cell):
		return StrongholdEvent.Refusal.NOT_HERE
	if state.buttons < price_of(state, type):
		return StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS
	return StrongholdEvent.Refusal.NONE


static func place_new(state: StrongholdState, type: StringName, cell: Vector2i) -> void:
	var refusal := refusal_to_place(state, type, cell)
	if refusal != StrongholdEvent.Refusal.NONE:
		_refuse(state, -1, refusal)
		return
	state.buttons -= price_of(state, type)
	var site := _raise(state, type, cell)
	state.sites.append(site)
	for index in site.cells:
		state.built[index] = site
	state.ways_changed = true
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.BUILT, site.id))


## What one upgrade of a building takes along: itself, or for a wall the nearest pieces of its
## level that touch it or each other.
static func upgraded_with(
	state: StrongholdState, site: StrongholdBuilding
) -> Array[StrongholdBuilding]:
	var run: Array[StrongholdBuilding] = [site]
	if site.type != &"wall":
		return run
	var next := 0
	while next < run.size() and run.size() < RULES.WALL_RUN:
		var cell := state.map.cell_at(run[next].cells[0])
		next += 1
		for step in StrongholdMap.STEPS:
			if not state.map.contains(cell + step):
				continue
			var beside: StrongholdBuilding = state.built.get(state.map.index(cell + step))
			if beside == null or beside.type != &"wall" or beside.level != site.level:
				continue
			if beside.standing and not run.has(beside) and run.size() < RULES.WALL_RUN:
				run.append(beside)
	return run


## What the next level costs, or -1 when it stands at its last level.
static func upgrade_cost(state: StrongholdState, site: StrongholdBuilding) -> int:
	var costs: Array = RULES.BUILDINGS[site.type].cost
	if site.level >= costs.size():
		return -1
	return costs[site.level] * upgraded_with(state, site).size()


## Why a building cannot be upgraded now, or `NONE`.
static func refusal_to_upgrade(
	state: StrongholdState, site: StrongholdBuilding
) -> StrongholdEvent.Refusal:
	if upgrade_cost(state, site) < 0:
		return StrongholdEvent.Refusal.TOP_LEVEL
	if not site.standing:
		return StrongholdEvent.Refusal.FOLDED
	# nothing is upgraded past the castle's own level
	if site != state.castle and site.level >= state.castle.level:
		return StrongholdEvent.Refusal.CASTLE_FIRST
	if state.buttons < upgrade_cost(state, site):
		return StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS
	return StrongholdEvent.Refusal.NONE


static func upgrade(state: StrongholdState, id: int) -> void:
	var site := find(state, id)
	var refusal := StrongholdEvent.Refusal.NOT_HERE
	if site != null:
		refusal = refusal_to_upgrade(state, site)
	if refusal != StrongholdEvent.Refusal.NONE:
		_refuse(state, id, refusal)
		return
	state.buttons -= upgrade_cost(state, site)
	for piece in upgraded_with(state, site):
		_raise_to(piece, piece.type, piece.level + 1)
	if site == state.castle:
		StrongholdKnight.grow(state)
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.BUILT, site.id))


## What taking a building down gives back: less for a hurt one and nothing for a fallen one, so
## that building it again is no cheap repair.
static func paid_back(site: StrongholdBuilding) -> int:
	var whole := site.hp / site.max_hp if site.standing else 0.0
	return int(floor(float(RULES.BUILDINGS[site.type].cost[0]) * RULES.PAID_BACK * whole))


static func remove(state: StrongholdState, id: int) -> void:
	var site := find(state, id)
	if site == null or site == state.castle:
		_refuse(state, id, StrongholdEvent.Refusal.NOT_HERE)
		return
	state.buttons += paid_back(site)
	state.sites.erase(site)
	for index in site.cells:
		state.built.erase(index)
	state.ways_changed = true
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.REMOVED, id))


## A foe strikes a building. At no health it folds flat until the morning; the castle's fall ends
## the game.
static func hurt(state: StrongholdState, building: StrongholdBuilding, damage: float) -> void:
	if not building.standing:
		return
	building.hp = maxf(0.0, building.hp - damage)
	if building.hp > 0.0:
		return
	building.standing = false
	state.ways_changed = true
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.FELL, building.id))
	if building == state.castle:
		state.outcome = StrongholdState.Outcome.LOST


## What the next morning pays.
static func income(state: StrongholdState) -> int:
	var pay := RULES.CASTLE_PAY
	for site in state.sites:
		if site.type == &"house" and site.standing:
			pay += RULES.BUILDINGS[site.type].pay[site.level - 1]
	return pay


## Every fallen building stands again, whole; the castle gets a share of its health back.
static func mend(state: StrongholdState) -> void:
	for site in state.sites:
		if site.level > 0:
			site.standing = true
			site.hp = site.max_hp
	var castle := state.castle
	castle.hp = minf(castle.max_hp, castle.hp + castle.max_hp * RULES.CASTLE_MENDS)
	state.ways_changed = true


## Finds the ways again, once after any number of changes.
static func refresh_ways(state: StrongholdState) -> void:
	if not state.ways_changed:
		return
	state.ways_changed = false
	state.blocks.clear()
	state.solid.clear()
	state.targets.assign([state.castle])
	for index in state.castle.cells:
		state.solid[index] = RULES.SOLID_PRICE
		state.blocks[index] = state.castle
	var prices: Dictionary[int, int] = {}
	var goals := state.castle.cells.duplicate()
	for site in state.sites:
		if not site.standing:
			continue
		for index in site.cells:
			state.blocks[index] = site
			prices[index] = RULES.BUILT_PRICE
			if site.type != &"wall":
				state.solid[index] = RULES.SOLID_PRICE
		if site.type != &"wall":
			state.targets.append(site)
		if site.type == &"house":
			goals.append_array(site.cells)
	state.to_castle = FlowField.toward(state.map, state.castle.cells, prices)
	state.to_houses = FlowField.toward(state.map, goals, prices)


static func _site(
	state: StrongholdState, types: Array[StringName], area: int, block: Rect2i
) -> StrongholdBuilding:
	var site := StrongholdBuilding.new()
	site.id = state.next_id
	state.next_id += 1
	site.types = types
	site.area = area
	site.x = float(block.position.x) + float(block.size.x) / 2.0
	site.y = float(block.position.y) + float(block.size.y) / 2.0
	site.cells = _cells_of(state.map, block)
	return site


static func _refuse(state: StrongholdState, id: int, why: StrongholdEvent.Refusal) -> void:
	var event := StrongholdEvent.of(StrongholdEvent.Kind.REFUSED, id)
	event.refusal = why
	state.events.append(event)


## The open cells of a block, as map indices.
static func _cells_of(map: StrongholdMap, room: Rect2i) -> PackedInt32Array:
	var cells := PackedInt32Array()
	for row in range(room.position.y, room.end.y):
		for col in range(room.position.x, room.end.x):
			if map.is_open(Vector2i(col, row)):
				cells.append(map.index(Vector2i(col, row)))
	return cells


static func _raise(state: StrongholdState, type: StringName, cell: Vector2i) -> StrongholdBuilding:
	var room := room_of(type, cell)
	var site := StrongholdBuilding.new()
	site.id = state.next_id
	state.next_id += 1
	site.x = float(room.position.x) + float(room.size.x) / 2.0
	site.y = float(room.position.y) + float(room.size.y) / 2.0
	site.cells = _cells_of(state.map, room)
	_raise_to(site, type, 1)
	return site


## An upgrade adds the health the level adds, so it does not mend what was lost.
static func _raise_to(site: StrongholdBuilding, type: StringName, level: int) -> void:
	var before := site.max_hp
	site.type = type
	site.level = level
	site.max_hp = float(RULES.BUILDINGS[type].hp[level - 1])
	site.hp += site.max_hp - before
	site.standing = true
