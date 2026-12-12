## The valley's region rules follow a zone's kit (its role), not its place in the road order
## (#571, `docs/rfcs/2026-12-10-layout-library.md`, section 4).
extends GutTest

const ROUTES := preload("res://content/valley/route_rules.gd")
const SEGMENTS := preload("res://content/valley/segments.gd")
const SHAPE := preload("res://content/valley/layouts/valley.gd")
const SEED := 7


func _layout() -> ValleyLayout:
	return ValleyLayout.generate(SEED, 40, 24)


func test_sections_follow_the_kits_of_the_zones() -> void:
	var data := SHAPE.DATA.duplicate(true)
	var roles: Array[int] = [
		ValleyPlan.Id.HEARTKEEP_APPROACH,
		ValleyPlan.Id.ANCIENT_FOLD,
		ValleyPlan.Id.SUNKEN_MEADOW,
		ValleyPlan.Id.BLUEWATER_CROSSING,
		ValleyPlan.Id.BROKEN_RIDGE,
		ValleyPlan.Id.OUTER_MARCH,
	]
	for index in roles.size():
		data["zones"][index]["role"] = roles[index]
	var sections := ValleyLayout.sections(data)
	assert_eq(sections.size(), 6)
	assert_true(sections[0] is HeartkeepApproachRegion)
	assert_true(sections[1] is AncientFoldRegion)
	assert_true(sections[2] is SunkenMeadowRegion)
	assert_true(sections[3] is BluewaterCrossingRegion)
	assert_true(sections[4] is BrokenRidgeRegion)
	assert_true(sections[5] is OuterMarchRegion)


func test_the_default_sections_are_the_valleys() -> void:
	var sections := ValleyLayout.sections()
	assert_true(sections[0] is OuterMarchRegion)
	assert_true(sections[2] is BluewaterCrossingRegion)
	assert_true(sections[5] is HeartkeepApproachRegion)


func test_the_straight_groups_break_at_each_crossing() -> void:
	var layout := _layout()
	assert_eq(layout.straight_groups(), [[0, 1], [3, 4, 5]] as Array[Array])
	layout.slots[3].role = ValleyPlan.Id.BLUEWATER_CROSSING
	layout.slots[2].role = ValleyPlan.Id.BROKEN_RIDGE
	assert_eq(layout.straight_groups(), [[0, 1, 2], [4, 5]] as Array[Array])


func test_a_dry_zone_is_any_zone_that_is_not_a_crossing() -> void:
	var layout := _layout()
	assert_true(layout.problems().is_empty())
	# the Crossing played as a March: its road wades the river, which a dry zone may not
	layout.slots[ValleyLayout.Region.BLUEWATER_CROSSING].role = ValleyPlan.Id.OUTER_MARCH
	assert_has(layout.problems(), "region 2: the road touches the river")
	layout = _layout()
	# a March played as a Crossing: its road never wades
	layout.slots[0].role = ValleyPlan.Id.BLUEWATER_CROSSING
	assert_has(layout.problems(), "region 0: the road must wade the river in exactly one stretch")


func test_the_allowed_sequences_are_pinned_row_by_row_by_kit() -> void:
	assert_eq(ROUTES.ALLOWED.size(), ValleyPlan.Id.size())
	var rows := {
		ValleyPlan.Id.OUTER_MARCH: [[SEGMENTS.SWEEP], [SEGMENTS.S_BEND]],
		ValleyPlan.Id.BROKEN_RIDGE: [[SEGMENTS.RIDGE_WRAP]],
		ValleyPlan.Id.BLUEWATER_CROSSING: [[SEGMENTS.BRIDGE, SEGMENTS.SWEEP]],
		ValleyPlan.Id.SUNKEN_MEADOW: [[SEGMENTS.S_BEND], [SEGMENTS.SWEEP]],
		ValleyPlan.Id.ANCIENT_FOLD: [[SEGMENTS.LANDMARK]],
		ValleyPlan.Id.HEARTKEEP_APPROACH: [[SEGMENTS.SWEEP], [SEGMENTS.LANDMARK]],
	}
	for kit in rows:
		assert_eq(ROUTES.ALLOWED[kit], rows[kit], "kit %d" % kit)


func test_an_unknown_kit_builds_no_sections() -> void:
	var data := SHAPE.DATA.duplicate(true)
	data["zones"][0]["role"] = 9
	assert_eq(ValleyLayout.sections(data).size(), 0)
	assert_push_error("zone outer_march: 9 is not a kit")
