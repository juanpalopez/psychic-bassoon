## The words of the stronghold's HUD, made from the game's state.
class_name StrongholdWords
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
const VALLEY := preload("res://content/stronghold/valley_map.gd")
const REFUSALS := {
	StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS: "Not enough Buttons",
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
	return "Knight %d / %d" % [int(ceil(state.knight.hp)), int(state.knight.max_hp)]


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


## What a build button says: the name and price, and why it cannot be pressed.
static func offer(state: StrongholdState, site: StrongholdBuilding, type: StringName) -> String:
	var name: String = RULES.BUILDINGS[type].name
	var refusal := StrongholdBuildings.refusal_of(state, site, type)
	var cost := StrongholdBuildings.cost_of(site, type)
	if cost < 0:
		return "%s\n%s" % [name, REFUSALS[refusal]]
	var line := "%s %d" % ["Upgrade for" if site.level > 0 else "Build for", cost]
	if refusal in [StrongholdEvent.Refusal.CASTLE_FIRST, StrongholdEvent.Refusal.FOLDED]:
		line = REFUSALS[refusal]
	return "%s\n%s" % [name, line]
