## Healing: what stands and whoever fights for the player get their health back slowly once nobody
## struck them for a while. The castle does not: only the morning and a Mess Tent mend it.
class_name StrongholdHeal
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")


static func step(state: StrongholdState, delta: float) -> void:
	for site in state.sites:
		if site.standing and not RULES.BUILDINGS[site.type].has("flat"):
			_heal(site, RULES.BUILDINGS_HEAL, delta)
	if state.knight.alive():
		_heal(state.knight, RULES.UNITS_HEAL, delta)
	for guard in state.guards:
		if guard.alive():
			_heal(guard, RULES.UNITS_HEAL, delta)


## Heals `hurt` (anything with `hp`, `max_hp` and `heal_wait`) by a share of its health a second.
static func _heal(hurt: RefCounted, share: float, delta: float) -> void:
	if hurt.heal_wait > 0.0:
		hurt.heal_wait = maxf(0.0, hurt.heal_wait - delta)
		return
	if hurt.hp < hurt.max_hp:
		hurt.hp = minf(hurt.max_hp, hurt.hp + hurt.max_hp * share * delta)
