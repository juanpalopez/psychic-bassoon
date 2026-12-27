## The guards of every standing Guard Tent: they hold the ground round it and come back after a
## while when they fall.
class_name StrongholdGuards
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
## Where they stand round the middle of their tent, in cells.
const POSTS: Array[Vector2] = [Vector2(-1.1, 1.5), Vector2(0.0, 1.7), Vector2(1.1, 1.5)]


static func step(state: StrongholdState, delta: float) -> void:
	_muster(state)
	for guard in state.guards:
		if not guard.alive():
			guard.down_for -= delta
			if guard.alive():
				_stand_up(guard)
			continue
		guard.cooldown = maxf(0.0, guard.cooldown - delta)
		if (state.tick_count + guard.id) % RULES.LOOK_TICKS == 0:
			guard.foe_id = _pick(state, guard)
		_act(state, guard, delta)


static func hurt(guard: StrongholdGuard, damage: float) -> void:
	guard.hp = maxf(0.0, guard.hp - damage)
	guard.heal_wait = RULES.HEAL_WAIT
	if guard.hp <= 0.0 and guard.alive():
		guard.down_for = RULES.GUARD.back_after
		guard.foe_id = -1


## Every standing tent has its guards at its own level; those of a fallen or removed one go.
static func _muster(state: StrongholdState) -> void:
	if state.mustered_for == state.ways_found:
		return
	state.mustered_for = state.ways_found
	var before: Dictionary[int, Array] = {}
	for guard in state.guards:
		if not before.has(guard.tent_id):
			before[guard.tent_id] = []
		before[guard.tent_id].append(guard)
	state.guards.clear()
	for tent in state.sites:
		if tent.type != &"guardTent" or not tent.standing:
			continue
		var most: float = RULES.GUARD.hp[tent.level - 1]
		for i in POSTS.size():
			var guard: StrongholdGuard = null
			if before.has(tent.id):
				guard = before[tent.id][i]
			else:
				guard = StrongholdGuard.new()
				guard.id = state.next_id
				state.next_id += 1
				guard.tent_id = tent.id
				guard.max_hp = most
				guard.post = _post(state, tent, POSTS[i])
				_stand_up(guard)
			# something may have gone up on the old post since
			guard.post = _post(state, tent, POSTS[i])
			guard.hp += most - guard.max_hp if guard.alive() else 0.0
			guard.max_hp = most
			state.guards.append(guard)


## A post in front of the tent, on another side of it where the ground there is closed, or in its
## middle when it is shut in.
static func _post(state: StrongholdState, tent: StrongholdBuilding, beside: Vector2) -> Vector2:
	var middle := Vector2(tent.x, tent.y)
	for turn: Vector2 in [beside, -beside, beside.orthogonal(), -beside.orthogonal()]:
		var cell := FreeWalk.cell_of(middle + turn)
		if state.map.is_open(cell) and not state.solid.has(state.map.index(cell)):
			return middle + turn
	return middle


static func _stand_up(guard: StrongholdGuard) -> void:
	guard.x = guard.post.x
	guard.y = guard.post.y
	guard.hp = guard.max_hp


## The foe nearest to the guard among those near its post that it can see.
static func _pick(state: StrongholdState, guard: StrongholdGuard) -> int:
	var here := Vector2(guard.x, guard.y)
	var best: StrongholdFoe = null
	var best_gap := INF
	for foe in state.foes:
		var at := Vector2(foe.x, foe.y)
		var gap := here.distance_to(at)
		if foe.hp <= 0.0 or gap >= best_gap or guard.post.distance_to(at) > RULES.GUARD.sight:
			continue
		if FreeWalk.sees(state.map, here, at, state.solid):
			best = foe
			best_gap = gap
	return best.id if best != null else -1


static func _act(state: StrongholdState, guard: StrongholdGuard, delta: float) -> void:
	var goal := guard.post
	var foe := StrongholdFoes.find(state, guard.foe_id)
	if foe != null:
		goal = Vector2(foe.x, foe.y)
		var reach: float = RULES.GUARD.reach + RULES.FOES[foe.type].radius
		if goal.distance_to(Vector2(guard.x, guard.y)) < reach:
			if guard.cooldown <= 0.0:
				var tent := StrongholdBuildings.find(state, guard.tent_id)
				guard.cooldown = RULES.GUARD.interval
				foe.hp -= RULES.GUARD.damage[tent.level - 1]
			return
	FreeWalk.toward(state.map, guard, goal, RULES.GUARD.speed * delta, state.solid)
