## The health bars over the foes: the pure rules (when a bar shows, its width and colour) and
## the one MultiMesh that draws them all.
extends GutTest


func test_a_bar_is_hidden_at_full_hp_and_for_dying_foes() -> void:
	assert_false(FoeBars.is_shown(20.0, 20.0, true), "full hp")
	assert_false(FoeBars.is_shown(25.0, 20.0, true), "above full hp")
	assert_true(FoeBars.is_shown(19.0, 20.0, true))
	assert_false(FoeBars.is_shown(0.0, 20.0, true), "no hp left")
	assert_false(FoeBars.is_shown(10.0, 20.0, false), "dying")
	assert_false(FoeBars.is_shown(5.0, 0.0, true), "no max hp")


func test_the_share_is_hp_over_max_hp_clamped() -> void:
	assert_eq(FoeBars.share(5.0, 20.0), 0.25)
	assert_eq(FoeBars.share(-3.0, 20.0), 0.0)
	assert_eq(FoeBars.share(30.0, 20.0), 1.0)
	assert_eq(FoeBars.share(1.0, 0.0), 0.0)


func test_fill_width_shrinks_with_the_share() -> void:
	assert_eq(FoeBars.fill_width(1.0, 0.8), 0.8)
	assert_eq(FoeBars.fill_width(0.5, 0.8), 0.4)
	assert_eq(FoeBars.fill_width(0.0, 0.8), 0.0)
	assert_eq(FoeBars.fill_width(2.0, 0.8), 0.8, "clamped")


func test_the_boss_bar_is_larger() -> void:
	var small := FoeBars.bar_size("scrapGoblin")
	var big := FoeBars.bar_size("cardboardGolem")
	assert_gt(big.x, small.x)
	assert_gt(big.y, small.y)


## The WCAG contrast ratio of two sRGB colours, the lighter first or second.
func _contrast(a: Color, b: Color) -> float:
	var one := a.srgb_to_linear().get_luminance() + 0.05
	var two := b.srgb_to_linear().get_luminance() + 0.05
	return maxf(one, two) / minf(one, two)


func test_foes_are_red_and_the_hero_and_guards_teal() -> void:
	for foe in ["scrapGoblin", "corrugatedOrc", "cardboardGolem"]:
		assert_eq(FoeBars.fill_colour(foe), FoeBars.FOE_COLOUR, foe)
	for ally in [FoeBars.HERO, FoeBars.GUARD]:
		assert_eq(FoeBars.fill_colour(ally), FoeBars.ALLY_COLOUR, ally)
	assert_gt(FoeBars.FOE_COLOUR.r, FoeBars.FOE_COLOUR.g * 2.0, "red")
	assert_gt(FoeBars.ALLY_COLOUR.g, FoeBars.ALLY_COLOUR.r * 2.0, "teal")
	assert_gt(FoeBars.ALLY_COLOUR.b, FoeBars.ALLY_COLOUR.r * 2.0, "teal")
	for fill in [FoeBars.FOE_COLOUR, FoeBars.ALLY_COLOUR]:
		assert_gte(_contrast(fill, FoeBars.TRACK_COLOUR), 4.5, "%s on the track" % fill)
	assert_gte(_contrast(FoeBars.OUTLINE_COLOUR, FoeBars.TRACK_COLOUR), 4.5, "a seen outline")


func test_all_bars_are_one_multimesh_with_one_quad_each() -> void:
	var bars := FoeBars.new()
	add_child_autofree(bars)
	bars.begin()
	bars.add(Vector3(1, 2, 3), 0.5, "scrapGoblin")
	bars.add(Vector3(4, 2, 3), 0.25, "cardboardGolem")
	bars.finish()
	assert_eq(bars.multimesh.visible_instance_count, 2, "track and fill share a quad")
	assert_eq(bars.drawn_colour(0), FoeBars.FOE_COLOUR)
	assert_eq(bars.bar_count(), 2)
	var inner := FoeBars.bar_size("scrapGoblin").x - 2.0 * FoeBars.BORDER
	assert_eq(bars.drawn_fill_width(0), FoeBars.fill_width(0.5, inner))
	assert_gt(bars.drawn_fill_width(1), 0.0)
	assert_gt(bars.drawn_position(0).y, 2.0, "above the head")


func test_a_bar_keeps_a_readable_size_on_screen_at_every_zoom() -> void:
	var size := FoeBars.bar_size("scrapGoblin")
	# canvas pixels per cell: far past the overview, the overview, mid and the closest zoom
	for ppc: float in [10.0, 28.0, 60.0, 110.0, 300.0]:
		var drawn := FoeBars.drawn_size(size, ppc) * ppc
		assert_between(drawn.x, FoeBars.MIN_PIXELS.x, FoeBars.MAX_PIXELS.x, "width at %s" % ppc)
		assert_between(drawn.y, FoeBars.MIN_PIXELS.y, FoeBars.MAX_PIXELS.y, "height at %s" % ppc)


func test_the_fill_is_tall_enough_to_read_at_the_smallest_size() -> void:
	assert_gte(FoeBars.MIN_PIXELS.y - 2.0 * FoeBars.OUTLINE_PIXELS, 4.0)


func test_between_the_limits_a_bar_is_its_size_in_the_world() -> void:
	var size := FoeBars.bar_size("scrapGoblin")
	var drawn := FoeBars.drawn_size(size, 66.0)
	assert_almost_eq(drawn.x, size.x, 1e-6)
	assert_almost_eq(drawn.y, size.y, 1e-6)


func test_a_boss_bar_stays_wider_than_a_foes_at_the_limits() -> void:
	for ppc: float in [10.0, 300.0]:
		var foe := FoeBars.drawn_size(FoeBars.bar_size("scrapGoblin"), ppc)
		var boss := FoeBars.drawn_size(FoeBars.bar_size("cardboardGolem"), ppc)
		assert_gt(boss.x, foe.x * 1.5, "at %s" % ppc)


func test_without_a_camera_a_bar_is_its_size_in_the_world() -> void:
	var size := FoeBars.bar_size(FoeBars.GUARD)
	assert_eq(FoeBars.drawn_size(size, 0.0), size)


func test_begin_clears_and_extra_bars_are_dropped() -> void:
	var bars := FoeBars.new()
	add_child_autofree(bars)
	bars.begin()
	for i in FoeBars.MAX_BARS + 5:
		bars.add(Vector3.ZERO, 0.5, "scrapGoblin")
	bars.finish()
	assert_eq(bars.bar_count(), FoeBars.MAX_BARS)
	bars.begin()
	bars.finish()
	assert_eq(bars.multimesh.visible_instance_count, 0)
