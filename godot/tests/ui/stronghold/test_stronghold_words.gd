extends GutTest

var _state: StrongholdState


func before_each() -> void:
	_state = Stronghold.create(1)


func test_by_day_the_clock_says_how_many_foes_come_and_from_where() -> void:
	var words := StrongholdWords.clock(_state)
	assert_string_starts_with(words, "Day 1: 60 s\n")
	assert_string_contains(words, "%d foes from the " % _state.raid.size())


func test_by_night_the_clock_counts_the_foes_left() -> void:
	StrongholdKit.do(_state, StrongholdCommand.start_night())
	var left := _state.foes.size() + _state.raid.size()
	assert_eq(StrongholdWords.clock(_state), "Night 1 of 10\n%d foes left" % left)


func test_an_offer_gives_the_price_or_the_reason_against_it() -> void:
	var site := StrongholdKit.site_for(_state, &"spoolGuard")
	assert_eq(StrongholdWords.offer(_state, site, &"spoolGuard"), "Spool Guard\nBuild for 40")
	StrongholdKit.do(_state, StrongholdCommand.build(site.id, &"spoolGuard"))
	assert_eq(
		StrongholdWords.offer(_state, site, &"spoolGuard"), "Spool Guard\nUpgrade the castle first"
	)
	_state.castle.level = 3
	site.level = 3
	assert_eq(StrongholdWords.offer(_state, site, &"spoolGuard"), "Spool Guard\nFully upgraded")


func test_a_raid_from_three_sides_names_them_all() -> void:
	_state.raid.clear()
	for cave: int in [0, 2, 3]:
		_state.raid.append(StrongholdRaid.of(&"scrapGoblin", cave, 0.0))
	assert_eq(StrongholdWords.raid(_state), "3 foes from the west, north and east")
