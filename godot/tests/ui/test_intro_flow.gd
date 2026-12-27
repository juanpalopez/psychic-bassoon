## The intro wave as a sequence of steps, each moved on by something the player does.
extends GutTest

const GUIDE := preload("res://content/guide.gd")


func _flow() -> IntroFlow:
	var flow := IntroFlow.new()
	flow.start()
	return flow


func test_it_starts_on_the_goal_step() -> void:
	var flow := _flow()
	assert_true(flow.is_active())
	assert_eq(flow.step(), IntroFlow.Step.GOAL)
	assert_eq(flow.text(), GUIDE.INTRO.goal.text)


func test_each_step_moves_on_by_its_own_event() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.NEXT)
	assert_eq(flow.step(), IntroFlow.Step.PICK_SOCKET)
	assert_true(flow.highlights_sockets())
	flow.notify(IntroFlow.Event.SOCKET_SELECTED)
	assert_eq(flow.step(), IntroFlow.Step.PICK_TOWER)
	assert_false(flow.highlights_sockets())
	flow.notify(IntroFlow.Event.TOWER_BUILT)
	assert_eq(flow.step(), IntroFlow.Step.SELECT_HERO)
	assert_eq(flow.target(), "HeroSelect")
	flow.notify(IntroFlow.Event.HERO_SELECTED)
	assert_eq(flow.step(), IntroFlow.Step.SEND_HERO)
	assert_eq(flow.target(), "")
	flow.notify(IntroFlow.Event.HERO_ORDERED)
	assert_eq(flow.step(), IntroFlow.Step.START_WAVE)
	assert_eq(flow.target(), "LaunchWave")
	flow.notify(IntroFlow.Event.WAVE_LAUNCHED)
	assert_eq(flow.step(), IntroFlow.Step.WATCH)
	flow.notify(IntroFlow.Event.WAVE_CLEARED)
	assert_eq(flow.step(), IntroFlow.Step.DONE)


func test_an_event_for_another_step_does_nothing() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.SOCKET_SELECTED)
	assert_eq(flow.step(), IntroFlow.Step.GOAL, "the goal waits for Next")
	flow.notify(IntroFlow.Event.NEXT)
	flow.notify(IntroFlow.Event.WAVE_CLEARED)
	assert_eq(flow.step(), IntroFlow.Step.PICK_SOCKET)


func test_a_tower_built_early_skips_the_picking_steps() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.NEXT)
	flow.notify(IntroFlow.Event.TOWER_BUILT)
	assert_eq(flow.step(), IntroFlow.Step.SELECT_HERO)


func _at_select_hero(flow: IntroFlow) -> IntroFlow:
	flow.notify(IntroFlow.Event.NEXT)
	flow.notify(IntroFlow.Event.TOWER_BUILT)
	return flow


func test_letting_the_hero_go_returns_to_selecting() -> void:
	var flow := _at_select_hero(_flow())
	flow.notify(IntroFlow.Event.HERO_SELECTED)
	flow.notify(IntroFlow.Event.HERO_LET_GO)
	assert_eq(flow.step(), IntroFlow.Step.SELECT_HERO)


func test_a_hero_already_selected_goes_straight_to_sending() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.HERO_SELECTED)
	_at_select_hero(flow)
	assert_eq(flow.step(), IntroFlow.Step.SEND_HERO)
	var other := IntroFlow.new()
	other.start(true, true)
	_at_select_hero(other)
	assert_eq(other.step(), IntroFlow.Step.SEND_HERO)


func test_an_order_while_asked_to_select_jumps_to_the_wave() -> void:
	var flow := _at_select_hero(_flow())
	flow.notify(IntroFlow.Event.HERO_ORDERED)
	assert_eq(flow.step(), IntroFlow.Step.START_WAVE)


func test_an_order_before_the_tower_changes_nothing() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.NEXT)
	flow.notify(IntroFlow.Event.HERO_SELECTED)
	flow.notify(IntroFlow.Event.HERO_ORDERED)
	flow.notify(IntroFlow.Event.HERO_LET_GO)
	assert_eq(flow.step(), IntroFlow.Step.PICK_SOCKET)
	flow.notify(IntroFlow.Event.TOWER_BUILT)
	assert_eq(flow.step(), IntroFlow.Step.SELECT_HERO)


func test_a_wave_started_during_the_hero_steps_goes_to_watching() -> void:
	for selected in [false, true]:
		var flow := IntroFlow.new()
		flow.start(true, selected)
		_at_select_hero(flow)
		flow.notify(IntroFlow.Event.WAVE_LAUNCHED)
		assert_eq(flow.step(), IntroFlow.Step.WATCH)


func test_a_board_with_no_hero_skips_both_hero_steps() -> void:
	var flow := IntroFlow.new()
	flow.start(false)
	_at_select_hero(flow)
	assert_eq(flow.step(), IntroFlow.Step.START_WAVE)


func test_a_wave_launched_early_goes_to_watching() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.NEXT)
	flow.notify(IntroFlow.Event.WAVE_LAUNCHED)
	assert_eq(flow.step(), IntroFlow.Step.WATCH)


func test_the_last_step_is_closed_with_done_and_finishes_once() -> void:
	var flow := _flow()
	watch_signals(flow)
	for event in [
		IntroFlow.Event.NEXT,
		IntroFlow.Event.SOCKET_SELECTED,
		IntroFlow.Event.TOWER_BUILT,
		IntroFlow.Event.HERO_SELECTED,
		IntroFlow.Event.HERO_ORDERED,
		IntroFlow.Event.WAVE_LAUNCHED,
		IntroFlow.Event.WAVE_CLEARED
	]:
		flow.notify(event)
	assert_true(flow.is_active(), "the closing words wait for Done")
	flow.notify(IntroFlow.Event.NEXT)
	assert_false(flow.is_active())
	flow.notify(IntroFlow.Event.NEXT)
	assert_signal_emit_count(flow, "finished", 1)
	assert_signal_emitted_with_parameters(flow, "finished", [false])


func test_skip_finishes_from_every_step() -> void:
	for steps in range(0, 7):
		var flow := _flow()
		watch_signals(flow)
		var events := [
			IntroFlow.Event.NEXT,
			IntroFlow.Event.SOCKET_SELECTED,
			IntroFlow.Event.TOWER_BUILT,
			IntroFlow.Event.HERO_SELECTED,
			IntroFlow.Event.HERO_ORDERED,
			IntroFlow.Event.WAVE_LAUNCHED
		]
		for i in steps:
			flow.notify(events[i])
		flow.skip()
		assert_false(flow.is_active(), "skipped after %d events" % steps)
		assert_signal_emitted_with_parameters(flow, "finished", [true])


func test_the_next_button_is_offered_only_where_the_player_has_nothing_to_do() -> void:
	var flow := _flow()
	assert_true(flow.offers_next())
	flow.notify(IntroFlow.Event.NEXT)
	assert_false(flow.offers_next(), "on the map the player taps a socket")
	flow.notify(IntroFlow.Event.SOCKET_SELECTED)
	assert_false(flow.offers_next())


func test_every_step_has_words_and_an_idle_flow_has_none() -> void:
	for key in [
		"goal",
		"pick_socket",
		"pick_tower",
		"select_hero",
		"send_hero",
		"start_wave",
		"watch",
		"done"
	]:
		assert_gt(String(GUIDE.INTRO[key].text).length(), 30, key)
	assert_eq(IntroFlow.new().text(), "")


func test_the_bubble_is_small_while_the_player_acts_on_the_map() -> void:
	var flow := _flow()
	assert_false(flow.compact(), "the goal can take the room it needs")
	flow.notify(IntroFlow.Event.NEXT)
	assert_true(flow.compact())
	flow.notify(IntroFlow.Event.SOCKET_SELECTED)
	assert_true(flow.compact())
	assert_false(IntroFlow.new().compact())


func test_a_hero_that_falls_in_a_hero_step_is_not_waited_for() -> void:
	for selected in [false, true]:
		for running in [false, true]:
			var flow := IntroFlow.new()
			flow.start(true, selected)
			_at_select_hero(flow)
			flow.hero_fell(running)
			assert_eq(flow.step(), IntroFlow.Step.WATCH if running else IntroFlow.Step.START_WAVE)


func test_a_hero_down_when_the_tower_is_built_is_not_asked_for() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.NEXT)
	flow.hero_fell(false)
	assert_eq(flow.step(), IntroFlow.Step.PICK_SOCKET)
	flow.notify(IntroFlow.Event.TOWER_BUILT)
	assert_eq(flow.step(), IntroFlow.Step.START_WAVE)


func test_a_hero_that_rose_before_the_tower_gets_its_steps() -> void:
	var flow := _flow()
	flow.notify(IntroFlow.Event.NEXT)
	flow.hero_fell(false)
	flow.notify(IntroFlow.Event.HERO_ROSE)
	flow.notify(IntroFlow.Event.TOWER_BUILT)
	assert_eq(flow.step(), IntroFlow.Step.SELECT_HERO)
