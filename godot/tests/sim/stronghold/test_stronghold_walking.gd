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
