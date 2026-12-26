## The Knight among buildings: round what is solid, through walls.
extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_they_walk_round_a_house_and_through_a_wall() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.put(state, &"house", Vector2i(31, 25))
	StrongholdKit.wall_line(state, Rect2i(30, 24, 1, 4))
	var in_house := 0
	StrongholdKit.do(state, StrongholdCommand.move(Vector2(28.5, 26.0)))
	for i in 120:
		Stronghold.tick(state)
		var cell := FreeWalk.cell_of(Vector2(state.knight.x, state.knight.y))
		in_house += int(state.solid.has(state.map.index(cell)))
	assert_eq(in_house, 0)
	assert_almost_eq(Vector2(state.knight.x, state.knight.y), Vector2(28.5, 26.0), Vector2.ONE)
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.RIGHT))
	StrongholdKit.run(state, 3.0)
	assert_lt(state.knight.x, 31.0, "the house stops them")


func test_they_get_out_of_a_house_that_went_up_round_them() -> void:
	var state := StrongholdKit.quiet_night()
	StrongholdKit.put(state, &"house", FreeWalk.cell_of(RULES.KNIGHT_HOME))
	for order: StrongholdCommand in [
		StrongholdCommand.steer(Vector2.RIGHT), StrongholdCommand.move(Vector2(30.5, 27.5))
	]:
		StrongholdKit.do(state, order)
		StrongholdKit.run(state, 2.0)
		var cell := FreeWalk.cell_of(Vector2(state.knight.x, state.knight.y))
		assert_false(state.solid.has(state.map.index(cell)))


func test_a_foe_never_enters_the_castle() -> void:
	var state := StrongholdKit.quiet_night()
	assert_eq(state.blocks[state.castle.cells[0]], state.castle)
	var foe := StrongholdKit.foe_at(state, &"scrapGoblin", state.castle.x, state.castle.y - 1.6)
	StrongholdFoes._shove(state, foe, Vector2(0.0, 0.3))
	assert_almost_eq(foe.y, state.castle.y - 1.6, 0.001)


func test_the_knight_goes_round_a_house_after_a_foe() -> void:
	var state := StrongholdKit.quiet_night()
	var house := StrongholdKit.put(state, &"house", Vector2i(31, 25))
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", house.x - 2.5, house.y)
	orc.hp = 1e6
	state.knight.x = house.x + 2.5
	state.knight.y = house.y
	StrongholdKnight.attack(state, orc.id)
	for i in 90:
		orc.x = house.x - 2.5
		orc.y = house.y
		StrongholdKnight.step(state, Stronghold.TICK_SECONDS)
		var cell := FreeWalk.cell_of(Vector2(state.knight.x, state.knight.y))
		assert_false(state.solid.has(state.map.index(cell)))
	assert_eq(state.knight.foe_id, orc.id)


func test_no_foe_gets_through_a_slanted_ring_of_walls() -> void:
	var state := StrongholdKit.quiet_night()
	var middle := Vector2i(34, 21)
	var ring: Array[StrongholdBuilding] = []
	for i in 6:
		for corner: Vector2i in [
			Vector2i(i, i - 6), Vector2i(6 - i, i), Vector2i(-i, 6 - i), Vector2i(i - 6, -i)
		]:
			if state.map.is_open(middle + corner):
				ring.append(StrongholdKit.put(state, &"wall", middle + corner))
	for piece in ring:
		piece.hp = 1e9
	for i in 20:
		StrongholdFoes.spawn(state, &"scrapGoblin", Vector2i(33 + i % 4, 11)).hp = 1e6
	state.castle.cooldown = 1e6
	for i in 450:
		Stronghold.tick(state)
	for foe in state.foes:
		var gap := FreeWalk.cell_of(Vector2(foe.x, foe.y)) - middle
		assert_gte(absi(gap.x) + absi(gap.y), 6)


func test_orders_in_one_tick_play_as_those_of_a_paused_game() -> void:
	var paths := []
	for paused: bool in [true, false]:
		var state := StrongholdKit.quiet_night()
		state.buttons = 1000
		state.knight.x = 28.0
		state.knight.y = 26.0
		for order: StrongholdCommand in [
			StrongholdCommand.place(&"house", Vector2i(29, 25)),
			StrongholdCommand.move(Vector2(32.5, 26.0)),
		]:
			Stronghold.submit(state, order)
			if paused:
				Stronghold.settle(state)
		Stronghold.tick(state)
		paths.append(state.knight.path.duplicate())
	assert_eq(paths[0], paths[1])
	assert_gt(paths[0].size(), 1, "round the house")
