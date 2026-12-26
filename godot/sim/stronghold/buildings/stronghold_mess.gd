## The Mess Tents: each gives the Knight, the guards and the hurt buildings near it some health
## back.
class_name StrongholdMess
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")


static func step(state: StrongholdState, delta: float) -> void:
	for tent in state.sites:
		if not tent.standing or not RULES.BUILDINGS[tent.type].has("cares"):
			continue
		var reach: float = RULES.BUILDINGS[tent.type].cares[tent.level - 1]
		var gives: float = RULES.BUILDINGS[tent.type].mends[tent.level - 1] * delta
		var at := Vector2(tent.x, tent.y)
		var knight := state.knight
		if knight.alive() and at.distance_to(Vector2(knight.x, knight.y)) < reach:
			knight.hp = minf(knight.max_hp, knight.hp + gives)
		for guard in state.guards:
			if guard.alive() and at.distance_to(Vector2(guard.x, guard.y)) < reach:
				guard.hp = minf(guard.max_hp, guard.hp + gives)
		for site: StrongholdBuilding in [state.castle] + state.sites:
			if site.standing and at.distance_to(Vector2(site.x, site.y)) < reach:
				site.hp = minf(site.max_hp, site.hp + gives)
