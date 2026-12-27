## The sweeps of the layout and its stitch over the seeds 1..3000, which `test_valley_layout.gd`
## and `test_valley_layout_late_seeds.gd` each run half of (#751).
class_name ValleySweepKit
extends GutTest

## A layout is drawn and stitched until one passes (about a second a seed), so the sweeps sample
## the seeds.
const SWEEP_STEP := 10
const STITCH_STEP := 10

var _cache := ValleyCache.new()


func _check_layouts(first: int, last: int) -> void:
	for seed in range(first, last + 1, SWEEP_STEP):
		var layout := _cache.layout(seed)
		assert_not_null(layout, "seed %d" % seed)
		if layout == null:
			continue
		assert_eq(layout.problems().size(), 0, "seed %d" % seed)
		var covered := 0
		for index in 6:
			var slot := layout.slots[index]
			covered += slot.rect.size.x * slot.rect.size.y
			if index < 5:
				var next := layout.slots[index + 1]
				assert_eq((next.entry - slot.exit).length_squared(), 1, "gate, seed %d" % seed)
				assert_true(slot.rect.has_point(slot.exit) and next.rect.has_point(next.entry))
				assert_false(slot.rect.has_point(next.entry), "gate off the border, seed %d" % seed)
			for other in range(index + 1, 6):
				assert_false(slot.rect.intersects(layout.slots[other].rect), "overlap")
			for cell in RoadSpline.build(slot.spine).cells:
				assert_true(slot.rect.has_point(cell), "spine, seed %d" % seed)
		assert_eq(covered, 40 * 24, "tiling, seed %d" % seed)


func _check_stitches(first: int, last: int) -> void:
	for seed in range(first, last + 1, STITCH_STEP):
		_stitch_problems(seed)


func _stitch_problems(seed: int) -> void:
	var layout := _cache.layout(seed)
	var map := ValleyStitcher.build(seed, 40, 24, ValleyLayout.sections(), layout)
	assert_not_null(map, "seed %d" % seed)
	if map == null:
		return
	for index in map.path.size() - 1:
		assert_eq((map.path[index + 1] - map.path[index]).length_squared(), 1, "seed %d" % seed)
	assert_eq(map.path[0].x, 0)
	assert_true(map.heartstone.has_point(map.path[map.path.size() - 1]))
	# one curve per route: the main road and, once the Ancient Fold has its feeder, the second
	assert_eq(map.route_curves.size(), map.routes.size())
	assert_eq(
		map.river.size(),
		layout.slots.reduce(
			func(sum: int, slot: ValleyPlan.Slot) -> int: return sum + slot.river.size(), 0
		)
	)
