## Foes: they walk down the ways to the castle or the nearest house, break the walls and buildings
## in their path and keep apart from each other. Some leave their way for a Knight that is near,
## all of them for one that struck them.
class_name StrongholdFoes
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
const NEXT_CELLS: Array[Vector2i] = [
	Vector2i(-1, -1),
	Vector2i(0, -1),
	Vector2i(1, -1),
	Vector2i(-1, 0),
	Vector2i(0, 0),
	Vector2i(1, 0),
	Vector2i(-1, 1),
	Vector2i(0, 1),
	Vector2i(1, 1),
]


static func spawn(state: StrongholdState, type: StringName, cell: Vector2i) -> StrongholdFoe:
	var numbers: Dictionary = RULES.FOES[type]
	var nights := float(maxi(0, state.night - 1))
	var foe := StrongholdFoe.new()
	foe.id = state.next_id
	state.next_id += 1
	foe.type = type
	foe.x = float(cell.x) + state.rng.next_float()
	foe.y = float(cell.y) + state.rng.next_float()
	foe.max_hp = numbers.hp * (1.0 + RULES.HP_PER_NIGHT * nights)
	foe.hp = foe.max_hp
	foe.damage = numbers.damage * (1.0 + RULES.DAMAGE_PER_NIGHT * nights)
	foe.side = state.rng.next_float() * 2.0 - 1.0
	state.foes.append(foe)
	return foe


## The living foe with this id, or null.
static func find(state: StrongholdState, id: int) -> StrongholdFoe:
	if id < 0:
		return null
	for foe in state.foes:
		if foe.id == id and foe.hp > 0.0:
			return foe
	return null


static func step(state: StrongholdState, delta: float) -> void:
	for foe in state.foes:
		# the Knight strikes first, and what fell to them strikes no more
		if foe.hp <= 0.0:
			continue
		foe.cooldown = maxf(0.0, foe.cooldown - delta)
		_tread(state, foe, delta)
		if foe.hp <= 0.0:
			continue
		foe.angry_for = maxf(0.0, foe.angry_for - delta)
		# looking costs more than walking, so each foe looks only now and then
		if (state.tick_count + foe.id) % RULES.LOOK_TICKS == 0:
			foe.chasing = _wants_knight(state, foe)
		if _strike_fighter(state, foe):
			continue
		var target: StrongholdBuilding = null
		if not foe.chasing:
			target = _building_in_reach(state, foe)
		if target == null:
			target = _walk(state, foe, delta)
		foe.striking = target != null
		if target != null:
			_strike(state, foe, target)
		if state.outcome != StrongholdState.Outcome.PLAYING:
			return
	_spread_crowd(state)


## Stakes hurt and hold back who stands on them, and wear off.
static func _tread(state: StrongholdState, foe: StrongholdFoe, delta: float) -> void:
	foe.slow_for = maxf(0.0, foe.slow_for - delta)
	var stakes: StrongholdBuilding = state.stakes.get(
		state.map.index(FreeWalk.cell_of(Vector2(foe.x, foe.y)))
	)
	if stakes != null and stakes.standing:
		var harm: float = RULES.BUILDINGS[stakes.type].pierces[stakes.level - 1] * delta
		foe.hp -= harm
		foe.slow_for = maxf(foe.slow_for, RULES.STAKES_HOLD)
		StrongholdBuildings.hurt(state, stakes, harm)


## Takes the fallen off the board; each drops its Buttons.
static func clear_fallen(state: StrongholdState) -> void:
	var alive: Array[StrongholdFoe] = []
	for foe in state.foes:
		if foe.hp > 0.0:
			alive.append(foe)
		else:
			var drops: int = RULES.FOES[foe.type].drops
			state.buttons += drops
			state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.FOE_DIED, foe.id, drops))
	state.foes = alive


static func _strike(state: StrongholdState, foe: StrongholdFoe, target: StrongholdBuilding) -> void:
	foe.strikes_at = Vector2(target.x, target.y)
	if foe.cooldown <= 0.0:
		foe.cooldown = RULES.FOES[foe.type].interval
		StrongholdBuildings.hurt(state, target, foe.damage)
		if target.type == &"wall":
			foe.hp -= RULES.BUILDINGS[&"wall"].thorns[target.level - 1]


## Whether it goes after the Knight: they are alive, near enough for its kind or struck it a moment
## ago, and nothing stands between.
static func _wants_knight(state: StrongholdState, foe: StrongholdFoe) -> bool:
	var knight := Vector2(state.knight.x, state.knight.y)
	var here := Vector2(foe.x, foe.y)
	var sight: float = RULES.ANGRY_SIGHT if foe.angry_for > 0.0 else RULES.FOES[foe.type].sight
	if not state.knight.alive() or here.distance_to(knight) > sight:
		return false
	return FreeWalk.sees(state.map, here, knight, state.prices)


## Whether the Knight or a guard stands in its reach; then it strikes them before anything else.
static func _strike_fighter(state: StrongholdState, foe: StrongholdFoe) -> bool:
	var here := Vector2(foe.x, foe.y)
	var reach: float = RULES.KNIGHT_GAP + RULES.FOES[foe.type].radius
	var at := Vector2(state.knight.x, state.knight.y)
	var struck: StrongholdGuard = null
	if not state.knight.alive() or here.distance_to(at) >= reach:
		for guard in state.guards:
			if guard.alive() and here.distance_to(Vector2(guard.x, guard.y)) < reach:
				struck = guard
				at = Vector2(guard.x, guard.y)
				break
		if struck == null:
			return false
	foe.striking = true
	foe.strikes_at = at
	if foe.cooldown <= 0.0:
		foe.cooldown = RULES.FOES[foe.type].interval
		if struck != null:
			StrongholdGuards.hurt(struck, foe.damage)
		else:
			StrongholdKnight.hurt(state, foe.damage)
	return true


## The nearest building it can strike from where it stands. Walls do not count: a foe strikes a
## wall only when its way leads through it.
static func _building_in_reach(state: StrongholdState, foe: StrongholdFoe) -> StrongholdBuilding:
	var best: StrongholdBuilding = null
	var best_gap := INF
	var radius: float = RULES.FOES[foe.type].radius
	for building in state.targets:
		if not building.standing:
			continue
		var gap := Vector2(building.x - foe.x, building.y - foe.y).length()
		if gap < RULES.BUILDINGS[building.type].reach + radius and gap < best_gap:
			best = building
			best_gap = gap
	return best


## One step along its way, or the building that stands in it.
static func _walk(state: StrongholdState, foe: StrongholdFoe, delta: float) -> StrongholdBuilding:
	var numbers: Dictionary = RULES.FOES[foe.type]
	var way := state.to_houses if numbers.raids else state.to_castle
	var here := FreeWalk.cell_of(Vector2(foe.x, foe.y))
	var next := way.next_cell(here)
	var block := _between(state, here, next)
	if block != null and not foe.chasing:
		return block
	var aside := Vector2(foe.side, foe.side) * RULES.WALK_SPREAD
	var goal := Vector2(next) + FreeWalk.CELL_MIDDLE + aside
	if foe.chasing:
		goal = _beside_knight(state, foe)
	var from := Vector2(foe.x, foe.y)
	var pace: float = numbers.speed * (RULES.SLOWED if foe.slow_for > 0.0 else 1.0)
	var went := FreeWalk.toward(state.map, foe, goal, pace * delta)
	# a foe walks beside the middle of its cells, so it can brush what stands next to its way
	block = _between(state, here, FreeWalk.cell_of(Vector2(foe.x, foe.y)))
	if block != null:
		foe.x = from.x
		foe.y = from.y
		return block
	foe.walked += went
	return null


## Each comes at the Knight a little from its own side, so that a swarm closes round them.
static func _beside_knight(state: StrongholdState, foe: StrongholdFoe) -> Vector2:
	var way := Vector2(state.knight.x - foe.x, state.knight.y - foe.y)
	var across := Vector2(-way.y, way.x) * RULES.SURROUND * foe.side
	return Vector2(state.knight.x, state.knight.y) + across


## The building that stops a step from one cell to the next, or null: what stands on that cell or,
## for a step past a corner, beside it. What a foe already stands in does not hold it.
static func _between(state: StrongholdState, from: Vector2i, to: Vector2i) -> StrongholdBuilding:
	var here: StrongholdBuilding = state.blocks.get(state.map.index(from))
	for cell: Vector2i in [to, Vector2i(to.x, from.y), Vector2i(from.x, to.y)]:
		var block: StrongholdBuilding = state.blocks.get(state.map.index(cell))
		if block != null and block != here:
			return block
	return null


## Pushes foes that stand in each other apart, but never into a building. Only foes of the same or
## the next cell can touch, so a swarm costs little more for each foe in it.
static func _spread_crowd(state: StrongholdState) -> void:
	var cells: Dictionary[Vector2i, Array] = {}
	for foe in state.foes:
		var cell := FreeWalk.cell_of(Vector2(foe.x, foe.y))
		for step: Vector2i in NEXT_CELLS:
			for other: StrongholdFoe in cells.get(cell + step, []):
				_part(state, foe, other)
		if not cells.has(cell):
			cells[cell] = []
		cells[cell].append(foe)


static func _part(state: StrongholdState, foe: StrongholdFoe, other: StrongholdFoe) -> void:
	var room: float = RULES.FOES[foe.type].radius + RULES.FOES[other.type].radius
	var away := Vector2(other.x - foe.x, other.y - foe.y)
	var gap := away.length()
	if gap >= room or gap <= 0.0:
		return
	var push := away / gap * (room - gap) * RULES.CROWD_PUSH
	_shove(state, foe, -push)
	_shove(state, other, push)


## A shoved foe stands exactly where it was checked to fit: adding the push to `x` and `y` again
## could round to the other side of a cell's edge and leave it stuck in a cliff.
static func _shove(state: StrongholdState, foe: StrongholdFoe, push: Vector2) -> void:
	var from := Vector2(foe.x, foe.y)
	var to := from + push
	var cell := FreeWalk.cell_of(to)
	if not state.map.is_open(cell):
		return
	if _between(state, FreeWalk.cell_of(from), cell) == null:
		foe.x = to.x
		foe.y = to.y
