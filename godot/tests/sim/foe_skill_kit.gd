## Shared setup for the tests of the foe skills' wind-up.
class_name FoeSkillKit
extends RefCounted

## In ticks at 30 a second: rest 60 (first 30), no random wait, wind-up 15, recover 6.
const DEF := {
	"rest": 2.0,
	"first_rest": 1.0,
	"wait_min": 0.0,
	"wait_max": 0.0,
	"first_wait_min": 0.0,
	"first_wait_max": 0.0,
	"windup": 0.5,
	"recover": 0.2,
	"hero_hold_cancels": true,
}


## A skill that does what the test tells it to, and keeps the ticks it acted on.
class Probe:
	extends FoeSkillUser
	var wanted := true
	var aimed := true
	var acted: Array = []
	## Runs when a foe acts.
	var on_act := Callable()

	func wants(_game: GameState, _foe: Foe) -> bool:
		return wanted

	func aim(_game: GameState, foe: Foe, skill: FoeSkill) -> bool:
		skill.spot_x = foe.x + 1.0
		skill.spot_y = foe.y
		return aimed

	func act(game: GameState, foe: Foe, _skill: FoeSkill) -> void:
		acted.append([foe.id, game.tick_count])
		if on_act.is_valid():
			on_act.call(game, foe)


var probe: Probe


static func game(seed: int = 3) -> GameState:
	return Game.create(seed, 16, 11)


static func caster(game: GameState, changes: Dictionary = {}) -> Foe:
	var foe := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	foe.distance = 1.0
	give(game, foe, changes)
	return foe


static func give(game: GameState, foe: Foe, changes: Dictionary = {}) -> void:
	FoeSkills.give(game, foe, &"test", DEF.merged(changes, true))


## Ticks the game and returns [tick, kind] for every wind-up event.
static func run(game: GameState, ticks: int) -> Array:
	var seen := []
	for i in ticks:
		var tick := game.tick_count
		Game.tick(game)
		for event in game.events:
			if event.kind >= GameEvent.Kind.FOE_WINDUP_STARTED:
				seen.append([tick, event.kind])
	return seen


static func started(tick: int) -> Array:
	return [tick, GameEvent.Kind.FOE_WINDUP_STARTED]


static func acted(tick: int) -> Array:
	return [tick, GameEvent.Kind.FOE_SKILL_ACTED]


static func cancelled(tick: int) -> Array:
	return [tick, GameEvent.Kind.FOE_WINDUP_CANCELLED]
