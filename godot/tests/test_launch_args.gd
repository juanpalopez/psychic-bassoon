## The desktop flags that choose the strip valley and the seed (#513).
extends GutTest


func test_no_flag_means_no_strip_valley() -> void:
	assert_false(LaunchArgs.strip_valley(PackedStringArray(["--stress=80", "--fps"])))
	assert_false(LaunchArgs.strip_valley(PackedStringArray()))


func test_flag_is_read() -> void:
	assert_true(LaunchArgs.strip_valley(PackedStringArray(["--strip-valley"])))


func test_seed_is_read_or_null() -> void:
	assert_eq(LaunchArgs.seed_value(PackedStringArray(["--seed=7"])), 7)
	assert_eq(LaunchArgs.seed_value(PackedStringArray(["--seed=-3"])), -3)
	assert_null(LaunchArgs.seed_value(PackedStringArray(["--strip-valley"])))
	assert_null(LaunchArgs.seed_value(PackedStringArray(["--seed=abc"])))
	assert_null(LaunchArgs.seed_value(PackedStringArray(["--seed=12345678901234567"])))
	assert_eq(LaunchArgs.seed_value(PackedStringArray(["--seed=1", "--seed=2"])), 2)


func test_layout_is_read_or_empty() -> void:
	assert_eq(LaunchArgs.layout_id(PackedStringArray(["--layout=valley"])), &"valley")
	assert_eq(LaunchArgs.layout_id(PackedStringArray(["--layout=a", "--layout=b"])), &"b")
	assert_eq(LaunchArgs.layout_id(PackedStringArray(["--seed=1"])), &"")
	assert_eq(LaunchArgs.layout_id(PackedStringArray(["--layout="])), &"")


func test_the_phone_check_flags_are_read_natively() -> void:
	var args := PackedStringArray(["--stress=80", "--fps"])
	assert_eq(StressParams.foes(LaunchArgs.value(args, "stress")), 80)
	assert_true(StressParams.fps_on(LaunchArgs.value(args, "fps")))
	assert_null(LaunchArgs.value(args, "tour"))
	assert_null(LaunchArgs.value(PackedStringArray(["--stressed=5"]), "stress"))
	assert_false(StressParams.fps_on(LaunchArgs.value(PackedStringArray(["--fps=0"]), "fps")))
