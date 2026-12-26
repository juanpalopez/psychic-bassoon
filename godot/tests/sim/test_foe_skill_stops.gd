## What stops a foe's wind-up, mostly through the real tick with a hero, guards and towers.
extends GutTest

var probe: FoeSkillKit.Probe


func before_each() -> void:
	_new_probe()


func after_each() -> void:
	FoeSkills.test_user = null


func _new_probe() -> void:
	probe = FoeSkillKit.Probe.new()
	FoeSkills.test_user = probe


func test_death_cancels_a_wind_up() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 35)
	foe.alive = false
	assert_eq(FoeSkillKit.run(game, 30), [FoeSkillKit.cancelled(35)])
	assert_eq(probe.acted, [])


func test_a_foe_that_dies_in_its_acting_tick_does_not_act() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 44)
	foe.alive = false
	assert_eq(FoeSkillKit.run(game, 1), [FoeSkillKit.cancelled(44)])
	assert_eq(probe.acted, [])


## The tick itself does the killing here, so this pins that skills run after all damage.
func test_a_foe_the_tick_itself_kills_in_its_acting_tick_does_not_act() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 44)
	Status.apply_bleed(foe, foe.hp * 100.0, 1.0)
	assert_eq(FoeSkillKit.run(game, 1), [FoeSkillKit.cancelled(44)])
	assert_eq(probe.acted, [])


func test_a_freeze_in_the_acting_tick_cancels_and_the_full_rest_follows() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game)
	FoeSkillKit.run(game, 44)
	foe.freeze_timer = 1.0
	assert_eq(FoeSkillKit.run(game, 1), [FoeSkillKit.cancelled(44)])
	assert_eq(probe.acted, [])
	foe.freeze_timer = 0.0
	assert_eq(FoeSkillKit.run(game, 61), [FoeSkillKit.started(104)])


func test_a_foe_killed_by_an_earlier_act_of_the_same_tick_does_not_act() -> void:
	var game := FoeSkillKit.game()
	var first := FoeSkillKit.caster(game)
	var second := FoeSkillKit.caster(game)
	probe.on_act = func(_game_state: GameState, _foe: Foe) -> void: second.alive = false
	var seen := FoeSkillKit.run(game, 45)
	assert_eq(probe.acted, [[first.id, 44]])
	assert_eq(seen.slice(2), [FoeSkillKit.acted(44), FoeSkillKit.cancelled(44)])


func test_a_foe_killed_in_the_tick_its_wait_ends_starts_nothing() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game, {"first_wait_min": 1.0, "first_wait_max": 1.0})
	assert_eq(FoeSkillKit.run(game, 59), [])
	Status.apply_bleed(foe, foe.hp * 100.0, 1.0)
	assert_eq(FoeSkillKit.run(game, 1), [])


## A freeze that catches the last tick of a wait: the foe asks again and draws a new one.
func test_nothing_fires_in_the_tick_a_freeze_ends() -> void:
	for wait: float in [0.0, 1.0]:
		var game := FoeSkillKit.game()
		var foe := FoeSkillKit.caster(game, {"first_wait_min": wait, "first_wait_max": wait})
		var last_wait_tick := 28 if wait == 0.0 else 58
		assert_eq(FoeSkillKit.run(game, last_wait_tick + 1), [])
		foe.freeze_timer = 3.5 * Game.TICK_SECONDS
		var seen := FoeSkillKit.run(game, 60)
		# frozen for three ticks, released in the fourth, asks again in the fifth, then a whole
		# new wait
		var start := last_wait_tick + 5 + int(wait * 30.0)
		assert_eq(seen[0], FoeSkillKit.started(start), "wait %s" % wait)


func _caster_by_the_tent(game: GameState, changes: Dictionary) -> Foe:
	var foe := GuardKit.foe_before_post(game, "corrugatedOrc", 0.3, 10)
	foe.hp = 1.0e6
	foe.max_hp = 1.0e6
	FoeSkillKit.give(game, foe, changes)
	return foe


func test_a_guards_hold_stops_no_skill_and_no_blow_lands_during_the_cast() -> void:
	var game := GuardKit.game_with_tent()
	var foe := _caster_by_the_tent(game, {"first_rest": 3.0, "windup": 4.0, "recover": 4.0})
	var hurt_casting := 0
	var hurt_after := 0
	var held_at_start := false
	for i in 600:
		var casting := foe.skill.is_casting()
		var before: Array = game.guards.map(func(guard: Guard) -> float: return guard.hp)
		Game.tick(game)
		if not GuardKit.events_of(game, GameEvent.Kind.FOE_WINDUP_STARTED).is_empty():
			held_at_start = held_at_start or foe.engaged_guard_id != -1
		for index in game.guards.size():
			if game.guards[index].hp < before[index]:
				if casting:
					hurt_casting += 1
				elif not probe.acted.is_empty():
					hurt_after += 1
	assert_true(held_at_start, "it started while a guard held it")
	assert_gt(probe.acted.size(), 0)
	assert_eq(hurt_casting, 0)
	assert_gt(hurt_after, 0, "its blows come back")


## A game with the hero at home and a tough caster in its reach, not yet held.
func _by_the_hero(changes: Dictionary) -> Array:
	var game := Game.create_on_strip_valley(1)
	var foe := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	foe.hp = 1.0e6
	foe.max_hp = 1.0e6
	foe.speed = 0.0
	foe.distance = game.routes[0].total - 0.1
	var at := game.routes[0].position_at(foe.distance)
	foe.x = at.x
	foe.y = at.y
	FoeSkillKit.give(game, foe, changes)
	return [game, foe]


func test_a_heros_hold_stops_the_skill_only_when_the_skill_says_so() -> void:
	for cancels: bool in [true, false]:
		_new_probe()
		var made := _by_the_hero({"hero_hold_cancels": cancels, "rest": 1.0})
		var game: GameState = made[0]
		var foe: Foe = made[1]
		var seen := FoeSkillKit.run(game, 200)
		assert_eq(foe.engaged_guard_id, game.hero.id)
		assert_eq(probe.acted.size() == 0, cancels, "cancels %s" % cancels)
		assert_eq(seen.is_empty(), cancels)


func test_a_hero_taking_the_foe_cancels_and_the_release_fires_nothing_at_once() -> void:
	var made := _by_the_hero({"first_rest": 0.0, "rest": 1.0, "windup": 2.0})
	var game: GameState = made[0]
	var foe: Foe = made[1]
	# the hero takes it in the first tick, so it starts nothing
	assert_eq(FoeSkillKit.run(game, 90), [])
	var hero := game.hero
	Melee.release(foe, hero)
	hero.alive = false
	hero.respawn_timer = 1000.0
	var release := game.tick_count
	assert_eq(FoeSkillKit.run(game, 2), [FoeSkillKit.started(release + 1)])
	hero.alive = true
	Melee.hold(hero, foe)
	assert_eq(FoeSkillKit.run(game, 1), [FoeSkillKit.cancelled(release + 2)])


func test_a_blow_the_hero_lands_in_the_acting_tick_stops_the_act() -> void:
	var made := _by_the_hero({"hero_hold_cancels": false})
	var game: GameState = made[0]
	var foe: Foe = made[1]
	assert_eq(FoeSkillKit.run(game, 44), [FoeSkillKit.started(29)])
	foe.hp = 1.0
	game.hero.cooldown = 0.0
	assert_eq(FoeSkillKit.run(game, 1), [FoeSkillKit.cancelled(44)])
	assert_eq(probe.acted, [])


func test_a_shot_in_the_acting_tick_stops_the_act() -> void:
	var scene := TowerFireKit.scene("spoolGuard")
	var foe := TowerFireKit.foe(scene.game, scene.near, "corrugatedOrc")
	foe.hp = 1.0e6
	foe.max_hp = 1.0e6
	FoeSkillKit.give(scene.game, foe)
	var first := scene.game.tick_count
	assert_eq(FoeSkillKit.run(scene.game, 44), [FoeSkillKit.started(first + 29)])
	foe.hp = 1.0
	scene.tower.cooldown = 0.0
	assert_eq(FoeSkillKit.run(scene.game, 1), [FoeSkillKit.cancelled(first + 44)])
	assert_eq(probe.acted, [])


func test_a_foe_killed_by_a_later_foes_act_reports_the_cancel() -> void:
	var game := FoeSkillKit.game()
	var slow := FoeSkillKit.caster(game, {"windup": 2.0})
	FoeSkillKit.caster(game)
	probe.on_act = func(_game_state: GameState, _foe: Foe) -> void: slow.alive = false
	var seen := FoeSkillKit.run(game, 45)
	assert_eq(seen.slice(2), [FoeSkillKit.acted(44), FoeSkillKit.cancelled(44)])
	assert_eq(game.events[-1].foe_id, slow.id)


func test_an_ink_vortex_drags_a_winding_up_foe_and_the_spot_stays() -> void:
	var game := FoeSkillKit.game()
	var foe := FoeSkillKit.caster(game, {"windup": 2.0})
	var centre := FoeSpawner.spawn(game, "corrugatedOrc", 1, 0)
	centre.speed = 0.0
	centre.distance = 4.0
	var at := game.routes[0].position_at(centre.distance)
	centre.x = at.x
	centre.y = at.y
	FoeSkillKit.run(game, 30)
	var spot := [foe.skill.spot_x, foe.skill.spot_y]
	var stood := foe.distance
	Zones.open_vortex(game, Tower.new(), centre, 20.0, 0.5, 1.0)
	FoeSkillKit.run(game, 20)
	assert_gt(foe.distance, stood)
	assert_eq([foe.skill.spot_x, foe.skill.spot_y], spot)
	assert_eq(foe.skill.phase, FoeSkill.Phase.WINDUP)


## Ticks at which the foe hurt the hero and the hero hurt the foe, over `ticks`.
func _blows(game: GameState, foe: Foe, ticks: int) -> Array:
	var on_hero := []
	var on_foe := []
	for i in ticks:
		var tick := game.tick_count
		var before := [game.hero.hp, foe.hp]
		Game.tick(game)
		if game.hero.hp < before[0]:
			on_hero.append(tick)
		if foe.hp < before[1]:
			on_foe.append(tick)
	return [on_hero, on_foe]


## The orc strikes every 48 ticks. It casts in ticks 60 to 155, and its blow timer stands still
## for those 96 ticks: the blow due in tick 95 lands in 191, once. The hero strikes on as before.
func test_the_blow_timer_stops_for_the_cast_and_carries_on() -> void:
	var made := _by_the_hero(
		{"hero_hold_cancels": false, "first_rest": 2.0, "windup": 3.0, "rest": 20.0}
	)
	var game: GameState = made[0]
	var foe: Foe = made[1]
	var blows := _blows(game, foe, 250)
	assert_eq(blows[0], [0, 47, 191, 239])
	assert_eq(blows[1], [0, 29, 59, 89, 119, 149, 179, 209, 239])
