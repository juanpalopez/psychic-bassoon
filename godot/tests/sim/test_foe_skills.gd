## The wind-up that foe skills share: rest, wait, wind up, act, recover. No foe has a skill yet,
## so these tests give one a test skill with round numbers.
extends GutTest

const FOE_SKILLS := preload("res://content/foe_skills.gd")
const HEROES := preload("res://content/heroes.gd")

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


func before_each() -> void:
	probe = Probe.new()


func _game(seed: int = 3) -> GameState:
	var game := Game.create(seed, 16, 11)
	game.skill_users[&"probe"] = probe
	return game


func _caster(game: GameState, changes: Dictionary = {}) -> Foe:
	var foe := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	foe.distance = 1.0
	FoeSkills.give(game, foe, &"probe", DEF.merged(changes, true))
	return foe


## Ticks the game and returns [tick, kind] for every wind-up event.
func _run(game: GameState, ticks: int) -> Array:
	var seen := []
	for i in ticks:
		var tick := game.tick_count
		Game.tick(game)
		for event in game.events:
			if event.kind >= GameEvent.Kind.FOE_WINDUP_STARTED:
				seen.append([tick, event.kind])
	return seen


func _started(tick: int) -> Array:
	return [tick, GameEvent.Kind.FOE_WINDUP_STARTED]


func _acted(tick: int) -> Array:
	return [tick, GameEvent.Kind.FOE_SKILL_ACTED]


func _cancelled(tick: int) -> Array:
	return [tick, GameEvent.Kind.FOE_WINDUP_CANCELLED]


func test_no_foe_has_a_skill_yet() -> void:
	assert_eq(FOE_SKILLS.DEFS.size(), 0)
	var game := Game.create(3, 16, 11)
	assert_null(FoeSpawner.spawn(game, "inkShaman", 1, 0).skill)
	assert_eq(game.skill_users.size(), 0)
	assert_false(GameTestKit.snapshot(game).has("skills"))


func test_the_first_cycle_and_the_next_one_keep_their_times() -> void:
	var game := _game()
	_caster(game)
	# first rest 30 ticks, wind-up 15; then recover 6, rest 60 and wind-up 15
	assert_eq(_run(game, 126), [_started(29), _acted(44), _started(110), _acted(125)])


func test_the_events_name_the_foe_and_the_spot() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 30)
	var event: GameEvent = game.events[-1]
	assert_eq([event.foe_id, event.foe_type], [foe.id, "corrugatedOrc"])
	assert_eq([event.x, event.y], [foe.skill.spot_x, foe.skill.spot_y])


func test_a_foe_does_not_walk_while_it_winds_up_and_recovers() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 30)
	var stood := foe.distance
	_run(game, 21)
	assert_eq(foe.distance, stood)
	_run(game, 1)
	assert_gt(foe.distance, stood)


func test_it_asks_again_when_it_has_no_reason_or_no_spot() -> void:
	var game := _game()
	_caster(game)
	probe.wanted = false
	assert_eq(_run(game, 100), [])
	probe.wanted = true
	probe.aimed = false
	assert_eq(_run(game, 100), [])
	probe.aimed = true
	assert_eq(_run(game, 2)[0][1], GameEvent.Kind.FOE_WINDUP_STARTED)


func test_death_cancels_a_wind_up() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 35)
	foe.alive = false
	assert_eq(_run(game, 30), [_cancelled(35)])
	assert_eq(probe.acted, [])


func test_a_foe_that_dies_in_its_acting_tick_does_not_act() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 44)
	foe.alive = false
	assert_eq(_run(game, 1), [_cancelled(44)])
	assert_eq(probe.acted, [])


## The tick itself does the killing here, so this pins that skills run after all damage.
func test_a_foe_the_tick_itself_kills_in_its_acting_tick_does_not_act() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 44)
	Status.apply_bleed(foe, foe.hp * 100.0, 1.0)
	assert_eq(_run(game, 1), [_cancelled(44)])
	assert_eq(probe.acted, [])


func test_a_freeze_in_the_acting_tick_cancels_and_the_full_rest_follows() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 44)
	foe.freeze_timer = 1.0
	assert_eq(_run(game, 1), [_cancelled(44)])
	assert_eq(probe.acted, [])
	foe.freeze_timer = 0.0
	assert_eq(_run(game, 61), [_started(104)])


func test_a_freeze_stops_the_rest_and_the_wait() -> void:
	for wait: float in [0.0, 1.0]:
		var game := _game()
		var foe := _caster(game, {"first_wait_min": wait, "first_wait_max": wait})
		_run(game, 10 if wait == 0.0 else 40)
		var left := foe.skill.ticks_left
		foe.freeze_timer = 2.0
		_run(game, 30)
		assert_eq(foe.skill.ticks_left, left, "wait %s" % wait)


func test_a_guard_hold_does_not_cancel() -> void:
	var game := _game()
	var foe := _caster(game)
	_run(game, 30)
	foe.engaged_guard_id = 9999
	for i in 15:
		FoeSkills.step(game)
	assert_eq(probe.acted.size(), 1)


func test_a_held_foe_does_not_start_a_wind_up() -> void:
	var game := _game()
	var foe := _caster(game)
	foe.engaged_guard_id = 9999
	for i in 60:
		FoeSkills.step(game)
	assert_eq(foe.skill.phase, FoeSkill.Phase.WAIT)
	foe.engaged_guard_id = -1
	FoeSkills.step(game)
	assert_eq(foe.skill.phase, FoeSkill.Phase.WINDUP)


func test_a_hero_hold_cancels_only_when_the_skill_says_so() -> void:
	for cancels: bool in [true, false]:
		probe = Probe.new()
		var game := _game()
		Heroes.place(game, HEROES.START_HERO)
		var foe := _caster(game, {"hero_hold_cancels": cancels})
		for i in 30:
			FoeSkills.step(game)
		assert_eq(foe.skill.phase, FoeSkill.Phase.WINDUP)
		foe.engaged_guard_id = game.hero.id
		for i in 15:
			FoeSkills.step(game)
		assert_eq(probe.acted.size(), 0 if cancels else 1, "cancels %s" % cancels)


func test_zero_length_phases_fall_through() -> void:
	var game := _game()
	var foe := _caster(game, {"windup": 0.0, "recover": 0.0})
	assert_eq(_run(game, 30), [_started(29), _acted(29)])
	assert_eq(foe.skill.phase, FoeSkill.Phase.REST)


func test_two_foes_that_act_in_the_same_tick_act_in_list_order() -> void:
	var game := _game()
	var first := _caster(game)
	var second := _caster(game)
	_run(game, 45)
	assert_eq(probe.acted, [[first.id, 44], [second.id, 44]])


func test_a_foe_killed_by_an_earlier_act_of_the_same_tick_does_not_act() -> void:
	var game := _game()
	var first := _caster(game)
	var second := _caster(game)
	probe.on_act = func(_game_state: GameState, _foe: Foe) -> void: second.alive = false
	var seen := _run(game, 45)
	assert_eq(probe.acted, [[first.id, 44]])
	assert_eq(seen.slice(2), [_acted(44), _cancelled(44)])


func _waits(game: GameState, foes: int) -> Array:
	var changes := {"first_wait_min": 0.5, "first_wait_max": 3.0}
	var casters: Array[Foe] = []
	for i in foes:
		casters.append(_caster(game, changes))
	for i in 30:
		FoeSkills.step(game)
	return casters.map(func(foe: Foe) -> int: return foe.skill.ticks_left)


func test_each_foe_draws_its_waits_from_its_own_stream() -> void:
	var alone := _waits(_game(), 1)
	var both := _waits(_game(), 2)
	assert_eq(both[0], alone[0], "a second foe does not shift the first one's draw")
	assert_ne(both[0], both[1])
	for wait: int in both:
		assert_between(wait, 15, 90)
	var game := _game()
	var waves := game.rng.state
	var routes := game.route_rng.state
	_waits(game, 2)
	assert_eq([game.rng.state, game.route_rng.state], [waves, routes])


func _random_run(batch: int) -> Array:
	probe = Probe.new()
	var game := _game()
	var changes := {"wait_min": 0.5, "wait_max": 3.0, "first_wait_min": 0.3, "first_wait_max": 1.2}
	_caster(game, changes)
	_caster(game, changes)
	var seen := []
	for i in 300 / batch:
		seen.append_array(_run(game, batch))
	return [seen, GameTestKit.snapshot(game)]


func test_the_same_seed_replays_the_same_at_any_game_speed() -> void:
	var normal := _random_run(1)
	assert_gt(normal[0].size(), 4)
	assert_true(normal[1].has("skills"))
	assert_eq(_random_run(3), normal)
