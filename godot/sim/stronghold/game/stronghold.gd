## The redesign's entry point: create a game from a seed, submit commands, run ticks. The same seed
## and commands always play the same game.
class_name Stronghold
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
const TICK_SECONDS := Game.TICK_SECONDS


static func create(seed: int) -> StrongholdState:
	var state := StrongholdState.new()
	state.seed = seed
	state.map = StrongholdMap.valley()
	state.rng = Rng.derive(seed, Streams.STRONGHOLD)
	state.buttons = RULES.START_BUTTONS
	state.clock = RULES.FIRST_DAY_SECONDS
	StrongholdBuildings.place_castle(state)
	StrongholdBuildings.refresh_ways(state)
	StrongholdKnight.place(state)
	StrongholdDays.plan_raid(state)
	return state


## Queues a command for the next tick. Does not change the game itself.
static func submit(state: StrongholdState, command: StrongholdCommand) -> void:
	state.pending.append(command)


## Carries out the waiting commands now, in order. A tick begins with it; a paused game calls it,
## so that what the player builds shows at once. The game plays on the same either way.
static func settle(state: StrongholdState) -> void:
	var commands := state.pending
	state.pending = []
	if state.outcome != StrongholdState.Outcome.PLAYING:
		return
	for command in commands:
		if command.kind == StrongholdCommand.Kind.MOVE:
			# round what went up a moment ago, also when both orders came in the same tick
			StrongholdBuildings.refresh_ways(state)
		_apply(state, command)
	StrongholdBuildings.refresh_ways(state)


## Runs one fixed tick: the commands first, in order, then the valley.
static func tick(state: StrongholdState) -> void:
	state.events = []
	settle(state)
	if state.outcome != StrongholdState.Outcome.PLAYING:
		return
	StrongholdDays.step(state, TICK_SECONDS)
	StrongholdKnight.step(state, TICK_SECONDS)
	StrongholdGuards.step(state, TICK_SECONDS)
	StrongholdFoes.step(state, TICK_SECONDS)
	StrongholdShooters.step(state, TICK_SECONDS)
	StrongholdMess.step(state, TICK_SECONDS)
	StrongholdHeal.step(state, TICK_SECONDS)
	StrongholdFoes.clear_fallen(state)
	state.tick_count += 1


static func _apply(state: StrongholdState, command: StrongholdCommand) -> void:
	match command.kind:
		StrongholdCommand.Kind.PLACE:
			StrongholdBuildings.place_new(state, command.type, command.cell)
		StrongholdCommand.Kind.UPGRADE:
			StrongholdBuildings.upgrade(state, command.building_id)
		StrongholdCommand.Kind.REMOVE:
			StrongholdBuildings.remove(state, command.building_id)
		StrongholdCommand.Kind.START_NIGHT:
			StrongholdDays.start_night(state)
		StrongholdCommand.Kind.MOVE:
			StrongholdKnight.order(state, command.to)
		StrongholdCommand.Kind.WHIRL:
			StrongholdKnight.whirl(state)
		StrongholdCommand.Kind.STEER:
			StrongholdKnight.steer(state, command.to)
		StrongholdCommand.Kind.ATTACK:
			StrongholdKnight.attack(state, command.foe_id)
