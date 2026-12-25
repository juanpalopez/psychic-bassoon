## Towers shooting. Each tick, after the foes move, a tower whose cooldown has
## run out picks the foe nearest the Heartstone within its reach and fires; its
## cooldown then restarts at one over its rate (plus what the last tick ran
## over). The Spool Guard hits one foe, the Thimble Mortar everything within its
## splash of the target. The shot happens the tick it is fired (a renderer draws
## the flight from the TOWER_FIRED event). A beam tower (the Prism Spire) fires
## no shots: it locks a foe and hurts it a little every tick.
class_name TowerFire
extends RefCounted

const TOWERS := preload("res://content/towers.gd")
const RULES := preload("res://content/game_rules.gd")


## Runs every tower's turn.
static func step(game: GameState) -> void:
	for tower in game.towers:
		var def: Dictionary = TOWERS.DEFS[tower.type]
		if def.get("guards", false) or def.get("support", false):
			continue
		if def.get("beam", false):
			_beam(game, tower, def, _rally(game, tower))
			continue
		var haste := _rally(game, tower)
		var was_ready := tower.cooldown <= RULES.TIMER_EPSILON
		tower.cooldown -= Game.TICK_SECONDS
		if tower.cooldown > RULES.TIMER_EPSILON:
			continue
		var target := target_for(game, tower)
		if target == null:
			# an idle tower waits at 0, so it keeps no head start
			tower.cooldown = 0.0
			continue
		# the part of the last tick that ran past the cooldown carries over, so a
		# rate that does not divide the tick still averages out; a tower that was
		# already waiting has no such remainder
		var carried := 0.0 if was_ready else tower.cooldown
		tower.cooldown = carried + 1.0 / (float(def.rate[tower.level]) * (1.0 + haste))
		_fire(game, tower, def, target)


## The share of attack speed the Knight's Rally Cry gives this tower (0.0 out of its reach).
static func _rally(game: GameState, tower: Tower) -> float:
	var fed := Reclaim.fed_share(game, tower)
	if not Heroes.rallying(game):
		return fed
	var centre := game.map.socket_centre(Vector2i(tower.col, tower.row))
	return Heroes.rally_share(game, centre, "attack_speed") + fed


## How far the tower reaches, in cells: its level's range times the bonus of the
## elevation of its socket.
static func reach_of(game: GameState, tower: Tower) -> float:
	var base: float = TOWERS.DEFS[tower.type].range[tower.level]
	var seen := 1.0 + Specs.recon_bonus(game, tower)
	return base * game.map.range_multiplier(Vector2i(tower.col, tower.row)) * seen


## How far the tower hits a ground foe on the centre line: its reach plus half the map's reach
## band (#446). The band is added after the elevation bonus, so the bonus does not scale it.
static func ground_reach_of(game: GameState, tower: Tower) -> float:
	return reach_of(game, tower) + game.map.reach_margin()


## How far the tower hits this foe: a flying foe has no road, so no band.
static func reach_to(game: GameState, tower: Tower, foe: Foe) -> float:
	return reach_of(game, tower) if foe.flying else ground_reach_of(game, tower)


## The foe the tower shoots: of the live foes in reach, the one with the least
## distance left to walk on its own route (routes differ in length, so the
## distance walked is not comparable); the foe that spawned first wins a tie. A support foe in
## reach (the Ink Shaman) is shot before any other. With `ground_only` a flying foe is never chosen.
static func target_for(game: GameState, tower: Tower, ground_only: bool = false) -> Foe:
	var centre := game.map.socket_centre(Vector2i(tower.col, tower.row))
	var best: Foe = null
	var best_left := 0.0
	for foe in foes_within_reach(game, centre.x, centre.y, reach_of(game, tower)):
		if not can_hit(TOWERS.DEFS[tower.type], foe) or (ground_only and foe.flying):
			continue
		var left := (game.air_routes if foe.flying else game.routes)[foe.route].total - foe.distance
		var better := best == null or left < best_left
		if best != null and foe.support != best.support:
			better = foe.support
		if better:
			best = foe
			best_left = left
	return best


## Whether a tower of this kind can hit the foe: only an anti-air tower hits a flying one.
static func can_hit(def: Dictionary, foe: Foe) -> bool:
	return not foe.flying or bool(def.get("anti_air", false))


## The live foes whose centre is within `radius` of a point, in spawn order.
static func foes_within(game: GameState, x: float, y: float, radius: float) -> Array[Foe]:
	var found: Array[Foe] = []
	var limit := radius * radius
	for foe in game.foes:
		var dx := foe.x - x
		var dy := foe.y - y
		if foe.alive and dx * dx + dy * dy <= limit:
			found.append(foe)
	return found


## The live foes in reach of a point whose reach (without the band) is `radius`, in spawn order: a
## ground foe up to half the map's reach band further out, a flying foe exactly `radius`.
static func foes_within_reach(game: GameState, x: float, y: float, radius: float) -> Array[Foe]:
	var found: Array[Foe] = []
	var ground := radius + game.map.reach_margin()
	for foe in game.foes:
		var reach := radius if foe.flying else ground
		var dx := foe.x - x
		var dy := foe.y - y
		if foe.alive and dx * dx + dy * dy <= reach * reach:
			found.append(foe)
	return found


## Lets go of every lock whose foe has fallen, so no tower keeps pointing at a
## foe that is about to leave the game. Run after all towers have fired.
static func release_fallen_locks(game: GameState) -> void:
	for tower in game.towers:
		if tower.target_id < 0:
			continue
		var held := false
		for foe in game.foes:
			if foe.id == tower.target_id and foe.alive:
				held = true
				break
		if not held:
			tower.target_id = -1


## A beam tower's turn: keep the locked foe while it lives and stays in reach,
## else lock the foe the tower would target, and hurt it a tick's share of the
## beam's damage per second. No event is emitted: render reads `target_id`.
static func _beam(game: GameState, tower: Tower, def: Dictionary, haste: float = 0.0) -> void:
	var target := _locked_foe(game, tower)
	var best := target_for(game, tower)
	# a lock holds, except that a support foe coming into reach takes it from any other foe
	if target == null or (best != null and best.support and not target.support):
		target = best
	tower.target_id = target.id if target != null else -1
	if target == null:
		return
	var per_second := float(def.damage[tower.level]) * (1.0 + haste)
	var kind := Damage.kind_named(def.damage_type)
	Damage.apply_beam(game, target, per_second, kind, Game.TICK_SECONDS)
	Specs.corrode(tower, target)


## The foe the tower is locked on, if it is still alive and within reach.
static func _locked_foe(game: GameState, tower: Tower) -> Foe:
	if tower.target_id < 0:
		return null
	var reach := reach_of(game, tower)
	var centre := game.map.socket_centre(Vector2i(tower.col, tower.row))
	for foe in foes_within_reach(game, centre.x, centre.y, reach):
		if foe.id == tower.target_id and can_hit(TOWERS.DEFS[tower.type], foe):
			return foe
	return null


static func _fire(game: GameState, tower: Tower, def: Dictionary, target: Foe) -> void:
	var splash := 0.0
	if def.has("splash"):
		splash = float(def.splash[tower.level]) * (1.0 + Specs.splash_bonus(tower))
	var event := GameEvent.of(GameEvent.Kind.TOWER_FIRED)
	event.tower_id = tower.id
	event.foe_id = target.id
	event.x = target.x
	event.y = target.y
	event.splash = splash
	game.events.append(event)
	var kind := Damage.kind_named(def.damage_type)
	var amount := float(def.damage[tower.level])
	var ignore := Specs.armor_ignore(tower)
	if splash <= 0.0:
		Damage.apply(game, target, amount, kind, ignore, Specs.damage_bonus(game, target, kind))
		return
	# find who is in the blast before the first hit can change anything
	for foe in foes_within(game, target.x, target.y, splash):
		if can_hit(def, foe):
			Damage.apply(game, foe, amount, kind, ignore, Specs.damage_bonus(game, foe, kind))
	Specs.leave_residue(game, tower, target, splash)
