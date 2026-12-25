## The hero context (#275): placing the hero and walking it along its cell path. Orders arrive
## as `MOVE_HERO` commands; the walk runs once a tick.
class_name Heroes
extends RefCounted

const HEROES := preload("res://content/heroes.gd")
const RULES := preload("res://content/game_rules.gd")
const HALF := 0.5


## Places a hero of `type` at the Heartstone and builds the walkable graph it paths on. The game
## board does this in `Game.create`; a mechanic test calls it when it needs the hero.
static func place(game: GameState, type: String) -> void:
	game.hero_graph = HeroGraph.from_map(game.map)
	var def: Dictionary = HEROES.DEFS[type]
	var hero := Hero.new()
	hero.type = type
	hero.id = game.next_id
	game.next_id += 1
	hero.armor = def.armor
	hero.damage = def.damage
	hero.interval = def.interval
	hero.radius = def.radius
	hero.max_hp = def.hp
	hero.hp = hero.max_hp
	hero.speed = def.speed
	hero.cell = _home(game)
	hero.x = float(hero.cell.x) + HALF
	hero.y = float(hero.cell.y) + HALF
	game.hero = hero


## Sends the hero to a cell. Rejected when there is no hero, the cell is not ground it can stand
## on, or it cannot get there; a new order replaces the walk it is on.
static func order(game: GameState, command: Command) -> void:
	if game.hero == null:
		return Game.reject(game, command, GameEvent.RejectReason.NO_HERO)
	if not game.hero.alive:
		return Game.reject(game, command, GameEvent.RejectReason.HERO_FALLEN)
	var to := Vector2i(command.col, command.row)
	if not game.hero_graph.is_open(to):
		return Game.reject(game, command, GameEvent.RejectReason.NOT_WALKABLE)
	var cells := game.hero_graph.walk(game.hero.cell, to)
	if cells.is_empty():
		return Game.reject(game, command, GameEvent.RejectReason.UNREACHABLE)
	# a hero between two cell centres walks on from where it is when that line is clear, else it
	# first goes back to the centre of its cell (a repeated order would otherwise pull it back
	# every time)
	var hero := game.hero
	var at_centre := hero.x == float(hero.cell.x) + HALF and hero.y == float(hero.cell.y) + HALF
	if not at_centre and cells.size() > 1:
		var ahead := Vector2(float(cells[1].x) + HALF, float(cells[1].y) + HALF)
		if game.hero_graph.clear_segment(Vector2(hero.x, hero.y), ahead):
			cells.remove_at(0)
	game.hero.path = cells
	# a new move lets go of the held foe; it keeps striking while it stays in reach
	var held := Melee.held_foe(game, game.hero)
	if held != null:
		Melee.release(held, game.hero)
		game.hero.chaser_id = held.id
	var event := GameEvent.of(GameEvent.Kind.HERO_ORDERED)
	event.x = float(to.x) + HALF
	event.y = float(to.y) + HALF
	game.events.append(event)


## ACTIVATE_ABILITY naming a hero: the ability its content gives it.
static func cast(game: GameState, command: Command) -> void:
	var def: Dictionary = HEROES.DEFS[game.hero.type]
	if def.has("blade_whirl"):
		whirl(game, command)
	elif def.has("hearty_helping"):
		_help(game, command, def.hearty_helping)
	else:
		_flare(game, command, def.lantern_flare)


## Whether the hero's ability can start now; a refusal is reported.
static func _ready_to_cast(game: GameState, command: Command) -> bool:
	if not game.hero.alive:
		Game.reject(game, command, GameEvent.RejectReason.HERO_FALLEN)
		return false
	if game.hero.ability_cooldown > RULES.TIMER_EPSILON:
		Game.reject(game, command, GameEvent.RejectReason.ABILITY_COOLING_DOWN)
		return false
	return true


static func _cast_done(game: GameState, cooldown: float) -> void:
	game.hero.ability_cooldown = cooldown
	var event := GameEvent.of(GameEvent.Kind.ABILITY_USED)
	event.tower_id = game.hero.id
	event.foe_id = -1
	event.x = game.hero.x
	event.y = game.hero.y
	game.events.append(event)


## Hearty Helping: the nearest towers in reach shoot faster for a while.
static func _help(game: GameState, command: Command, helping: Dictionary) -> void:
	if not _ready_to_cast(game, command):
		return
	var here := Vector2(game.hero.x, game.hero.y)
	var near: Array[Tower] = []
	for tower in game.towers:
		var at := game.map.socket_centre(Vector2i(tower.col, tower.row))
		if here.distance_to(at) <= float(helping.radius):
			near.append(tower)
	if near.is_empty():
		return Game.reject(game, command, GameEvent.RejectReason.NO_TARGET)
	near.sort_custom(
		func(a: Tower, b: Tower) -> bool:
			var gap_a := here.distance_to(game.map.socket_centre(Vector2i(a.col, a.row)))
			var gap_b := here.distance_to(game.map.socket_centre(Vector2i(b.col, b.row)))
			return gap_a < gap_b or (gap_a == gap_b and a.id < b.id)
	)
	for i in mini(int(helping.towers), near.size()):
		game.reclaim.fed[near[i].id] = float(helping.seconds)
	_cast_done(game, float(helping.cooldown))


## Lantern Flare: magic damage around the Scribe; flying foes there are pinned.
static func _flare(game: GameState, command: Command, flare: Dictionary) -> void:
	if not _ready_to_cast(game, command):
		return
	var hero := game.hero
	var hit: Array[Foe] = []
	for foe in game.foes:
		if foe.alive and _gap(hero, foe) <= float(flare.radius) + foe.radius:
			hit.append(foe)
	if hit.is_empty():
		return Game.reject(game, command, GameEvent.RejectReason.NO_TARGET)
	for foe in hit:
		Damage.apply(game, foe, float(flare.damage) * hero.power, Damage.Kind.MAGIC)
		if foe.flying:
			foe.freeze_timer = maxf(foe.freeze_timer, float(flare.pin))
	_cast_done(game, float(flare.cooldown))


## A hero that fights from afar: a flying foe in range first, then the one nearest the end.
static func _shoot(game: GameState, hero: Hero, bolt: Dictionary) -> void:
	hero.cooldown = maxf(0.0, hero.cooldown - Game.TICK_SECONDS)
	if hero.cooldown > RULES.TIMER_EPSILON:
		return
	var best: Foe = null
	var best_left := INF
	for foe in game.foes:
		if not foe.alive or _gap(hero, foe) > float(bolt.range) + foe.radius:
			continue
		var routes := game.air_routes if foe.flying else game.routes
		var left := routes[foe.route].total - foe.distance
		if (
			best == null
			or (foe.flying and not best.flying)
			or (foe.flying == best.flying and left < best_left)
		):
			best = foe
			best_left = left
	if best == null:
		return
	hero.cooldown = hero.interval
	var event := GameEvent.of(GameEvent.Kind.HERO_SHOT)
	event.tower_id = hero.id
	event.foe_id = best.id
	event.x = best.x
	event.y = best.y
	game.events.append(event)
	Damage.apply(game, best, hero.damage, Damage.Kind.MAGIC)


## ACTIVATE_ABILITY naming the hero: Blade Whirl hurts every ground foe next to it (physical
## damage), then cools down. Nothing is spent and the cooldown does not start when it is refused.
static func whirl(game: GameState, command: Command) -> void:
	var hero := game.hero
	if not hero.alive:
		return Game.reject(game, command, GameEvent.RejectReason.HERO_FALLEN)
	if hero.ability_cooldown > RULES.TIMER_EPSILON:
		return Game.reject(game, command, GameEvent.RejectReason.ABILITY_COOLING_DOWN)
	var whirl: Dictionary = HEROES.DEFS[hero.type].blade_whirl
	var reach: float = float(whirl.radius) + hero.radius
	# pick them all before the first blow, which can split a foe or remove one
	var hit: Array[Foe] = []
	for foe in game.foes:
		if foe.alive and not foe.flying and _gap(hero, foe) <= reach + foe.radius:
			hit.append(foe)
	if hit.is_empty():
		return Game.reject(game, command, GameEvent.RejectReason.NO_TARGET)
	for foe in hit:
		Damage.apply(game, foe, float(whirl.damage) * hero.power, Damage.Kind.PHYSICAL)
	hero.ability_cooldown = float(whirl.cooldown)
	var event := GameEvent.of(GameEvent.Kind.ABILITY_USED)
	event.tower_id = hero.id
	event.foe_id = -1
	event.x = hero.x
	event.y = hero.y
	game.events.append(event)


## Rally Cry: whether a standing hero's aura is on, so callers skip their distance work otherwise.
static func rallying(game: GameState) -> bool:
	return game.hero != null and game.hero.alive


## Rally Cry: the share (`key` is `attack_speed` or `regen` in the hero's `rally_cry`) a friendly
## unit standing at `at` gets, 0.0 out of reach or without a standing hero. One hero, so it never
## adds to itself.
static func rally_share(game: GameState, at: Vector2, key: String) -> float:
	if not rallying(game):
		return 0.0
	var def: Dictionary = HEROES.DEFS[game.hero.type]
	if not def.has("rally_cry"):
		return 0.0
	var rally: Dictionary = def.rally_cry
	var dx := at.x - game.hero.x
	var dy := at.y - game.hero.y
	if dx * dx + dy * dy > float(rally.radius) * float(rally.radius):
		return 0.0
	return float(rally[key])


## Keeps `hero.cell` the cell the hero stands in while it walks a long straight leg.
static func _stand_in_cell(game: GameState, hero: Hero) -> void:
	var here := Vector2i(int(floor(hero.x)), int(floor(hero.y)))
	if game.hero_graph.is_open(here):
		hero.cell = here


## Walks the hero one tick along its path of waypoints, each reached at its cell's centre.
static func step(game: GameState) -> void:
	var hero := game.hero
	if hero == null or hero.path.is_empty():
		return
	var budget := hero.speed * Game.TICK_SECONDS
	while not hero.path.is_empty():
		var next := hero.path[0]
		var to_x := float(next.x) + HALF
		var to_y := float(next.y) + HALF
		var dx := to_x - hero.x
		var dy := to_y - hero.y
		# a leg along a row or a column keeps its exact length; any other is a straight line
		var gap := absf(dx) + absf(dy) if dx == 0.0 or dy == 0.0 else sqrt(dx * dx + dy * dy)
		if gap > budget:
			hero.x += (to_x - hero.x) * (budget / gap)
			hero.y += (to_y - hero.y) * (budget / gap)
			_stand_in_cell(game, hero)
			return
		budget -= gap
		hero.x = to_x
		hero.y = to_y
		hero.cell = next
		hero.path.remove_at(0)
	var event := GameEvent.of(GameEvent.Kind.HERO_ARRIVED)
	event.x = hero.x
	event.y = hero.y
	game.events.append(event)


## One tick of the hero's fighting, after the foes have walked: a fallen hero waits to return;
## a standing one takes the nearest free foe in reach and trades blows with it; a foe it broke off
## from keeps striking while the hero stays in its reach.
static func fight(game: GameState) -> void:
	var hero := game.hero
	if hero == null:
		return
	hero.ability_cooldown = maxf(0.0, hero.ability_cooldown - Game.TICK_SECONDS)
	if not hero.alive:
		_wait_to_return(game, hero)
		return
	var def: Dictionary = HEROES.DEFS[hero.type]
	if def.has("bolt"):
		_shoot(game, hero, def.bolt)
		return
	var struck_by := _chase(game, hero)
	if hero.hp <= 0.0:
		_fall(game, hero)
		return
	var held := Melee.held_foe(game, hero)
	if held == null:
		hero.foe_id = -1
		if hero.path.is_empty():
			held = _take_a_foe(game, hero)
	if held != null:
		Melee.strike(game, hero, held, 0.0)
		# a chaser taken back already struck this tick; holding it resets its cooldown
		if held.id != struck_by:
			_take_a_blow(hero, held)
		if not held.alive:
			Melee.release(held, hero)
	if hero.hp <= 0.0:
		_fall(game, hero)


static func _fall(game: GameState, hero: Hero) -> void:
	Melee.fall(hero, Melee.held_foe(game, hero), float(HEROES.DEFS[hero.type].respawn))
	hero.path = [] as Array[Vector2i]
	hero.chaser_id = -1
	game.events.append(GameEvent.of(GameEvent.Kind.HERO_FELL))


## Returns the id of the chaser that struck this tick, or -1.
static func _chase(game: GameState, hero: Hero) -> int:
	if hero.chaser_id == -1:
		return -1
	var chaser: Foe = null
	for foe in game.foes:
		if foe.id == hero.chaser_id and foe.alive and _in_reach(game, hero, foe):
			if foe.engaged_guard_id != -1:
				break
			chaser = foe
	if chaser == null:
		hero.chaser_id = -1
		return -1
	_take_a_blow(hero, chaser)
	return chaser.id


static func _take_a_blow(hero: Hero, foe: Foe) -> void:
	if Melee.foe_strikes(foe) and not Melee.blind_miss(foe):
		hero.hp -= Melee.blow(foe, float(hero.armor))


static func _take_a_foe(game: GameState, hero: Hero) -> Foe:
	var best: Foe = null
	var best_gap := INF
	for foe in game.foes:
		if not foe.alive or not foe.blockable or foe.flying or foe.engaged_guard_id != -1:
			continue
		if not _in_reach(game, hero, foe):
			continue
		var gap := _gap(hero, foe)
		if gap < best_gap or (gap == best_gap and foe.id < best.id):
			best = foe
			best_gap = gap
	if best == null:
		return null
	Melee.hold(hero, best)
	var event := GameEvent.of(GameEvent.Kind.HERO_ENGAGED)
	event.foe_id = best.id
	event.foe_type = best.type
	game.events.append(event)
	return best


static func _gap(hero: Hero, foe: Foe) -> float:
	var dx := foe.x - hero.x
	var dy := foe.y - hero.y
	return sqrt(dx * dx + dy * dy)


## Measured to the road band's edge like a tower's (#446): a foe walks the centre line, so the
## hero standing anywhere on the band reaches it. One line, easy to revert if the owner says no.
static func _in_reach(game: GameState, hero: Hero, foe: Foe) -> bool:
	return _gap(hero, foe) <= hero.radius + foe.radius + HEROES.REACH + game.map.reach_margin()


static func _wait_to_return(game: GameState, hero: Hero) -> void:
	if not Melee.wait_to_return(hero):
		return
	hero.cell = _home(game)
	hero.x = float(hero.cell.x) + HALF
	hero.y = float(hero.cell.y) + HALF
	game.events.append(GameEvent.of(GameEvent.Kind.HERO_ROSE))


## The last cell of the main road the hero can stand on: where the road meets the Heartstone.
static func _home(game: GameState) -> Vector2i:
	var road := game.map.path
	for index in range(road.size() - 1, -1, -1):
		if game.hero_graph.is_open(road[index]):
			return road[index]
	return road[road.size() - 1]
