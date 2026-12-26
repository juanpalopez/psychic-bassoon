extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_letting_go_of_a_key_keeps_a_later_order() -> void:
	var state := StrongholdKit.quiet_night()
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", 34.5, 30.5)
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.UP))
	StrongholdKit.do(state, StrongholdCommand.attack(orc.id))
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.ZERO))
	assert_eq(state.knight.target_id, orc.id)


func test_a_knight_without_orders_goes_for_a_near_foe_and_no_further() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var far: float = RULES.KNIGHT.next_foe + 1.0
	StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + far, home.y).slow_for = 1e6
	Stronghold.tick(state)
	assert_eq(state.knight.target_id, -1)
	var near := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 3.0, home.y)
	Stronghold.tick(state)
	assert_eq(state.knight.target_id, near.id)
	StrongholdKit.run(state, 1.0)
	assert_lt(near.hp, near.max_hp)


func test_on_their_own_they_stay_near_where_the_last_order_left_them() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	for step in 8:
		StrongholdKit.foe_at(state, &"scrapGoblin", home.x + 2.0 + step, home.y)
	state.castle.cooldown = INF
	for i in 60:
		for foe in state.foes:
			foe.chasing = false
			foe.cooldown = 1.0
			foe.slow_for = 1.0
		Stronghold.tick(state)
		assert_lt(absf(state.knight.x - home.x), RULES.KNIGHT.next_foe + 0.01)


func test_a_walk_is_not_left_for_a_near_foe() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	StrongholdKit.foe_at(state, &"corrugatedOrc", home.x, home.y + 3.0)
	StrongholdKit.do(state, StrongholdCommand.move(home + Vector2(6.0, 0.0)))
	assert_eq(state.knight.target_id, -1)
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.RIGHT))
	assert_eq(state.knight.target_id, -1)


func test_a_knight_after_a_foe_plants_their_feet_for_a_blow() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	StrongholdKit.foe_at(state, &"scrapGoblin", home.x + 1.2, home.y)
	StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 4.5, home.y)
	Stronghold.tick(state)
	var at := state.knight.x
	Stronghold.tick(state)
	assert_eq(state.knight.x, at)
	StrongholdKit.run(state, RULES.KNIGHT.plants + 0.1)
	assert_gt(state.knight.x, at)
