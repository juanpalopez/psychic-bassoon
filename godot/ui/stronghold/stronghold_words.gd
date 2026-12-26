## The words of the stronghold's HUD, made from the game's state.
class_name StrongholdWords
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
const VALLEY := preload("res://content/stronghold/valley_map.gd")
const REFUSALS := {
	StrongholdEvent.Refusal.CASTLE_FIRST: "Upgrade the castle first",
	StrongholdEvent.Refusal.TOP_LEVEL: "Fully upgraded",
	StrongholdEvent.Refusal.FOLDED: "Stands again in the morning",
}


static func stores(state: StrongholdState) -> String:
	var pay := StrongholdBuildings.income(state)
	return "%d Buttons  +%d daily" % [state.buttons, pay]


static func castle(state: StrongholdState) -> String:
	return "Castle %d / %d" % [int(ceil(state.castle.hp)), int(state.castle.max_hp)]


static func knight(state: StrongholdState) -> String:
	if not state.knight.alive():
		return "Knight\nback in %d" % int(ceil(state.knight.down_for))
	return "Knight\n%d / %d" % [int(ceil(state.knight.hp)), int(state.knight.max_hp)]


## The day or night and what is left of it, and by day where the next raid comes from.
static func clock(state: StrongholdState) -> String:
	if state.phase == StrongholdState.Phase.NIGHT:
		var left := state.foes.size() + state.raid.size()
		return "Night %d of %d\n%d foes left" % [state.night, RULES.NIGHTS, left]
	var seconds := int(ceil(maxf(0.0, state.clock)))
	return "Day %d: %d s\n%s" % [state.night + 1, seconds, raid(state)]


## "12 foes from the west and north".
static func raid(state: StrongholdState) -> String:
	var sides: Array[String] = []
	for foe in state.raid:
		var side := String(VALLEY.CAVES[foe.cave].side)
		if not sides.has(side):
			sides.append(side)
	var last: String = sides.pop_back()
	var from := last if sides.is_empty() else ", ".join(sides) + " and " + last
	return "%d foes from the %s" % [state.raid.size(), from]


## What the button of a new building says.
static func new_building(state: StrongholdState, type: StringName) -> String:
	var name: String = RULES.BUILDINGS[type].name
	return "%s\n%d" % [name.replace(" ", "\n"), StrongholdBuildings.price_of(state, type)]


## What the upgrade button says: the name and price, or why it cannot be pressed.
static func upgrade(state: StrongholdState, site: StrongholdBuilding) -> String:
	var name: String = RULES.BUILDINGS[site.type].name
	var pieces := StrongholdBuildings.upgraded_with(state, site).size()
	if pieces > 1:
		name = "%s, %d pieces" % [name, pieces]
	var refusal := StrongholdBuildings.refusal_to_upgrade(state, site)
	if refusal in [StrongholdEvent.Refusal.NONE, StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS]:
		return "%s\nUpgrade for %d" % [name, StrongholdBuildings.upgrade_cost(state, site)]
	return "%s\n%s" % [name, REFUSALS[refusal]]


static func removal(site: StrongholdBuilding) -> String:
	return "Remove\n+%d" % StrongholdBuildings.paid_back(site)
