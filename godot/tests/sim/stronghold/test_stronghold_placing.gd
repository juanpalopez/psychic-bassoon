extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")
const HOUSE := Vector2i(32, 15)


func _place(state: StrongholdState, type: StringName, cell: Vector2i) -> StrongholdEvent:
	StrongholdKit.do(state, StrongholdCommand.place(type, cell))
	return state.events[0]


func test_building_costs_buttons_and_takes_its_cells() -> void:
	var state := Stronghold.create(1)
	var event := _place(state, &"house", HOUSE)
	assert_eq(event.kind, StrongholdEvent.Kind.BUILT)
	assert_eq(state.buttons, RULES.START_BUTTONS - RULES.BUILDINGS[&"house"].cost[0])
	var site: StrongholdBuilding = state.sites.back()
	assert_eq([site.id, site.level, site.standing], [event.id, 1, true])
	assert_eq(site.cells.size(), 4)
	assert_eq(Vector2(site.x, site.y), Vector2(33.0, 16.0))
	for index in site.cells:
		assert_eq(state.built[index], site)


func test_a_building_needs_open_ground_with_nothing_on_it() -> void:
	var state := Stronghold.create(1)
	state.buttons = 1000
	assert_true(StrongholdBuildings.fits(state, &"house", HOUSE))
	StrongholdKit.foe_at(state, &"scrapGoblin", 28.5, 18.5)
	StrongholdKit.put(state, &"wall", Vector2i(30, 25))
	var cave: Vector2i = StrongholdBuildings.VALLEY.CAVES[0].cell
	for cell: Vector2i in [
		Vector2i(33, 20),  # the castle
		Vector2i(31, 21),  # right beside it
		Vector2i(-1, 14),
		Vector2i(22, 17),  # on a bridge, half over the river
		Vector2i(28, 13),  # a cliff
		Vector2i(27, 17),  # a foe
		Vector2i(30, 25),  # a wall
		cave + Vector2i(RULES.CAVE_ROOM, 0),
	]:
		var event := _place(state, &"house", cell)
		assert_eq(event.refusal, StrongholdEvent.Refusal.NOT_HERE, "%s" % cell)
	assert_eq(state.buttons, 1000)
	assert_eq(_place(state, &"castle", HOUSE).refusal, StrongholdEvent.Refusal.NOT_HERE)
	assert_eq(_place(state, &"nothing", HOUSE).refusal, StrongholdEvent.Refusal.NOT_HERE)
	assert_eq(_place(state, &"wall", Vector2i(21, 17)).kind, StrongholdEvent.Kind.BUILT)


func test_it_refuses_what_costs_too_much_and_each_house_is_dearer() -> void:
	var state := Stronghold.create(1)
	var first := StrongholdBuildings.price_of(state, &"house")
	StrongholdKit.put(state, &"house", HOUSE)
	assert_eq(StrongholdBuildings.price_of(state, &"house"), first + RULES.DEARER_HOUSE)
	assert_eq(StrongholdBuildings.price_of(state, &"wall"), int(RULES.BUILDINGS[&"wall"].cost[0]))
	state.buttons = first
	var event := _place(state, &"house", Vector2i(36, 26))
	assert_eq(event.refusal, StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS)
	assert_eq(state.buttons, first)


func test_nothing_grows_past_the_castle() -> void:
	var state := Stronghold.create(1)
	state.buttons = 1000
	var site := StrongholdKit.put(state, &"house", HOUSE)
	StrongholdKit.do(state, StrongholdCommand.upgrade(site.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.CASTLE_FIRST)
	StrongholdKit.do(state, StrongholdCommand.upgrade(state.castle.id))
	StrongholdKit.do(state, StrongholdCommand.upgrade(site.id))
	assert_eq(site.level, 2)
	assert_eq(site.hp, float(RULES.BUILDINGS[&"house"].hp[1]))


func test_one_upgrade_takes_the_pieces_of_a_wall_that_touch() -> void:
	var state := Stronghold.create(1)
	state.castle.level = 2
	var line := StrongholdKit.wall_line(state, Rect2i(27, 25, 10, 1))
	var apart := StrongholdKit.put(state, &"wall", Vector2i(30, 28))
	StrongholdBuildings.hurt(state, line[1], 1e6)
	assert_eq(StrongholdBuildings.upgraded_with(state, line[0]), [line[0]])
	line[1].standing = true
	var run := StrongholdBuildings.upgraded_with(state, line[0])
	assert_eq(run, line.slice(0, RULES.WALL_RUN))
	var cost: int = RULES.BUILDINGS[&"wall"].cost[1] * RULES.WALL_RUN
	state.buttons = cost - 1
	StrongholdKit.do(state, StrongholdCommand.upgrade(line[0].id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS)
	state.buttons = cost
	StrongholdKit.do(state, StrongholdCommand.upgrade(line[0].id))
	assert_eq(state.buttons, 0)
	assert_eq([line[7].level, line[8].level, apart.level], [2, 1, 1])


func test_a_removed_building_pays_part_back_and_frees_its_ground() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.put(state, &"house", HOUSE)
	state.buttons = 0
	StrongholdKit.do(state, StrongholdCommand.remove(site.id))
	assert_eq(state.buttons, int(RULES.BUILDINGS[&"house"].cost[0] * RULES.PAID_BACK))
	assert_false(state.sites.has(site))
	assert_true(StrongholdBuildings.fits(state, &"house", HOUSE))
	assert_false(state.blocks.has(state.map.index(HOUSE)))
	StrongholdKit.do(state, StrongholdCommand.remove(state.castle.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.NOT_HERE)


func test_a_fallen_house_does_not_pay_and_stands_again_in_the_morning() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.put(state, &"house", HOUSE)
	assert_eq(
		StrongholdBuildings.income(state), RULES.CASTLE_PAY + RULES.BUILDINGS[&"house"].pay[0]
	)
	StrongholdBuildings.hurt(state, site, 500.0)
	assert_false(site.standing)
	assert_eq(StrongholdBuildings.income(state), RULES.CASTLE_PAY)
	assert_false(StrongholdBuildings.fits(state, &"wall", HOUSE), "its place is kept")
	StrongholdBuildings.mend(state)
	assert_true(site.standing)
	assert_eq(site.hp, site.max_hp)


func test_the_game_is_lost_when_the_castle_falls() -> void:
	var state := Stronghold.create(1)
	StrongholdBuildings.hurt(state, state.castle, 10000.0)
	assert_eq(state.outcome, StrongholdState.Outcome.LOST)
	var ticks := state.tick_count
	Stronghold.tick(state)
	assert_eq(state.tick_count, ticks)


func test_a_wall_makes_the_way_dearer_until_it_falls() -> void:
	var state := Stronghold.create(1)
	var above := state.map.index(Vector2i(35, 11))
	var before := state.to_castle.costs[above]
	var line := StrongholdKit.wall_line(state, Rect2i(33, 14, 4, 1))
	assert_eq(state.to_castle.costs[above], before + RULES.BUILT_PRICE)
	for piece in line:
		assert_eq(state.blocks[piece.cells[0]], piece)
		StrongholdBuildings.hurt(state, piece, 1e6)
	StrongholdBuildings.refresh_ways(state)
	assert_eq(state.blocks.size(), state.castle.cells.size())
	assert_eq(state.to_castle.costs[above], before)


func test_only_the_way_of_raiders_leads_to_a_house() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.put(state, &"house", HOUSE)
	assert_eq(state.to_houses.costs[site.cells[0]], 0)
	assert_gt(state.to_castle.costs[site.cells[0]], 0)


func test_the_morning_gives_the_castle_a_share_of_its_health() -> void:
	var state := Stronghold.create(1)
	state.castle.hp = 1.0
	StrongholdBuildings.mend(state)
	assert_almost_eq(state.castle.hp, 1.0 + state.castle.max_hp * RULES.CASTLE_MENDS, 0.001)
	for i in 3:
		StrongholdBuildings.mend(state)
	assert_eq(state.castle.hp, state.castle.max_hp)


func test_an_upgrade_adds_health_but_mends_nothing() -> void:
	var state := Stronghold.create(1)
	state.buttons = 1000
	StrongholdBuildings.hurt(state, state.castle, 100.0)
	StrongholdKit.do(state, StrongholdCommand.upgrade(state.castle.id))
	assert_almost_eq(state.castle.max_hp - state.castle.hp, 100.0, 0.001)


func test_a_fallen_building_and_one_at_its_last_level_refuse() -> void:
	var state := Stronghold.create(1)
	state.buttons = 10000
	for i in 3:
		StrongholdKit.do(state, StrongholdCommand.upgrade(state.castle.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.TOP_LEVEL)
	var site := StrongholdKit.put(state, &"house", HOUSE)
	StrongholdBuildings.hurt(state, site, 1e6)
	StrongholdKit.do(state, StrongholdCommand.upgrade(site.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.FOLDED)


func test_every_building_has_three_levels() -> void:
	for type: StringName in RULES.BUILDINGS:
		for key: String in ["cost", "hp", "pay", "thorns"]:
			if RULES.BUILDINGS[type].has(key):
				assert_eq(RULES.BUILDINGS[type][key].size(), 3, "%s %s" % [type, key])
	for type: StringName in RULES.SHOOTERS:
		assert_eq(RULES.SHOOTERS[type].damage.size(), 3, type)
		assert_eq(RULES.SHOOTERS[type].range.size(), 3, type)


func test_a_hurt_building_pays_less_back_and_a_fallen_one_nothing() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.put(state, &"spoolGuard")
	var whole := StrongholdBuildings.paid_back(site)
	StrongholdBuildings.hurt(state, site, site.max_hp / 2.0)
	assert_eq(StrongholdBuildings.paid_back(site), whole / 2)
	StrongholdBuildings.hurt(state, site, 1e6)
	assert_eq(StrongholdBuildings.paid_back(site), 0)


func test_an_upgrade_leaves_pieces_of_another_level_alone() -> void:
	var state := Stronghold.create(1)
	var line := StrongholdKit.wall_line(state, Rect2i(27, 25, 3, 1))
	line[1].level = 2
	assert_eq(StrongholdBuildings.upgraded_with(state, line[0]), [line[0]])
