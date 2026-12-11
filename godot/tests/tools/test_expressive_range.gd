## The pure helpers of the expressive-range report (#568).
extends GutTest

const RANGE := preload("res://tools/expressive_range.gd")


func _cells(points: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for p in points:
		out.append(Vector2i(p[0], p[1]))
	return out


func test_shape_hash_is_equal_for_equal_cells_and_differs_otherwise() -> void:
	var a := _cells([[0, 0], [1, 0], [2, 1]])
	var b := _cells([[0, 0], [1, 0], [2, 1]])
	var c := _cells([[0, 0], [1, 0], [2, 2]])
	assert_eq(RANGE.shape_hash(a), RANGE.shape_hash(b))
	assert_ne(RANGE.shape_hash(a), RANGE.shape_hash(c))


func test_longest_straight_counts_steps_in_one_direction() -> void:
	var cells := _cells([[0, 0], [1, 0], [2, 0], [3, 0], [3, 1], [4, 1]])
	assert_eq(RANGE.longest_straight(cells), 3)
	assert_eq(RANGE.longest_straight(_cells([[0, 0]])), 1)
	assert_eq(RANGE.longest_straight(_cells([])), 0)


func test_sequence_key_joins_segment_names() -> void:
	var names: Array[StringName] = [&"a", &"b"]
	assert_eq(RANGE.sequence_key(names), "a,b")


func test_tally_counts_each_key() -> void:
	var counts := {}
	RANGE.tally(counts, "x")
	RANGE.tally(counts, "x")
	RANGE.tally(counts, "y")
	assert_eq(counts, {"x": 2, "y": 1})


func test_histogram_buckets_by_width_and_sorts_keys() -> void:
	var h: Dictionary = RANGE.histogram([3.0, 9.0, 11.0, 25.0], 10.0)
	assert_eq(h, {0: 2, 10: 1, 20: 1})
	assert_eq(h.keys(), [0, 10, 20])


func test_mean_and_max_of_empty_are_zero() -> void:
	assert_eq(RANGE.mean([]), 0.0)
	assert_eq(RANGE.maximum([]), 0.0)
	assert_eq(RANGE.mean([1.0, 3.0]), 2.0)
	assert_eq(RANGE.maximum([1.0, 3.0]), 3.0)


func test_measure_a_fixed_seed_is_reproducible_and_complete() -> void:
	var a: Dictionary = RANGE.measure(7)
	var b: Dictionary = RANGE.measure(7)
	assert_false(a.is_empty())
	assert_eq(a["main_hash"], b["main_hash"])
	assert_eq(a["sequence"], b["sequence"])
	assert_eq(a["road_length"], b["road_length"])
	assert_gt(a["sockets"], 0)
	assert_gt(a["longest_straight"], 0)
	assert_true(a["diagonal_share"] >= 0.0 and a["diagonal_share"] <= 1.0)


func test_measure_pins_the_layout_valley_of_seed_seven() -> void:
	var r: Dictionary = RANGE.measure(7)
	assert_eq(r["main_hash"], "13d1103205af")
	assert_eq(r["lower_hash"], "dc699823e812")
	assert_ne(r["main_hash"], r["lower_hash"], "the lower lane is a route of its own")
	assert_eq(r["sockets"], 26)
	assert_eq(r["road_length"], 81)
	assert_eq(r["sequence"], "sweep,sweep,bridge,sweep,ridge_wrap,landmark,landmark")
	assert_eq(r["lane_sequence"], "sweep,bridge,sweep")
