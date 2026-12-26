## What the balance tool reports (#682): the time limit, the median lengths and the Heartstone
## health lost to each foe type.
extends GutTest

const PROFILES := preload("res://content/bot_profiles.gd")
const RULES := preload("res://content/game_rules.gd")
const TICKS_PER_MINUTE := RULES.TICK_RATE * 60


func _args(args: Array[String]) -> Dictionary:
	return BalanceArgs.parse(PackedStringArray(args))


func _idle_profile() -> Dictionary:
	var profile: Dictionary = PROFILES.PROFILES["mix"].duplicate(true)
	profile.build_order = []
	return profile


func _result(minutes: float, won: bool, lost: Dictionary = {}, cut: bool = false) -> Dictionary:
	return {"ticks": int(minutes * TICKS_PER_MINUTE), "won": won, "lost": lost, "cut": cut}


func test_the_default_time_limit_is_far_above_a_normal_game() -> void:
	var out := _args([])
	assert_eq(out.minutes, BalanceArgs.DEFAULT_MINUTES)
	assert_gt(out.minutes * TICKS_PER_MINUTE, BotRunner.DEFAULT_MAX_TICKS * 3)


func test_the_time_limit_is_an_option() -> void:
	assert_eq(_args(["--minutes=45"]).minutes, 45)
	for bad in ["--minutes=0", "--minutes=-1", "--minutes=1.5", "--minutes=x", "--minutes="]:
		assert_ne(_args([bad]).error, "", bad)
	assert_string_contains(BalanceArgs.usage(), "--minutes")


func test_the_time_limit_cuts_the_run_and_says_so() -> void:
	var run := BalanceBoard.play_for_args(
		_args(["--board=layout", "--minutes=1"]), 1, _idle_profile()
	)
	assert_eq(run.ticks, TICKS_PER_MINUTE)
	assert_true(run.cut)


func test_a_run_that_reaches_its_waves_is_not_cut() -> void:
	var run := BalanceBoard.play_for_args(
		_args(["--board=layout", "--waves=1"]), 1, _idle_profile()
	)
	assert_false(run.cut)


func test_the_health_lost_by_type_adds_up_to_what_the_heartstone_lost() -> void:
	# a bot that builds nothing loses, so the last leaks overshoot an empty Heartstone
	var run := BalanceBoard.play_for_args(_args(["--board=layout"]), 1, _idle_profile())
	assert_true(run.over)
	assert_false(run.cut)
	var total := 0
	for type in run.lost:
		total += run.lost[type]
	assert_eq(total, RULES.START_HEARTSTONE_HEALTH - run.heartstone_health)


func test_a_leak_takes_no_more_health_than_is_left() -> void:
	var lost := {}
	var left := BalanceReport.count_loss(lost, 3, "corrugatedOrc", 2)
	left = BalanceReport.count_loss(lost, left, "cardboardGolem", 6)
	left = BalanceReport.count_loss(lost, left, "razorMoth", 1)
	assert_eq(left, 0)
	assert_eq(lost, {"corrugatedOrc": 2, "cardboardGolem": 1})


func test_the_median_of_an_odd_even_and_empty_list() -> void:
	assert_eq(BalanceReport.median([5.0, 1.0, 3.0]), 3.0)
	assert_eq(BalanceReport.median([4.0, 1.0, 3.0, 2.0]), 2.5)
	assert_eq(BalanceReport.median([]), 0.0)


func test_the_summary_counts_all_games_and_the_won_ones() -> void:
	var out := (
		BalanceReport
		. summary(
			[
				_result(20.0, false, {"razorMoth": 3}),
				_result(40.0, true, {"razorMoth": 1, "scrapGoblin": 2}),
				_result(50.0, true, {}, true),
			]
		)
	)
	assert_eq(out.games, 3)
	assert_eq(out.minutes, 40.0)
	assert_eq(out.won, 2)
	assert_eq(out.won_minutes, 45.0)
	assert_eq(out.cut, 1)
	assert_eq(out.lost.razorMoth, 4)
	assert_eq(out.lost.scrapGoblin, 2)
	assert_eq(out.lost.corrugatedOrc, 0, "a foe that took nothing is still listed")


func test_the_summary_lines_give_the_medians_and_the_share_of_each_foe() -> void:
	var lines := BalanceReport.summary_lines(
		"mix", [_result(30.0, false, {"razorMoth": 3, "scrapGoblin": 1})]
	)
	var text := "\n".join(lines)
	assert_string_contains(text, "median 30.0 minutes")
	assert_string_contains(text, "0 won")
	assert_string_contains(text, "won median none")
	assert_string_contains(text, "razorMoth 3 (75%)")
	assert_string_contains(text, "corrugatedOrc 0 (0%)")


func test_a_row_lists_what_each_foe_took() -> void:
	assert_eq(BalanceReport.lost_cell({}), "-")
	assert_eq(
		BalanceReport.lost_cell({"razorMoth": 2, "scrapGoblin": 1}), "scrapGoblin:1,razorMoth:2"
	)


func test_a_cut_game_that_was_not_won_counts_in_the_median_of_all_games_only() -> void:
	var out := BalanceReport.summary(
		[_result(10.0, true), _result(20.0, false), _result(120.0, false, {}, true)]
	)
	assert_eq(out.minutes, 20.0)
	assert_eq(out.won_minutes, 10.0)
	assert_eq(out.cut, 1)


func test_a_foe_type_the_content_does_not_list_is_counted_and_shown() -> void:
	var out := BalanceReport.summary([_result(1.0, false, {"glueOoze": 2})])
	assert_eq(out.lost.glueOoze, 2)
	assert_eq(BalanceReport.lost_cell({"glueOoze": 2, "razorMoth": 1}), "razorMoth:1,glueOoze:2")
