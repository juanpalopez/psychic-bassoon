## The Knight in the open valley: walks where the player sends them and fights on their own.
class_name StrongholdKnight
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")

## Where the Knight is, in cells.
var x: float = 0.0
var y: float = 0.0
var hp: float = 0.0
var max_hp: float = 0.0
## The points still to walk to, in order; empty when they stand.
var path: Array[Vector2] = []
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
	state.knight.x = RULES.KNIGHT_HOME.x
	state.knight.y = RULES.KNIGHT_HOME.y
	grow(state)


## A higher castle makes the Knight stronger, and whole again.
static func grow(state: StrongholdState) -> void:
	var more: float = RULES.KNIGHT.hp_per_castle_level * float(state.castle.level - 1)
	state.knight.max_hp = RULES.KNIGHT.hp * (1.0 + more)
	if state.knight.alive():
		state.knight.hp = state.knight.max_hp


## Sends the Knight to a point. A point nobody can stand on is left alone.
static func order(state: StrongholdState, to: Vector2) -> void:
	if state.knight.alive():
		var found := FreeWalk.path(state.map, Vector2(state.knight.x, state.knight.y), to)
		if not found.is_empty():
			state.knight.path = found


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
			knight.x = RULES.KNIGHT_HOME.x
			knight.y = RULES.KNIGHT_HOME.y
			knight.hp = knight.max_hp
		return
	_walk(state, delta)
	knight.cooldown = maxf(0.0, knight.cooldown - delta)
	if knight.cooldown <= 0.0:
		knight.foe_id = _strike_round(state, RULES.KNIGHT.reach, RULES.KNIGHT.damage)
		if knight.foe_id >= 0:
			knight.cooldown = RULES.KNIGHT.interval
	if state.phase == StrongholdState.Phase.DAY:
		knight.hp = minf(knight.max_hp, knight.hp + RULES.KNIGHT.mends * delta)


static func hurt(state: StrongholdState, damage: float) -> void:
	var knight := state.knight
	knight.hp = maxf(0.0, knight.hp - damage)
	if knight.hp <= 0.0 and knight.alive():
		knight.down_for = RULES.KNIGHT.back_after
		knight.path.clear()
		knight.foe_id = -1
		state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.KNIGHT_FELL))


static func _walk(state: StrongholdState, delta: float) -> void:
	var knight := state.knight
	if knight.path.is_empty():
		return
	var goal := knight.path[0]
	var went := FreeWalk.toward(state.map, knight, goal, RULES.KNIGHT.speed * delta)
	if went <= 0.0 or Vector2(knight.x, knight.y).distance_to(goal) < FreeWalk.ARRIVED:
		knight.path.pop_front()


## Strikes every foe within `reach` and returns the nearest one's id, or -1.
static func _strike_round(state: StrongholdState, reach: float, damage: float) -> int:
	var more: float = RULES.KNIGHT.damage_per_castle_level * float(state.castle.level - 1)
	var nearest := -1
	var nearest_gap := INF
	for foe in state.foes:
		var gap := Vector2(foe.x - state.knight.x, foe.y - state.knight.y).length()
		if foe.hp <= 0.0 or gap >= reach + RULES.FOES[foe.type].radius:
			continue
		foe.hp -= damage * (1.0 + more)
		if gap < nearest_gap:
			nearest = foe.id
			nearest_gap = gap
	return nearest
