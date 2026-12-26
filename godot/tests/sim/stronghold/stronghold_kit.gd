## Helpers for the stronghold tests: running ticks, and finding a site to build on.
class_name StrongholdKit
extends RefCounted


static func run(state: StrongholdState, seconds: float) -> void:
	for i in int(ceil(seconds / Stronghold.TICK_SECONDS)):
		Stronghold.tick(state)


static func do(state: StrongholdState, command: StrongholdCommand) -> void:
	Stronghold.submit(state, command)
	Stronghold.tick(state)


## The first free site that takes `type`, in `area`.
static func site_for(state: StrongholdState, type: StringName, area: int = 0) -> StrongholdBuilding:
	for site in state.sites:
		if site.level == 0 and site.area == area and site.types.has(type):
			return site
	return null


## Puts a building up with its top left cell on `cell`, whatever it costs, and gives it back.
static func put(
	state: StrongholdState, type: StringName, cell := Vector2i(28, 17)
) -> StrongholdBuilding:
	var buttons := state.buttons
	state.buttons = 100000
	StrongholdBuildings.place_new(state, type, cell)
	state.buttons = buttons
	StrongholdBuildings.refresh_ways(state)
	return state.built.get(state.map.index(cell))


## Walls on every cell of a line.
static func wall_line(state: StrongholdState, line: Rect2i) -> Array[StrongholdBuilding]:
	var pieces: Array[StrongholdBuilding] = []
	for y in range(line.position.y, line.end.y):
		for x in range(line.position.x, line.end.x):
			pieces.append(put(state, &"wall", Vector2i(x, y)))
	return pieces


static func has_event(state: StrongholdState, kind: StrongholdEvent.Kind) -> bool:
	return state.events.any(func(event: StrongholdEvent) -> bool: return event.kind == kind)


## A game with an empty raid that is held at night, to put single foes on the board.
static func quiet_night(seed: int = 1) -> StrongholdState:
	var state := Stronghold.create(seed)
	do(state, StrongholdCommand.start_night())
	state.raid.assign([StrongholdRaid.of(&"scrapGoblin", 0, INF)])
	return state


static func foe_at(state: StrongholdState, type: StringName, x: float, y: float) -> StrongholdFoe:
	var foe := StrongholdFoes.spawn(state, type, Vector2i.ZERO)
	foe.x = x
	foe.y = y
	return foe
