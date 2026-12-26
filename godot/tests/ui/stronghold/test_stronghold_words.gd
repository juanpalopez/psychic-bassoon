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


func test_a_button_gives_the_price_or_the_reason_against_it() -> void:
	assert_eq(StrongholdWords.new_building(_state, &"spoolGuard"), "Spool\nGuard\n%d" % _cost(0))
	var site := StrongholdKit.put(_state, &"spoolGuard")
	assert_eq(StrongholdWords.upgrade(_state, site), "Spool Guard\nUpgrade the castle first")
	_state.castle.level = 3
	assert_eq(StrongholdWords.upgrade(_state, site), "Spool Guard\nUpgrade for %d" % _cost(1))
	site.level = 3
	assert_eq(StrongholdWords.upgrade(_state, site), "Spool Guard\nFully upgraded")


func _cost(level: int) -> int:
	return StrongholdBuildings.RULES.BUILDINGS[&"spoolGuard"].cost[level]


func test_a_wall_says_how_many_pieces_grow() -> void:
	_state.castle.level = 2
	var line := StrongholdKit.wall_line(_state, Rect2i(30, 25, 3, 1))
	var cost: int = 3 * StrongholdBuildings.RULES.BUILDINGS[&"wall"].cost[1]
	var words := StrongholdWords.upgrade(_state, line[0])
	assert_eq(words, "Wall, 3 pieces\nUpgrade for %d" % cost)


func test_a_raid_from_three_sides_names_them_all() -> void:
	_state.raid.clear()
	for cave: int in [0, 2, 3]:
		_state.raid.append(StrongholdRaid.of(&"scrapGoblin", cave, 0.0))
	assert_eq(StrongholdWords.raid(_state), "3 foes from the west, north and east")
