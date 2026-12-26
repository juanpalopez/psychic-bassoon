extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")
## The line that closes the way from the north.
const NORTH := Rect2i(33, 14, 4, 1)


func _state() -> StrongholdState:
	var state := StrongholdKit.quiet_night()
	return state


func test_an_orc_walks_from_every_cave_to_the_castle_and_strikes_it() -> void:
	for cave in StrongholdDays.VALLEY.CAVES:
		var state := _state()
		StrongholdFoes.spawn(state, &"corrugatedOrc", cave.cell).hp = 1e6
		StrongholdKit.run(state, 60.0)
		assert_lt(state.castle.hp, state.castle.max_hp, "cave %s" % cave.cell)


func test_a_goblin_raids_a_house_and_an_orc_walks_past_it() -> void:
	var state := _state()
	# far from the way to the castle
	var house := StrongholdKit.put(state, &"house", Vector2i(40, 3))
	StrongholdFoes.spawn(state, &"corrugatedOrc", Vector2i(28, 3)).hp = 1e6
	StrongholdKit.run(state, 8.0)
	assert_eq(house.hp, house.max_hp)
	StrongholdFoes.spawn(state, &"scrapGoblin", Vector2i(28, 3)).hp = 1e6
	StrongholdKit.run(state, 10.0)
	assert_lt(house.hp, house.max_hp)


func test_foes_break_the_wall_in_their_way() -> void:
	var state := _state()
	StrongholdKit.wall_line(state, NORTH)
	StrongholdFoes.spawn(state, &"corrugatedOrc", Vector2i(35, 11)).hp = 1e6
	StrongholdKit.run(state, 6.0)
	var north: StrongholdBuilding = state.blocks[state.map.index(Vector2i(35, 14))]
	assert_lt(north.hp, north.max_hp)
	assert_eq(state.castle.hp, state.castle.max_hp)
	StrongholdKit.run(state, 40.0)
	assert_false(north.standing)
	assert_lt(state.castle.hp, state.castle.max_hp)


func test_a_crowd_spreads_out() -> void:
	var state := _state()
	var one := StrongholdKit.foe_at(state, &"corrugatedOrc", 35.4, 6.5)
	var other := StrongholdKit.foe_at(state, &"corrugatedOrc", 35.5, 6.5)
	one.side = 0.0
	other.side = 0.0
	StrongholdKit.run(state, 1.0)
	assert_gt(Vector2(one.x - other.x, one.y - other.y).length(), 0.6)


## A push that lands a hair short of a cell's edge once left a goblin in a cliff for good.
func test_a_shoved_foe_never_ends_up_in_a_cliff() -> void:
	var state := _state()
	var map := state.map
	var cell := Vector2i(3, 15)
	assert_true(map.is_open(cell))
	assert_false(map.is_open(cell + Vector2i.DOWN))
	var stuck := 0
	for i in 1000:
		var foe := StrongholdKit.foe_at(state, &"scrapGoblin", 3.4, 15.9 + i * 1e-8)
		StrongholdFoes._shove(state, foe, Vector2(0.0, 0.0999995))
		stuck += int(not map.is_open(FreeWalk.cell_of(Vector2(foe.x, foe.y))))
	assert_eq(stuck, 0)


func test_a_foe_never_walks_or_is_shoved_into_a_standing_wall() -> void:
	var state := _state()
	for piece in StrongholdKit.wall_line(state, NORTH):
		piece.hp = 1e9
	for i in 12:
		StrongholdFoes.spawn(state, &"scrapGoblin", Vector2i(34 + i % 3, 10)).hp = 1e6
	var inside := 0
	for i in 600:
		Stronghold.tick(state)
		for foe in state.foes:
			inside += int(
				state.blocks.has(state.map.index(FreeWalk.cell_of(Vector2(foe.x, foe.y))))
			)
	assert_eq(inside, 0)
	var pushed := StrongholdKit.foe_at(state, &"scrapGoblin", 35.5, 13.95)
	StrongholdFoes._shove(state, pushed, Vector2(0.0, 0.1))
	assert_almost_eq(pushed.y, 13.95, 0.001)


func test_foes_grow_stronger_every_night() -> void:
	var state := _state()
	state.night = 1
	var first := StrongholdFoes.spawn(state, &"scrapGoblin", Vector2i(35, 11))
	state.night = 5
	var later := StrongholdFoes.spawn(state, &"scrapGoblin", Vector2i(35, 11))
	assert_almost_eq(later.max_hp, first.max_hp * (1.0 + 4.0 * RULES.HP_PER_NIGHT), 0.001)
	assert_almost_eq(later.damage, first.damage * (1.0 + 4.0 * RULES.DAMAGE_PER_NIGHT), 0.001)


func test_a_foe_strikes_a_wall_it_brushes_beside_its_way() -> void:
	var state := _state()
	var map := state.map
	var foe := StrongholdKit.foe_at(state, &"corrugatedOrc", 35.5, 11.99)
	foe.side = 0.0
	# its way leads down and to the right, past the corner of a wall right below it
	state.to_castle = FlowField.toward(map, PackedInt32Array([map.index(Vector2i(36, 12))]))
	var wall := StrongholdKit.put(state, &"wall", Vector2i(28, 17))
	wall.max_hp = 100.0
	wall.hp = 100.0
	state.blocks[map.index(Vector2i(35, 12))] = wall
	StrongholdFoes.step(state, Stronghold.TICK_SECONDS)
	assert_lt(wall.hp, 100.0)
	assert_eq(FreeWalk.cell_of(Vector2(foe.x, foe.y)), Vector2i(35, 11))


func test_a_foe_breaks_the_house_in_its_way_and_goes_round_a_wall_with_a_gap() -> void:
	var state := _state()
	StrongholdKit.wall_line(state, Rect2i(33, 14, 3, 1))
	var orc := StrongholdFoes.spawn(state, &"corrugatedOrc", Vector2i(36, 11))
	orc.hp = 1e6
	StrongholdKit.run(state, 12.0)
	for piece in state.sites:
		assert_eq(piece.hp, piece.max_hp, "the way round was short")
	state = _state()
	var plug := StrongholdKit.put(state, &"house", Vector2i(33, 12))
	StrongholdKit.wall_line(state, Rect2i(35, 13, 2, 1))
	StrongholdFoes.spawn(state, &"corrugatedOrc", Vector2i(33, 10)).hp = 1e6
	StrongholdKit.run(state, 12.0)
	assert_lt(plug.hp, plug.max_hp)


func test_a_wall_hurts_what_strikes_it() -> void:
	var state := _state()
	StrongholdKit.wall_line(state, NORTH)
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", 35.5, 13.5)
	Stronghold.tick(state)
	var hurt := orc.max_hp - orc.hp
	assert_almost_eq(hurt, float(RULES.BUILDINGS[&"wall"].thorns[0]), 0.001)
