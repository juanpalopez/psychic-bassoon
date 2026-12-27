extends GutTest

## `distance_to` and `rect_gap` walk the segments in one loop that skips the far ones; they must
## give the very double the segment by segment minimum gives (the layout's sockets hang on it).


## A spline with bends, and a second road appended to it, so one segment is long.
func _curve() -> RoadCurve:
	var curve := RoadSpline.build(
		[Vector2(0.5, 3.5), Vector2(6.5, 3.5), Vector2(8.5, 9.5), Vector2(14.5, 10.5)]
	)
	curve.append_curve(RoadCurve.from_cells([Vector2i(2, 14), Vector2i(3, 14)]))
	return curve


func test_distance_to_is_the_nearest_segment_to_the_bit() -> void:
	var curve := _curve()
	for step_y in 41:
		for step_x in 41:
			var x := float(step_x) / 2.0 - 1.7
			var y := float(step_y) / 2.0 - 1.3
			var nearest := 1.0e15
			for index in curve.xs.size():
				nearest = minf(nearest, curve.segment_gap(index, x, y))
			assert_eq(curve.distance_to(x, y), nearest, "at %s, %s" % [x, y])


func test_rect_gap_is_the_nearest_segment_to_the_bit() -> void:
	var curve := _curve()
	for size in [1, 2]:
		for y in range(-2, 18):
			for x in range(-2, 18):
				var nearest := 1.0e15
				for index in curve.xs.size():
					nearest = minf(nearest, curve.segment_rect_gap(index, x, y, size))
				assert_eq(curve.rect_gap(x, y, size), nearest, "%d at %d, %d" % [size, x, y])


func test_a_single_point_curve_measures_to_that_point() -> void:
	var curve := RoadCurve.from_cells([Vector2i(1, 1)])
	assert_eq(curve.distance_to(4.5, 1.5), 3.0)


func test_rect_gap_within_a_limit_caps_only_the_gaps_beyond_it() -> void:
	var curve := _curve()
	for y in range(-2, 18):
		for x in range(-2, 18):
			var nearest := curve.rect_gap(x, y, 2)
			assert_eq(curve.rect_gap(x, y, 2, 2.0), minf(nearest, 2.0), "at %d, %d" % [x, y])
