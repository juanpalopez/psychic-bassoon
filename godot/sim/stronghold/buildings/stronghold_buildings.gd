## Building, upgrading and losing buildings, and the ways round them.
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
	for row in range(block.position.y, block.end.y):
		for col in range(block.position.x, block.end.x):
			if state.map.is_open(Vector2i(col, row)):
				site.cells.append(state.map.index(Vector2i(col, row)))
	return site


## An upgrade adds the health the level adds, so it does not mend what was lost.
static func _raise_to(site: StrongholdBuilding, type: StringName, level: int) -> void:
	var before := site.max_hp
	site.type = type
	site.level = level
	site.max_hp = float(RULES.BUILDINGS[type].hp[level - 1])
	site.hp += site.max_hp - before
	site.standing = true
