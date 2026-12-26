## Swarms: how large they are, whom they go after, what they leave behind.
extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func _chaser(state: StrongholdState, type: StringName, away: float) -> StrongholdFoe:
	var foe := StrongholdKit.foe_at(state, type, state.knight.x + away, state.knight.y)
	state.castle.cooldown = INF
	foe.hp = 1e6
	return foe


func test_a_horde_comes_now_and_then_and_the_last_night_is_the_largest() -> void:
	assert_eq(RULES.SWARMS.size(), RULES.NIGHTS)
	assert_lt(RULES.SWARMS[3], RULES.SWARMS[2], "a night to breathe after the horde")
	assert_lt(RULES.SWARMS[6], RULES.SWARMS[5])
	assert_eq(RULES.SWARMS.max(), RULES.SWARMS.back())
	var state := Stronghold.create(1)
	assert_eq(state.raid.size(), int(RULES.SWARMS[0]))


func test_a_goblin_near_the_knight_goes_after_them_and_an_orc_does_not() -> void:
	for type: StringName in [&"scrapGoblin", &"corrugatedOrc"]:
		var state := StrongholdKit.quiet_night()
		var foe := _chaser(state, type, 4.0)
		state.knight.cooldown = INF  # nobody struck it
		StrongholdKit.run(state, 0.5)
		assert_eq(foe.chasing, type == &"scrapGoblin", type)
	var state := StrongholdKit.quiet_night()
	var far := _chaser(state, &"scrapGoblin", 5.5)
	StrongholdKnight.step(state, 0.0)
	StrongholdFoes.step(state, 0.0)
	assert_false(far.chasing)


func test_an_orc_the_knight_struck_follows_them_for_a_while() -> void:
	var state := StrongholdKit.quiet_night()
	var orc := _chaser(state, &"corrugatedOrc", 1.0)
	StrongholdKit.run(state, 0.3)
	assert_true(orc.chasing)
	state.knight.x -= 5.0
	state.knight.cooldown = INF  # they strike no more
	StrongholdKit.run(state, 0.5)
	assert_true(orc.chasing)
	StrongholdKit.run(state, RULES.ANGRY_SECONDS)
	state.knight.x = orc.x - 3.0
	StrongholdFoes.step(state, 0.0)
	assert_eq(orc.angry_for, 0.0)
	for i in RULES.LOOK_TICKS:
		state.tick_count += 1
		StrongholdFoes.step(state, 0.0)
	assert_false(orc.chasing)


func test_nobody_goes_after_a_fallen_knight_or_one_behind_a_wall() -> void:
	var state := StrongholdKit.quiet_night()
	var goblin := _chaser(state, &"scrapGoblin", 3.0)
	StrongholdKit.wall_line(state, Rect2i(int(state.knight.x) + 2, 24, 1, 3))
	StrongholdKit.run(state, 0.2)
	assert_false(goblin.chasing)
	state = StrongholdKit.quiet_night()
	goblin = _chaser(state, &"scrapGoblin", 3.0)
	StrongholdKit.run(state, 0.2)
	assert_true(goblin.chasing)
	StrongholdKnight.hurt(state, 1e6)
	StrongholdKit.run(state, 0.3)
	assert_false(goblin.chasing)


func test_every_fallen_foe_leaves_buttons() -> void:
	var state := StrongholdKit.quiet_night()
	var before := state.buttons
	for type: StringName in RULES.FOES:
		StrongholdKit.foe_at(state, type, 5.5, 15.5).hp = 0.0
	Stronghold.tick(state)
	var dropped: int = RULES.FOES[&"scrapGoblin"].drops + RULES.FOES[&"corrugatedOrc"].drops
	assert_eq(state.buttons, before + dropped)
	assert_eq(state.events.back().amount, int(RULES.FOES[&"corrugatedOrc"].drops))


func test_a_swarm_spreads_out_across_cells() -> void:
	var state := StrongholdKit.quiet_night()
	for i in 60:
		StrongholdKit.foe_at(state, &"corrugatedOrc", 35.9 + i * 0.003, 6.9 + i * 0.004)
	for i in 90:
		StrongholdFoes._spread_crowd(state)
	var touching := 0
	for i in 60:
		for j in range(i + 1, 60):
			var one := state.foes[i]
			var other := state.foes[j]
			touching += int(Vector2(one.x - other.x, one.y - other.y).length() < 0.6)
	assert_lt(touching, 10)


func test_two_chasers_come_at_the_knight_from_two_sides() -> void:
	var state := StrongholdKit.quiet_night()
	var ends: Array[float] = []
	for side: float in [-1.0, 1.0]:
		var foe := _chaser(state, &"scrapGoblin", 4.0)
		foe.side = side
		foe.chasing = true
		foe.id = 1
		for i in 20:
			StrongholdFoes._walk(state, foe, Stronghold.TICK_SECONDS)
		ends.append(foe.y - state.knight.y)
	assert_gt(ends[0], 0.3)
	assert_lt(ends[1], -0.3)


func test_a_chasing_foe_leaves_the_house_beside_it_alone() -> void:
	var state := StrongholdKit.quiet_night()
	var house := StrongholdKit.put(state, &"house", Vector2i(30, 25))
	var foe := StrongholdKit.foe_at(state, &"scrapGoblin", 32.4, 26.0)
	state.knight.x = 37.0
	state.knight.y = 26.0
	for chasing: bool in [true, false]:
		foe.chasing = chasing
		foe.x = 32.4
		foe.cooldown = 0.0
		# not a tick in which it looks again
		state.tick_count = 1 - foe.id % RULES.LOOK_TICKS + RULES.LOOK_TICKS
		StrongholdFoes.step(state, Stronghold.TICK_SECONDS)
		assert_eq(house.hp == house.max_hp, chasing)


func test_the_castle_hides_the_knight() -> void:
	var state := StrongholdKit.quiet_night()
	var foe := StrongholdKit.foe_at(state, &"scrapGoblin", state.castle.x, state.castle.y - 2.0)
	foe.angry_for = 5.0
	state.knight.x = state.castle.x
	state.knight.y = state.castle.y + 2.0
	assert_false(StrongholdFoes._wants_knight(state, foe))
