extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_building_costs_buttons() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	assert_eq(state.buttons, RULES.START_BUTTONS - RULES.BUILDINGS[&"house"].cost[0])
	assert_true(site.standing)
	assert_eq(site.level, 1)


func test_a_site_refuses_what_does_not_fit_and_what_costs_too_much() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"wall"))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.NOT_HERE)
	state.buttons = 5
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.NOT_ENOUGH_BUTTONS)
	assert_eq(state.buttons, 5)


func test_nothing_grows_past_the_castle() -> void:
	var state := Stronghold.create(1)
	state.buttons = 1000
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	StrongholdKit.do(state, StrongholdCommand.build(site.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.CASTLE_FIRST)
	StrongholdKit.do(state, StrongholdCommand.build(state.castle.id))
	StrongholdKit.do(state, StrongholdCommand.build(site.id))
	assert_eq(site.level, 2)
	assert_eq(site.hp, float(RULES.BUILDINGS[&"house"].hp[1]))


func test_a_fallen_house_does_not_pay_and_stands_again_in_the_morning() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	assert_eq(
		StrongholdBuildings.income(state), RULES.CASTLE_PAY + RULES.BUILDINGS[&"house"].pay[0]
	)
	StrongholdBuildings.hurt(state, site, 500.0)
	assert_false(site.standing)
	assert_eq(StrongholdBuildings.income(state), RULES.CASTLE_PAY)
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
	state.buttons = 1000
	var before := _dearest_cave(state)
	for site in state.sites:
		if site.types.has(&"wall") and site.area == 0:
			Stronghold.submit(state, StrongholdCommand.build(site.id, &"wall"))
	Stronghold.tick(state)
	assert_eq(_dearest_cave(state), before + RULES.BUILT_PRICE)
	var fallen := 0
	for site: StrongholdBuilding in state.sites:
		if site.type == &"wall":
			for cell in site.cells:
				assert_eq(state.blocks[cell], site)
			StrongholdBuildings.hurt(state, site, 1e6)
			fallen += 1
	Stronghold.tick(state)
	assert_eq(fallen, 5)
	assert_eq(state.blocks.size(), state.castle.cells.size())
	assert_eq(_dearest_cave(state), before)


func _dearest_cave(state: StrongholdState) -> int:
	var dearest := 0
	for cave in StrongholdBuildings.VALLEY.CAVES:
		dearest = maxi(dearest, state.to_castle.costs[state.map.index(cave.cell)])
	return dearest


func test_only_the_way_of_raiders_leads_to_a_house() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	assert_eq(state.to_houses.costs[site.cells[0]], 0)
	assert_gt(state.to_castle.costs[site.cells[0]], 0)


func test_the_morning_gives_the_castle_a_share_of_its_health() -> void:
	var state := Stronghold.create(1)
	state.castle.hp = 1.0
	StrongholdBuildings.mend(state)
	assert_almost_eq(state.castle.hp, 1.0 + state.castle.max_hp * RULES.CASTLE_MENDS, 0.001)
	StrongholdBuildings.mend(state)
	StrongholdBuildings.mend(state)
	StrongholdBuildings.mend(state)
	assert_eq(state.castle.hp, state.castle.max_hp)


func test_an_upgrade_adds_health_but_mends_nothing() -> void:
	var state := Stronghold.create(1)
	state.buttons = 1000
	StrongholdBuildings.hurt(state, state.castle, 100.0)
	StrongholdKit.do(state, StrongholdCommand.build(state.castle.id))
	assert_almost_eq(state.castle.max_hp - state.castle.hp, 100.0, 0.001)


func test_a_fallen_building_and_one_at_its_last_level_refuse() -> void:
	var state := Stronghold.create(1)
	state.buttons = 10000
	StrongholdKit.do(state, StrongholdCommand.build(state.castle.id))
	StrongholdKit.do(state, StrongholdCommand.build(state.castle.id))
	StrongholdKit.do(state, StrongholdCommand.build(state.castle.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.TOP_LEVEL)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	StrongholdBuildings.hurt(state, site, 1e6)
	StrongholdKit.do(state, StrongholdCommand.build(site.id))
	assert_eq(state.events[0].refusal, StrongholdEvent.Refusal.FOLDED)
