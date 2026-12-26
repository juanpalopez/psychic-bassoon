## The wind-up that foe skills share: rest, wait, wind up, act, recover. No foe has a skill yet,
## so these tests give one a test skill with round numbers.
extends GutTest

const FOE_SKILLS := preload("res://content/foe_skills.gd")

var probe: FoeSkillKit.Probe


func before_each() -> void:
	_new_probe()


func after_each() -> void:
	FoeSkills.test_user = null


func _new_probe() -> void:
	probe = FoeSkillKit.Probe.new()
	FoeSkills.test_user = probe


func test_no_foe_has_a_skill_yet() -> void:
	assert_eq(FOE_SKILLS.DEFS.size(), 0)
	var game := Game.create(3, 16, 11)
	assert_null(FoeSpawner.spawn(game, "inkShaman", 1, 0).skill)
	assert_null(FoeSkills.user_for(&"inkThrow"))
	assert_false(GameTestKit.snapshot(game).has("skills"))


func test_the_first_cycle_and_the_next_one_keep_their_times() -> void:
	var game := FoeSkillKit.game()
	FoeSkillKit.caster(game)
	# first rest 30 ticks, wind-up 15; then recover 6, rest 60 and wind-up 15
	assert_eq(
		FoeSkillKit.run(game, 126),
		[
			FoeSkillKit.started(29),
			FoeSkillKit.acted(44),
			FoeSkillKit.started(110),
			FoeSkillKit.acted(125)
		]
	)


func test_the_events_name_the_foe_and_the_spot() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 30)
	var event: GameEvent = game.events[-1]
	assert_eq([event.foe_id, event.foe_type], [foe.id, "corrugatedOrc"])
	assert_eq([event.x, event.y], [foe.skill.spot_x, foe.skill.spot_y])


func test_a_foe_does_not_walk_while_it_winds_up_and_recovers() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 30)
	var stood := foe.distance
	FoeSkillKit.run(game, 21)
	assert_eq(foe.distance, stood)
	FoeSkillKit.run(game, 1)
	assert_gt(foe.distance, stood)


func test_it_asks_again_when_it_has_no_reason_or_no_spot() -> void:
	var game := FoeSkillKit.game()
	FoeSkillKit.caster(game)
	probe.wanted = false
	assert_eq(FoeSkillKit.run(game, 100), [])
	probe.wanted = true
	probe.aimed = false
	assert_eq(FoeSkillKit.run(game, 100), [])
	probe.aimed = true
	assert_eq(FoeSkillKit.run(game, 2)[0][1], GameEvent.Kind.FOE_WINDUP_STARTED)


func test_a_freeze_stops_the_rest_where_it_is() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 10)
	var left := foe.skill.ticks_left
	foe.freeze_timer = 2.0
	FoeSkillKit.run(game, 30)
	assert_eq([foe.skill.phase, foe.skill.ticks_left], [FoeSkill.Phase.REST, left])


## Frozen early in a wait of 30 ticks: the wait is dropped and, after the release, a whole new
## one is drawn.
func test_a_freeze_during_the_wait_draws_a_new_wait() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game, {"first_wait_min": 1.0, "first_wait_max": 1.0})
	assert_eq(FoeSkillKit.run(game, 40), [])
	assert_eq(foe.skill.phase, FoeSkill.Phase.WAIT)
	foe.freeze_timer = 3.5 * Game.TICK_SECONDS
	# frozen in ticks 40 to 42, released in 43, asks again in 44, then 30 ticks of wait
	assert_eq(FoeSkillKit.run(game, 35), [FoeSkillKit.started(74)])


func test_zero_length_phases_fall_through() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game, {"windup": 0.0, "recover": 0.0})
	assert_eq(FoeSkillKit.run(game, 30), [FoeSkillKit.started(29), FoeSkillKit.acted(29)])
	assert_eq(foe.skill.phase, FoeSkill.Phase.REST)


func test_two_foes_that_act_in_the_same_tick_act_in_list_order() -> void:
	var game := FoeSkillKit.game()
	var first := FoeSkillKit.caster(game)
	var second := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 45)
	assert_eq(probe.acted, [[first.id, 44], [second.id, 44]])


func _waits(game: GameState, foes: int) -> Array:
	var changes := {"first_wait_min": 0.5, "first_wait_max": 3.0}
	var casters: Array[Foe] = []
	for i in foes:
		casters.append(FoeSkillKit.caster(game, changes))
	for i in 30:
		FoeSkills.step(game)
	return casters.map(func(foe: Foe) -> int: return foe.skill.ticks_left)


func test_each_foe_draws_its_waits_from_its_own_stream() -> void:
	var alone := _waits(FoeSkillKit.game(), 1)
	var both := _waits(FoeSkillKit.game(), 2)
	assert_eq(both[0], alone[0], "a second foe does not shift the first one's draw")
	assert_ne(both[0], both[1])
	for wait: int in both:
		assert_between(wait, 15, 90)
	var game := FoeSkillKit.game()
	var waves := game.rng.state
	var routes := game.route_rng.state
	_waits(game, 2)
	assert_eq([game.rng.state, game.route_rng.state], [waves, routes])


func _random_run(batch: int) -> Array:
	_new_probe()
	var game := FoeSkillKit.game()
	var changes := {"wait_min": 0.5, "wait_max": 3.0, "first_wait_min": 0.3, "first_wait_max": 1.2}
	FoeSkillKit.caster(game, changes)
	FoeSkillKit.caster(game, changes)
	var seen := []
	for i in 300 / batch:
		seen.append_array(FoeSkillKit.run(game, batch))
	return [seen, GameTestKit.snapshot(game)]


func test_the_same_seed_replays_the_same_at_any_game_speed() -> void:
	var normal := _random_run(1)
	assert_gt(normal[0].size(), 4)
	assert_true(normal[1].has("skills"))
	assert_eq(_random_run(3), normal)


func test_an_unknown_skill_id_is_an_error_and_casts_nothing() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	FoeSkills.give(game, foe, &"nope", FoeSkillKit.DEF)
	assert_null(foe.skill)
	assert_push_error("unknown foe skill nope")
	FoeSkillKit.give(game, foe)
	FoeSkills.test_user = null
	assert_eq(FoeSkillKit.run(game, 40), [])
	assert_eq(probe.acted, [])
	assert_push_error_count(41)


func test_no_valid_spot_goes_back_to_rest() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	probe.aimed = false
	FoeSkillKit.run(game, 30)
	assert_eq([foe.skill.phase, foe.skill.ticks_left], [FoeSkill.Phase.REST, 0])


func test_later_waits_are_drawn_from_the_later_range() -> void:
	var game := FoeSkillKit.game()
	var changes := {"first_wait_min": 2.0, "first_wait_max": 2.0, "wait_min": 1.0, "wait_max": 1.0}
	FoeSkillKit.caster(game, changes)
	assert_eq(
		FoeSkillKit.run(game, 201),
		[FoeSkillKit.started(89), FoeSkillKit.acted(104), FoeSkillKit.started(200)]
	)


func test_both_ends_of_the_wait_range_are_drawn() -> void:
	var game := FoeSkillKit.game()
	var changes := {"first_rest": 0.0, "first_wait_min": 0.1, "first_wait_max": 0.2}
	var casters: Array[Foe] = []
	for i in 80:
		casters.append(FoeSkillKit.caster(game, changes))
	FoeSkills.step(game)
	var drawn := {}
	for foe in casters:
		drawn[foe.skill.ticks_left] = true
	var waits := drawn.keys()
	waits.sort()
	assert_eq(waits, [3, 4, 5, 6])


func test_a_freeze_stops_the_recover_time() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 46)
	var left := foe.skill.ticks_left
	foe.freeze_timer = 2.0
	FoeSkillKit.run(game, 30)
	assert_eq([foe.skill.phase, foe.skill.ticks_left], [FoeSkill.Phase.RECOVER, left])
