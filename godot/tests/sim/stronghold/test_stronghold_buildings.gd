extends GutTest

const RULES := preload("res://content/stronghold/rules.gd")


func test_building_costs_buttons() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	assert_eq(state.buttons, RULES.START_BUTTONS - 30)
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
	assert_eq(site.hp, 100.0)


func test_a_fallen_house_does_not_pay_and_stands_again_in_the_morning() -> void:
	var state := Stronghold.create(1)
	var site := StrongholdKit.site_for(state, &"house")
	StrongholdKit.do(state, StrongholdCommand.build(site.id, &"house"))
	assert_eq(StrongholdBuildings.income(state), RULES.CASTLE_PAY + 10)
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
