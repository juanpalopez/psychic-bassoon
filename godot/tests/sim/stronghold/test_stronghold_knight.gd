extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func _at(state: StrongholdState) -> Vector2:
	return Vector2(state.knight.x, state.knight.y)


func test_they_walk_to_any_open_place() -> void:
	var state := Stronghold.create(1)
	for goal: Vector2 in [Vector2(12.3, 22.7), Vector2(44.5, 5.5), Vector2(58.2, 20.1)]:
		StrongholdKit.do(state, StrongholdCommand.move(goal))
		StrongholdKit.run(state, 18.0)
		assert_lt(_at(state).distance_to(goal), 0.1, "to %s" % goal)


func test_they_walk_straight_where_nothing_is_in_the_way() -> void:
	var state := Stronghold.create(1)
	StrongholdKit.do(state, StrongholdCommand.move(Vector2(40.1, 22.2)))
	assert_eq(state.knight.path.size(), 1)


func test_they_leave_an_order_into_the_river_or_a_cliff() -> void:
	var state := Stronghold.create(1)
	StrongholdKit.do(state, StrongholdCommand.move(Vector2(22.5, 22.5)))
	assert_eq(state.knight.path, [] as Array[Vector2])


func test_they_strike_every_foe_in_reach() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var near := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 1.0, home.y)
	var too := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x - 1.2, home.y)
	StrongholdKnight.step(state, Stronghold.TICK_SECONDS)
	assert_eq(near.hp, near.max_hp - RULES.KNIGHT.damage)
	assert_eq(too.hp, too.max_hp - RULES.KNIGHT.damage)
	assert_eq(state.knight.foe_id, near.id)


func test_blade_whirl_reaches_farther_and_waits() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 3.0, home.y)
	StrongholdKnight.whirl(state)
	assert_eq(orc.hp, orc.max_hp - RULES.KNIGHT.whirl_damage)
	StrongholdKnight.whirl(state)
	assert_eq(orc.hp, orc.max_hp - RULES.KNIGHT.whirl_damage)


func test_a_fallen_knight_comes_back_to_the_castle() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.do(state, StrongholdCommand.move(Vector2(40.0, 22.0)))
	StrongholdKnight.hurt(state, 1e6)
	assert_false(state.knight.alive())
	StrongholdKit.run(state, RULES.KNIGHT.back_after + 0.1)
	assert_true(state.knight.alive())
	assert_eq(_at(state), RULES.KNIGHT_HOME)
	assert_eq(state.knight.hp, state.knight.max_hp)


func test_a_higher_castle_makes_them_stronger() -> void:
	var state := Stronghold.create(1)
	state.buttons = 1000
	StrongholdKit.do(state, StrongholdCommand.build(state.castle.id))
	assert_almost_eq(
		state.knight.max_hp, RULES.KNIGHT.hp * (1.0 + RULES.KNIGHT.hp_per_castle_level), 0.001
	)
	state.phase = StrongholdState.Phase.NIGHT
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", state.knight.x, state.knight.y)
	StrongholdKnight.step(state, Stronghold.TICK_SECONDS)
	var more: float = 1.0 + RULES.KNIGHT.damage_per_castle_level
	assert_almost_eq(orc.max_hp - orc.hp, RULES.KNIGHT.damage * more, 0.001)


func test_towers_shoot_the_nearest_foe_and_the_mortar_hurts_a_group() -> void:
	var state := StrongholdKit.quiet_night()
	var site := StrongholdKit.site_for(state, &"spoolGuard")
	var near := StrongholdKit.foe_at(state, &"corrugatedOrc", site.x + 2.0, site.y)
	var beside := StrongholdKit.foe_at(state, &"corrugatedOrc", site.x + 3.0, site.y)
	StrongholdKit.foe_at(state, &"corrugatedOrc", 5.5, 30.5)
	site.type = &"spoolGuard"
	site.level = 1
	site.standing = true
	state.castle.cooldown = 99.0
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	var arrow: float = RULES.SHOOTERS[&"spoolGuard"].damage[0]
	assert_eq([near.hp, beside.hp], [near.max_hp - arrow, beside.max_hp])
	site.type = &"thimbleMortar"
	site.cooldown = 0.0
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	var ball: float = RULES.SHOOTERS[&"thimbleMortar"].damage[0]
	assert_eq([near.hp, beside.hp], [near.max_hp - arrow - ball, beside.max_hp - ball])
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	assert_eq(near.hp, near.max_hp - arrow - ball, "the mortar still loads")
	site.cooldown = 0.0
	site.standing = false
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	assert_eq(near.hp, near.max_hp - arrow - ball, "a fallen tower is silent")


func test_the_castle_shoots_too() -> void:
	var state := StrongholdKit.quiet_night()
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", state.castle.x + 4.0, state.castle.y)
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	assert_eq(orc.hp, orc.max_hp - RULES.SHOOTERS[&"castle"].damage[0])


func test_they_strike_again_only_after_a_while() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 1.0, home.y)
	StrongholdKnight.step(state, Stronghold.TICK_SECONDS)
	StrongholdKnight.step(state, Stronghold.TICK_SECONDS)
	assert_eq(orc.hp, orc.max_hp - RULES.KNIGHT.damage)
	StrongholdKnight.step(state, RULES.KNIGHT.interval)
	assert_eq(orc.hp, orc.max_hp - 2.0 * RULES.KNIGHT.damage)


func test_a_foe_beside_them_strikes_them_down() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 1.0, home.y)
	orc.hp = 1e6
	Stronghold.tick(state)
	assert_almost_eq(state.knight.hp, state.knight.max_hp - orc.damage, 0.001)
	state.knight.hp = 1.0
	StrongholdKit.run(state, 2.0)
	assert_false(state.knight.alive())
	StrongholdKit.do(state, StrongholdCommand.move(Vector2(40.0, 22.0)))
	StrongholdKit.do(state, StrongholdCommand.whirl())
	assert_eq(state.knight.path, [] as Array[Vector2])
	assert_eq(state.knight.whirl_wait, 0.0)


func test_what_they_kill_strikes_no_more() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 1.0, home.y).hp = 1.0
	Stronghold.tick(state)
	assert_eq(state.knight.hp, state.knight.max_hp)
	assert_eq(state.foes.size(), 0)


func test_they_mend_by_day_only() -> void:
	var state := Stronghold.create(1)
	state.knight.hp = 50.0
	StrongholdKit.run(state, 1.0)
	assert_almost_eq(state.knight.hp, 50.0 + RULES.KNIGHT.mends, 0.5)
	state = StrongholdKit.quiet_night()
	state.knight.hp = 50.0
	StrongholdKit.run(state, 1.0)
	assert_eq(state.knight.hp, 50.0)


func test_the_whirl_is_a_command() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.do(state, StrongholdCommand.whirl())
	assert_almost_eq(state.knight.whirl_wait, RULES.KNIGHT.whirl_wait, 0.1)
