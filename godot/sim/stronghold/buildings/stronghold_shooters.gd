## The castle and the towers: each shoots the nearest foe in its range, over walls and cliffs.
class_name StrongholdShooters
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")


static func step(state: StrongholdState, delta: float) -> void:
	_shoot(state, state.castle, delta)
	for site in state.sites:
		if site.standing and RULES.SHOOTERS.has(site.type):
			_shoot(state, site, delta)


static func _shoot(state: StrongholdState, shooter: StrongholdBuilding, delta: float) -> void:
	shooter.cooldown = maxf(0.0, shooter.cooldown - delta)
	if shooter.cooldown > 0.0:
		return
	var numbers: Dictionary = RULES.SHOOTERS[shooter.type]
	var target := _nearest(state, shooter, numbers.range[shooter.level - 1])
	if target == null:
		return
	shooter.cooldown = numbers.interval
	var damage := float(numbers.damage[shooter.level - 1])
	for foe in state.foes:
		var gap := Vector2(foe.x - target.x, foe.y - target.y).length()
		if foe == target or gap < float(numbers.splash):
			foe.hp -= damage
			foe.slow_for = maxf(foe.slow_for, numbers.get("slows", 0.0))
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.SHOT, shooter.id, target.id))


static func _nearest(
	state: StrongholdState, shooter: StrongholdBuilding, shot_range: float
) -> StrongholdFoe:
	var best: StrongholdFoe = null
	var best_gap := shot_range
	for foe in state.foes:
		var gap := Vector2(foe.x - shooter.x, foe.y - shooter.y).length()
		if foe.hp > 0.0 and gap < best_gap:
			best = foe
			best_gap = gap
	return best
