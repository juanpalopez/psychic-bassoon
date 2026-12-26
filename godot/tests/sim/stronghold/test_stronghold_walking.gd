## The Knight and foes among buildings: round what is solid, through own walls, never into a house.
extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_the_knight_walks_round_a_house_and_is_stopped_by_it() -> void:
	var state := StrongholdKit.quiet_night()
	state.buttons = 1000
	var house := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(house.id, &"house"))
	state.knight.x = house.x + 2.5
	state.knight.y = house.y
	var goal := Vector2(house.x - 2.5, house.y)
	StrongholdKit.do(state, StrongholdCommand.move(goal))
	var in_house := 0
	for i in 120:
		Stronghold.tick(state)
		var cell := FreeWalk.cell_of(Vector2(state.knight.x, state.knight.y))
		in_house += int(state.solid.has(state.map.index(cell)))
	assert_eq(in_house, 0)
	assert_lt(Vector2(state.knight.x, state.knight.y).distance_to(goal), 1.0)
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.RIGHT))
	StrongholdKit.run(state, 3.0)
	assert_lt(state.knight.x, house.x)


func test_a_foe_breaks_the_house_in_its_way() -> void:
	var state := StrongholdKit.quiet_night()
	state.buttons = 1000
	var house := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(house.id, &"house"))
	var foe := StrongholdKit.foe_at(state, &"scrapGoblin", house.x, house.y - 1.5)
	foe.hp = 1e6
	state.knight.x = 5.5
	state.knight.y = 30.5
	for i in 60:
		Stronghold.tick(state)
		var cell := FreeWalk.cell_of(Vector2(foe.x, foe.y))
		assert_false(state.blocks.has(state.map.index(cell)))
	assert_lt(house.hp, house.max_hp)


func test_a_foe_never_enters_the_castle() -> void:
	var state := StrongholdKit.quiet_night()
	assert_eq(state.blocks[state.castle.cells[0]], state.castle)
	var foe := StrongholdKit.foe_at(state, &"scrapGoblin", state.castle.x, state.castle.y - 1.6)
	StrongholdFoes._shove(state, foe, Vector2(0.0, 0.3))
	assert_almost_eq(foe.y, state.castle.y - 1.6, 0.001)


func test_the_knight_goes_round_a_house_after_a_foe() -> void:
	var state := StrongholdKit.quiet_night()
	state.buttons = 1000
	var house := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(house.id, &"house"))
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
