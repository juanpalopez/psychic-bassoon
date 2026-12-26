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
	assert_eq(near.hp, near.max_hp - 15.0)
	assert_eq(too.hp, too.max_hp - 15.0)
	assert_eq(state.knight.foe_id, near.id)


func test_blade_whirl_reaches_farther_and_waits() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 3.0, home.y)
	StrongholdKnight.whirl(state)
	assert_eq(orc.hp, orc.max_hp - 60.0)
	StrongholdKnight.whirl(state)
	assert_eq(orc.hp, orc.max_hp - 60.0)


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
	assert_almost_eq(state.knight.max_hp, 260.0 * 1.35, 0.001)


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
	assert_eq([near.hp, beside.hp], [near.max_hp - 9.0, beside.max_hp])
	site.type = &"thimbleMortar"
	site.cooldown = 0.0
	StrongholdShooters.step(state, Stronghold.TICK_SECONDS)
	assert_eq([near.hp, beside.hp], [near.max_hp - 33.0, beside.max_hp - 24.0])
