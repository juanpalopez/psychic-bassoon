extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_the_night_comes_when_the_day_is_over() -> void:
	var state := Stronghold.create(1)
	StrongholdKit.run(state, RULES.FIRST_DAY_SECONDS - 1.0)
	assert_eq(state.phase, StrongholdState.Phase.DAY)
	StrongholdKit.run(state, 1.5)
	assert_eq(state.phase, StrongholdState.Phase.NIGHT)
	assert_eq(state.night, 1)


func test_starting_the_night_early_pays() -> void:
	var state := Stronghold.create(1)
	StrongholdKit.do(state, StrongholdCommand.start_night())
	assert_eq(state.buttons, RULES.START_BUTTONS + 20)
	StrongholdKit.do(state, StrongholdCommand.start_night())
	assert_eq(state.night, 1)


func test_the_morning_comes_when_the_last_foe_falls() -> void:
	var state := Stronghold.create(1)
	var house := StrongholdKit.site_for(state, &"house")
	var ruin := StrongholdKit.site_for(state, &"spoolGuard")
	StrongholdKit.do(state, StrongholdCommand.build(house.id, &"house"))
	StrongholdKit.do(state, StrongholdCommand.build(ruin.id, &"spoolGuard"))
	StrongholdKit.do(state, StrongholdCommand.start_night())
	StrongholdBuildings.hurt(state, ruin, 1e6)
	state.raid.clear()
	state.foes.clear()
	var last := StrongholdFoes.spawn(state, &"corrugatedOrc", Vector2i(0, 14))
	var before := state.buttons
	StrongholdKit.run(state, 0.5)
	assert_eq(state.phase, StrongholdState.Phase.NIGHT, "one foe is left")
	last.hp = 0.0
	Stronghold.tick(state)
	assert_true(StrongholdKit.has_event(state, StrongholdEvent.Kind.FOE_DIED))
	Stronghold.tick(state)
	assert_eq(state.phase, StrongholdState.Phase.DAY)
	assert_eq(state.buttons, before + RULES.CASTLE_PAY + RULES.BUILDINGS[&"house"].pay[0])
	assert_true(ruin.standing)
	assert_almost_eq(state.clock, RULES.DAY_SECONDS, 0.1)
	assert_false(state.raid.is_empty(), "the next raid is known by day")


func test_the_first_night_has_goblins_from_one_side_only() -> void:
	for seed in 30:
		var state := Stronghold.create(seed)
		var caves := {}
		for raid in state.raid:
			assert_eq(raid.type, &"scrapGoblin")
			caves[raid.cave] = true
		assert_eq(caves.size(), 1)


func test_later_raids_are_bigger_and_come_from_more_sides() -> void:
	var state := Stronghold.create(3)
	var first := state.raid.size()
	state.night = 7
	StrongholdDays.plan_raid(state)
	assert_gt(state.raid.size(), first * 3)
	var sides := {}
	for raid in state.raid:
		sides[StrongholdDays.VALLEY.CAVES[raid.cave].side] = true
	assert_eq(sides.size(), 3)


func test_the_last_night_wins() -> void:
	var state := Stronghold.create(1)
	state.night = RULES.NIGHTS - 1
	StrongholdKit.do(state, StrongholdCommand.start_night())
	state.raid.clear()
	Stronghold.tick(state)
	assert_eq(state.outcome, StrongholdState.Outcome.WON)


func _play(seed: int) -> Array:
	var state := Stronghold.create(seed)
	for site in state.sites.slice(0, 2):
		Stronghold.submit(state, StrongholdCommand.build(site.id, &"spoolGuard"))
	var trace := []
	for i in 6000:
		if i % 400 == 0:
			Stronghold.submit(state, StrongholdCommand.start_night())
			Stronghold.submit(state, StrongholdCommand.move(Vector2(28.0 + i % 11, 20.5)))
		Stronghold.tick(state)
		if i % 100 == 0:
			for foe in state.foes:
				trace.append([foe.id, foe.x, foe.y, foe.hp])
			trace.append([state.knight.x, state.knight.y, state.knight.hp, state.castle.hp])
	return trace


func test_the_same_seed_and_commands_replay() -> void:
	var first := _play(5)
	assert_gt(first.size(), 100)
	assert_eq(first == _play(5), true)
	assert_eq(first == _play(6), false)
