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


func test_a_foe_that_leaves_the_post_is_let_go_unless_ordered() -> void:
	for ordered: bool in [false, true]:
		var state := StrongholdKit.quiet_night()
		var home := RULES.KNIGHT_HOME
		var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 3.0, home.y)
		Stronghold.tick(state)
		assert_eq(state.knight.target_id, orc.id)
		if ordered:
			StrongholdKit.do(state, StrongholdCommand.attack(orc.id))
		orc.x = home.x + RULES.KNIGHT.next_foe + 1.0
		Stronghold.tick(state)
		assert_eq(state.knight.target_id, orc.id if ordered else -1)


func test_the_post_goes_where_a_walk_ends() -> void:
	var state := StrongholdKit.quiet_night()
	var there := RULES.KNIGHT_HOME + Vector2(-8.0, 0.0)
	StrongholdKit.do(state, StrongholdCommand.move(there))
	StrongholdKit.run(state, 4.0)
	assert_almost_eq(state.knight.x, there.x, 0.2)
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", there.x + 2.5, there.y)
	Stronghold.tick(state)
	assert_eq(state.knight.target_id, orc.id)


func test_an_attack_goes_on_to_the_next_foe_near_the_fallen_one() -> void:
	var state := StrongholdKit.quiet_night()
	var there := RULES.KNIGHT_HOME + Vector2(-8.0, 0.0)
	var first := StrongholdKit.foe_at(state, &"corrugatedOrc", there.x, there.y)
	StrongholdKit.do(state, StrongholdCommand.attack(first.id))
	state.knight.x = there.x - 1.0
	first.hp = 0.0
	var next := StrongholdKit.foe_at(state, &"corrugatedOrc", there.x + 2.5, there.y)
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.ZERO))
	assert_eq(state.knight.target_id, next.id)


func test_a_new_order_ends_the_attack() -> void:
	for command: StrongholdCommand in [
		StrongholdCommand.move(RULES.KNIGHT_HOME + Vector2(2.0, 0.0)),
		StrongholdCommand.steer(Vector2.RIGHT),
	]:
		var state := StrongholdKit.quiet_night()
		var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", 34.5, 30.5)
		StrongholdKit.do(state, StrongholdCommand.attack(orc.id))
		StrongholdKit.do(state, command)
		assert_false(state.knight.ordered)
		assert_eq(state.knight.target_id, -1)


func test_a_near_foe_out_of_sight_is_left_alone() -> void:
	var state := StrongholdKit.quiet_night()
	var home := RULES.KNIGHT_HOME
	var cell := FreeWalk.cell_of(home)
	StrongholdKit.put(state, &"house", cell + Vector2i(1, 0))
	StrongholdKit.foe_at(state, &"corrugatedOrc", home.x + 4.0, home.y).slow_for = 1e6
	Stronghold.tick(state)
	assert_eq(state.knight.target_id, -1)
