## The Prism Spire's motion follows its beam: it wakes at once, turns while it holds a foe,
## bridges the tick without a lock after a kill, and runs down to rest where its bobbins show.
extends GutTest

const POSE := 1.0 / SpireMotion.FPS + 1e-6


func _play(motion: SpireMotion, poses: int, locked: bool) -> void:
	for i in poses:
		motion.advance(POSE, locked)


func test_it_starts_asleep_with_its_crystal_sunk_and_dark() -> void:
	var motion := SpireMotion.new()
	_play(motion, 5, false)
	assert_eq([motion.sunk, motion.light, motion.turn], [1.0, 0.0, 0.0])


func test_it_wakes_in_the_same_frame_as_the_beam() -> void:
	var motion := SpireMotion.new()
	motion.advance(0.001, true)
	assert_eq(motion.light, 1.0)
	assert_lt(motion.sunk, 1.0)
	_play(motion, 1, true)
	assert_gt(motion.jump, 0.0, "the crystal pops past its place")
	_play(motion, 3, true)
	assert_eq([motion.sunk, motion.jump, motion.stretch], [0.0, 0.0, 1.0])


func test_at_work_it_turns_a_round_in_a_second_and_a_half() -> void:
	var motion := SpireMotion.new()
	_play(motion, 6, true)
	var before := motion.turn
	_play(motion, 18, true)
	assert_almost_eq(motion.turn, before, 1e-3)
	motion.advance(POSE, true)
	assert_almost_eq(motion.turn, fposmod(before + SpireMotion.SPIN, 360.0), 1e-3)


func test_a_gap_between_two_foes_restarts_nothing() -> void:
	var motion := SpireMotion.new()
	_play(motion, 8, true)
	var before := motion.turn
	_play(motion, SpireMotion.HOLD - 1, false)
	_play(motion, 1, true)
	assert_eq(motion.mode, SpireMotion.Mode.AWAKE)
	assert_eq(motion.jump, 0.0, "no second pop")
	assert_almost_eq(
		motion.turn, fposmod(before + SpireMotion.SPIN * SpireMotion.HOLD, 360.0), 1e-3
	)


func test_without_a_foe_it_runs_down_to_its_resting_angle() -> void:
	for poses in range(3, 24):
		var motion := SpireMotion.new()
		_play(motion, poses, true)
		_play(motion, 24, false)
		assert_eq(motion.mode, SpireMotion.Mode.ASLEEP, "after %d poses" % poses)
		assert_eq([motion.sunk, motion.light], [1.0, 0.0])
		assert_eq(fmod(motion.turn, SpireMotion.HOME_STEP), 0.0, "at a quarter")


func test_the_button_never_jumps_from_waking_to_sleep_and_through_a_nap() -> void:
	for poses in range(1, 41):
		var motion := SpireMotion.new()
		_play(motion, poses, true)
		var before := motion.turn
		var most := 0.0
		for i in 24 + SpireMotion.NAP * 2:
			_play(motion, 1, false)
			most = maxf(most, absf(wrapf(motion.turn - before, -180.0, 180.0)))
			before = motion.turn
		assert_lt(most, SpireMotion.SPIN * 1.25, "after %d poses" % poses)


func test_the_run_down_turns_at_most_a_quarter_faster_and_ends_on_a_quarter() -> void:
	for from in range(0, 360, 7):
		var poses := SpireMotion.slow_down(float(from))
		var sum := float(from)
		for degrees in poses:
			assert_between(degrees, 0.0, SpireMotion.SPIN * 1.25)
			sum += degrees
		var off := fposmod(sum + 1.0, SpireMotion.HOME_STEP) - 1.0
		assert_almost_eq(off, 0.0, 1e-3, "from %d" % from)


func test_a_foe_during_the_run_down_wakes_it_again() -> void:
	var motion := SpireMotion.new()
	_play(motion, 8, true)
	_play(motion, SpireMotion.HOLD + 4, false)
	assert_eq(motion.mode, SpireMotion.Mode.STOPPING)
	motion.advance(0.001, true)
	assert_eq([motion.mode, motion.light], [SpireMotion.Mode.AWAKE, 1.0])
