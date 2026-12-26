## The Knight in the open valley: walks where the player sends them and fights on their own.
class_name StrongholdKnight
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")

## Where the Knight is, in cells.
var x: float = 0.0
var y: float = 0.0
var hp: float = 0.0
var max_hp: float = 0.0
## Seconds until they begin to heal after a blow.
var heal_wait: float = 0.0
## The points still to walk to, in order; empty when they stand.
var path: Array[Vector2] = []
## The way the player steers them, at most one long; zero when they do not.
var steering := Vector2.ZERO
## The foe they go after, or -1, and seconds until they look for the way to it again.
var target_id: int = -1
var look_wait: float = 0.0
## Whether the player sent them after a foe: then they go on from foe to foe. Without an order they
## only go for foes near their post, the place where the last one left them.
var ordered: bool = false
var post := Vector2.ZERO
## Seconds until the next blow, until Blade Whirl is ready, and until a fallen Knight is back.
var cooldown: float = 0.0
var whirl_wait: float = 0.0
var down_for: float = 0.0
## The foe the last blow was meant for, or -1.
var foe_id: int = -1


func alive() -> bool:
	return down_for <= 0.0


static func place(state: StrongholdState) -> void:
	state.knight = StrongholdKnight.new()
	_go_home(state.knight)
	grow(state)


static func _go_home(knight: StrongholdKnight) -> void:
	knight.x = RULES.KNIGHT_HOME.x
	knight.y = RULES.KNIGHT_HOME.y
	knight.post = RULES.KNIGHT_HOME


## A higher castle makes the Knight stronger, and whole again.
static func grow(state: StrongholdState) -> void:
	var more: float = RULES.KNIGHT.hp_per_castle_level * float(state.castle.level - 1)
	state.knight.max_hp = RULES.KNIGHT.hp * (1.0 + more)
	if state.knight.alive():
		state.knight.hp = state.knight.max_hp


## Sends the Knight to a point and off any foe. A point nobody can stand on is left alone.
static func order(state: StrongholdState, to: Vector2) -> void:
	if state.knight.alive():
		var found := FreeWalk.path(
			state.map, Vector2(state.knight.x, state.knight.y), to, state.solid
		)
		if not found.is_empty():
			state.knight.path = found
			state.knight.steering = Vector2.ZERO
			state.knight.target_id = -1


static func steer(state: StrongholdState, direction: Vector2) -> void:
	var knight := state.knight
	if direction == Vector2.ZERO:
		# letting go of a key stops the steering, not an order given since
		knight.steering = direction
	elif knight.alive():
		knight.steering = direction.limit_length(1.0)
		knight.path.clear()
		knight.target_id = -1


## Goes after a foe until it falls or the player gives another order.
static func attack(state: StrongholdState, foe_id: int) -> void:
	if state.knight.alive() and StrongholdFoes.find(state, foe_id) != null:
		state.knight.target_id = foe_id
		state.knight.ordered = true
		state.knight.steering = Vector2.ZERO
		state.knight.look_wait = 0.0


static func whirl(state: StrongholdState) -> void:
	var knight := state.knight
	if not knight.alive() or knight.whirl_wait > 0.0:
		return
	knight.whirl_wait = RULES.KNIGHT.whirl_wait
	_strike_round(state, RULES.KNIGHT.whirl_reach, RULES.KNIGHT.whirl_damage)
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.WHIRLED))


static func step(state: StrongholdState, delta: float) -> void:
	var knight := state.knight
	knight.whirl_wait = maxf(0.0, knight.whirl_wait - delta)
	if not knight.alive():
		knight.down_for -= delta
		if knight.alive():
			_go_home(knight)
			knight.hp = knight.max_hp
		return
	_chase(state, delta)
	_walk(state, delta)
	knight.cooldown = maxf(0.0, knight.cooldown - delta)
	if knight.cooldown <= 0.0:
		knight.foe_id = _strike_round(state, RULES.KNIGHT.reach, RULES.KNIGHT.damage)
		if knight.foe_id >= 0:
			knight.cooldown = RULES.KNIGHT.interval


static func hurt(state: StrongholdState, damage: float) -> void:
	var knight := state.knight
	knight.hp = maxf(0.0, knight.hp - damage)
	knight.heal_wait = RULES.HEAL_WAIT
	if knight.hp <= 0.0 and knight.alive():
		knight.down_for = RULES.KNIGHT.back_after
		knight.path.clear()
		knight.steering = Vector2.ZERO
		knight.target_id = -1
		knight.ordered = false
		knight.foe_id = -1
		state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.KNIGHT_FELL))


static func _walk(state: StrongholdState, delta: float) -> void:
	var knight := state.knight
	if knight.steering != Vector2.ZERO:
		var from := Vector2(knight.x, knight.y)
		FreeWalk.toward(
			state.map, knight, from + knight.steering, RULES.KNIGHT.speed * delta, state.solid
		)
	# one who goes after a foe plants their feet for a blow
	var plants: bool = knight.cooldown > RULES.KNIGHT.interval - RULES.KNIGHT.plants
	if knight.path.is_empty() or (plants and knight.target_id >= 0):
		return
	var goal := knight.path[0]
	var went := FreeWalk.toward(state.map, knight, goal, RULES.KNIGHT.speed * delta, state.solid)
	if went <= 0.0 or Vector2(knight.x, knight.y).distance_to(goal) < FreeWalk.ARRIVED:
		knight.path.pop_front()


## Keeps the way to the foe they go after. When it fell, and whenever they stand without an order,
## the next one near is the target.
static func _chase(state: StrongholdState, delta: float) -> void:
	var knight := state.knight
	var here := Vector2(knight.x, knight.y)
	var foe := StrongholdFoes.find(state, knight.target_id)
	if foe != null and not knight.ordered and not _near_post(knight, foe):
		foe = null
	if foe == null:
		if knight.target_id >= 0:
			knight.path.clear()
			knight.look_wait = 0.0
			knight.target_id = -1
		var walks := not knight.path.is_empty() or knight.steering != Vector2.ZERO
		if walks or knight.ordered:
			knight.post = here
		if not walks:
			foe = _next_foe(state)
		if foe == null:
			knight.ordered = false
			return
		knight.target_id = foe.id
	var there := Vector2(foe.x, foe.y)
	knight.look_wait -= delta
	if here.distance_to(there) < RULES.KNIGHT.stand_off + RULES.FOES[foe.type].radius:
		knight.path.clear()
		knight.look_wait = 0.0
	elif FreeWalk.sees(state.map, here, there, state.solid):
		knight.path.assign([there])
	elif knight.look_wait <= 0.0:
		knight.path = FreeWalk.path(state.map, here, there, state.solid)
		knight.look_wait = RULES.KNIGHT.look_again


static func _near_post(knight: StrongholdKnight, foe: StrongholdFoe) -> bool:
	return knight.post.distance_to(Vector2(foe.x, foe.y)) < RULES.KNIGHT.next_foe


## The nearest foe they can see among those within `next_foe` of their post, or null.
static func _next_foe(state: StrongholdState) -> StrongholdFoe:
	var here := Vector2(state.knight.x, state.knight.y)
	var best: StrongholdFoe = null
	var best_gap := INF
	for foe in state.foes:
		var at := Vector2(foe.x, foe.y)
		var gap := here.distance_to(at)
		if foe.hp <= 0.0 or gap >= best_gap:
			continue
		if not _near_post(state.knight, foe):
			continue
		if FreeWalk.sees(state.map, here, at, state.solid):
			best = foe
			best_gap = gap
	return best


## Strikes every foe within `reach` and returns the one to look at: the foe they go after, else
## the nearest; -1 for none.
static func _strike_round(state: StrongholdState, reach: float, damage: float) -> int:
	var more: float = RULES.KNIGHT.damage_per_castle_level * float(state.castle.level - 1)
	var nearest := -1
	var nearest_gap := INF
	for foe in state.foes:
		var gap := Vector2(foe.x - state.knight.x, foe.y - state.knight.y).length()
		if foe.hp <= 0.0 or gap >= reach + RULES.FOES[foe.type].radius:
			continue
		foe.hp -= damage * (1.0 + more)
		foe.angry_for = RULES.ANGRY_SECONDS
		if foe.id == state.knight.target_id:
			gap = -1.0
		if gap < nearest_gap:
			nearest = foe.id
			nearest_gap = gap
	return nearest
