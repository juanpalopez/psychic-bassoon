## Winning back the valley (prototype): the ink on the tower sites, the heroes that clear it, the
## ambushes in it and the clock that sends the waves. It uses no random numbers.
class_name Reclaim
extends RefCounted

const RULES := preload("res://content/reclaim.gd")
const HEROES := preload("res://content/heroes.gd")
const GAME_RULES := preload("res://content/game_rules.gd")
const AMBUSH_FOE := "scrapGoblin"
## Cells between two goblins of an ambush, and how finely a route is searched.
const AMBUSH_GAP := 0.7
const ROUTE_STEP := 0.5


## Turns a new game into one that is won back; `changes` replaces single rules (balance runs).
static func begin(game: GameState, changes: Dictionary = {}) -> void:
	var state := ReclaimState.new()
	state.rules = RULES.RULES.duplicate(true)
	state.rules.merge(changes, true)
	game.reclaim = state
	for type: String in state.rules.heroes:
		Heroes.place(game, type)
		var home := _spread(game, state.heroes.size())
		game.hero.cell = home
		game.hero.x = float(home.x) + 0.5
		game.hero.y = float(home.y) + 0.5
		state.heroes.append(game.hero)
	game.hero = state.heroes[0]
	var left := {}
	for anchor in game.map.sockets:
		left[anchor] = _road_left(game, anchor)
	state.ranked = game.map.sockets.duplicate()
	state.ranked.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return (
				left[a] < left[b] or (left[a] == left[b] and (a.y * 1000 + a.x < b.y * 1000 + b.x))
			)
	)
	var waves: Array = state.rules.group_waves
	var open: int = state.rules.open_sites
	var under := maxi(0, state.ranked.size() - open)
	for i in under:
		var anchor := state.ranked[open + i]
		state.inked.append(anchor)
		state.opens_at[anchor] = waves[mini(waves.size() - 1, i * waves.size() / under)]


## The hero a command names; id 0 is the first hero.
static func hero_of(game: GameState, id: int) -> Hero:
	if game.reclaim != null:
		for hero in game.reclaim.heroes:
			if hero.id == id:
				return hero
	return game.hero if id == 0 or (game.hero != null and game.hero.id == id) else null


## Runs `act` (a Callable of the game) once for each hero, with `game.hero` set to it.
static func each_hero(game: GameState, act: Callable) -> void:
	if game.reclaim == null:
		act.call(game)
		return
	var first := game.hero
	for hero in game.reclaim.heroes:
		game.hero = hero
		act.call(game)
	game.hero = first


## The part of a tick before the foes move: clearing, healing and the clock.
static func step(game: GameState) -> void:
	var state := game.reclaim
	if state == null:
		return
	_clear_sites(game, state)
	_heal(game, state)
	for id: int in state.fed.keys():
		state.fed[id] -= Game.TICK_SECONDS
		if state.fed[id] <= 0.0:
			state.fed.erase(id)
	_run_clock(game, state)


## Attack speed Hearty Helping gives a tower, as a share.
static func fed_share(game: GameState, tower: Tower) -> float:
	if game.reclaim == null or not game.reclaim.fed.has(tower.id):
		return 0.0
	return float(HEROES.DEFS["campCook"].hearty_helping.attack_speed)


## How much of its normal health a foe spawns with: the ink left on the valley feeds the foes.
static func foe_health(game: GameState) -> float:
	if game.reclaim == null:
		return 1.0
	var rules := game.reclaim.rules
	return float(rules.foe_health) + float(rules.ink_feeds) * float(game.reclaim.inked.size())


## What the player gets for calling the next wave now.
static func early_bonus(game: GameState) -> int:
	var state := game.reclaim
	return int(floor(maxf(0.0, state.next_wave_in) * float(state.rules.early_per_second)))


## A wave was launched, by the player or the clock: the heroes grow and the ink may come back.
static func on_wave(game: GameState) -> void:
	var state := game.reclaim
	state.next_wave_in = -1.0
	var power := 1.0 + float(state.rules.growth) * float(game.wave - 1)
	for hero in state.heroes:
		var def: Dictionary = HEROES.DEFS[hero.type]
		var hp := float(def.hp) * power
		if hero.alive:
			hero.hp += hp - hero.max_hp
		hero.max_hp = hp
		hero.damage = float(def.damage) * power
		hero.power = power
	var every: int = state.rules.retake_every
	var since: int = game.wave - int(state.rules.retake_from)
	if every > 0 and since >= 0 and since % every == 0:
		_retake(game, state)


## The ink takes the empty site furthest from the Heartstone that no hero stands beside.
static func _retake(game: GameState, state: ReclaimState) -> void:
	for i in range(state.ranked.size() - 1, int(state.rules.open_sites) - 1, -1):
		var anchor := state.ranked[i]
		if state.is_inked(anchor) or _has_tower(game, anchor):
			continue
		if _clearer(game, state, anchor) != null:
			continue
		state.inked.append(anchor)
		state.opens_at[anchor] = 0
		state.progress.erase(anchor)
		state.ambushed.erase(anchor)
		game.events.append(_site_event(game, GameEvent.Kind.SITE_INKED, anchor))
		return


static func _has_tower(game: GameState, anchor: Vector2i) -> bool:
	for tower in game.towers:
		if tower.col == anchor.x and tower.row == anchor.y:
			return true
	return false


static func _clear_sites(game: GameState, state: ReclaimState) -> void:
	state.clearing.clear()
	for anchor: Vector2i in state.inked.duplicate():
		if not state.can_clear(anchor, game.wave) or _clearer(game, state, anchor) == null:
			continue
		state.clearing.append(anchor)
		state.progress[anchor] = float(state.progress.get(anchor, 0.0)) + Game.TICK_SECONDS
		if state.share(anchor) >= 0.5 and not state.ambushed.has(anchor):
			state.ambushed[anchor] = true
			_ambush(game, state, anchor)
		if state.share(anchor) >= 1.0:
			state.inked.erase(anchor)
			state.progress.erase(anchor)
			state.clearing.erase(anchor)
			game.buttons += int(state.rules.clear_buttons)
			game.events.append(_site_event(game, GameEvent.Kind.SITE_CLEARED, anchor))


## A hero that stands still beside the site and holds no foe, or null.
static func _clearer(game: GameState, state: ReclaimState, anchor: Vector2i) -> Hero:
	var centre := game.map.socket_centre(anchor)
	for hero in state.heroes:
		if not hero.alive or not hero.path.is_empty() or hero.foe_id != -1:
			continue
		if centre.distance_to(Vector2(hero.x, hero.y)) <= float(state.rules.clear_reach):
			return hero
	return null


## Goblins come out on the road nearest the site and make for the Heartstone.
static func _ambush(game: GameState, state: ReclaimState, anchor: Vector2i) -> void:
	var count := int(state.rules.ambush_base) + game.wave / int(state.rules.ambush_per)
	var spot := _nearest_on_road(game, anchor)
	var route: Route = game.routes[spot.route]
	for i in count:
		var foe := FoeSpawner.spawn(game, AMBUSH_FOE, maxi(1, game.wave), spot.route)
		foe.distance = maxf(0.0, spot.along - AMBUSH_GAP * float(i))
		var at := route.position_at(foe.distance)
		foe.x = at.x
		foe.y = at.y
	game.events.append(_site_event(game, GameEvent.Kind.AMBUSH, anchor))


static func _heal(game: GameState, state: ReclaimState) -> void:
	for cook in state.heroes:
		var def: Dictionary = HEROES.DEFS[cook.type]
		if not cook.alive or not def.has("rations"):
			continue
		var share := float(def.rations.heal) * Game.TICK_SECONDS
		var reach := float(def.rations.radius)
		for hero in state.heroes:
			if hero.alive and Vector2(hero.x - cook.x, hero.y - cook.y).length() <= reach:
				hero.hp = minf(hero.max_hp, hero.hp + hero.max_hp * share)
		for guard in game.guards:
			var at := Barracks.post_point(game, guard)
			if guard.alive and Vector2(at.x - cook.x, at.y - cook.y).length() <= reach:
				guard.hp = minf(guard.max_hp, guard.hp + guard.max_hp * share)


static func _run_clock(game: GameState, state: ReclaimState) -> void:
	var clock := float(state.rules.clock)
	if clock <= 0.0 or game.wave < 1 or game.wave >= GAME_RULES.WIN_WAVE:
		return
	if not game.spawners.is_empty():
		return
	if state.next_wave_in < 0.0:
		state.next_wave_in = clock
	state.next_wave_in -= Game.TICK_SECONDS
	if state.next_wave_in <= 0.0:
		Game.begin_wave(game, 0)


static func _site_event(game: GameState, kind: GameEvent.Kind, anchor: Vector2i) -> GameEvent:
	var event := GameEvent.of(kind)
	var centre := game.map.socket_centre(anchor)
	event.x = centre.x
	event.y = centre.y
	return event


## Road left to the Heartstone from the point of the road nearest the site.
static func _road_left(game: GameState, anchor: Vector2i) -> float:
	var spot := _nearest_on_road(game, anchor)
	return game.routes[spot.route].total - float(spot.along)


static func _nearest_on_road(game: GameState, anchor: Vector2i) -> Dictionary:
	var centre := game.map.socket_centre(anchor)
	var best := {"route": 0, "along": 0.0}
	var best_gap := INF
	for index in game.routes.size():
		var route := game.routes[index]
		var along := 0.0
		while along < route.total:
			var at := route.position_at(along)
			var gap := centre.distance_squared_to(Vector2(at.x, at.y))
			if gap < best_gap:
				best_gap = gap
				best = {"route": index, "along": along}
			along += ROUTE_STEP
	return best


## Where the `index`th hero starts: open ground near the Heartstone, a cell or two apart.
static func _spread(game: GameState, index: int) -> Vector2i:
	var home := game.hero.cell
	if index == 0:
		return home
	var found := 0
	for ring in range(2, 6):
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				var cell := home + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) != ring or (dx + dy) % 2 != 0:
					continue
				if (
					game.hero_graph.is_open(cell)
					and not game.hero_graph.walk(home, cell).is_empty()
				):
					found += 1
					if found == index:
						return cell
	return home
