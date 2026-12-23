## One Theme sets the HUD's look; scenes and scripts hold no colours or sizes.
extends GutTest

const THEME_PATH := "res://ui/hud_theme.tres"


func test_the_theme_sets_fonts_buttons_labels_and_panels() -> void:
	var theme := load(THEME_PATH) as Theme
	assert_not_null(theme)
	assert_gt(theme.default_font_size, 0)
	for state in ["normal", "hover", "pressed", "disabled"]:
		assert_true(theme.has_stylebox(state, "Button"), state)
	assert_true(theme.has_color("font_color", "Label"))
	assert_true(theme.has_color("font_color", "Button"))
	assert_true(theme.has_stylebox("panel", "PanelContainer"))


func test_every_hud_control_uses_the_theme() -> void:
	var main := (load("res://main.tscn") as PackedScene).instantiate()
	add_child_autofree(main)
	var theme := load(THEME_PATH) as Theme
	for child in main.get_node("Hud").get_children():
		if child is Control:
			assert_eq((child as Control).theme, theme, child.name)


func test_the_hud_scene_has_no_overrides() -> void:
	var text := FileAccess.get_file_as_string("res://main.tscn")
	assert_false(text.contains("theme_override"), "overrides in main.tscn")


func test_ui_scripts_hold_no_colours_or_font_sizes() -> void:
	for file in DirAccess.get_files_at("res://ui"):
		if not file.ends_with(".gd"):
			continue
		var text := FileAccess.get_file_as_string("res://ui/" + file)
		assert_false(text.contains("add_theme_font_size_override"), file)
		assert_false(text.contains("add_theme_color_override"), file)
		assert_false(text.contains("Color("), file)


func test_the_corner_cards_are_slim_inside_their_tap_rect() -> void:
	var theme := load(THEME_PATH) as Theme
	assert_gte(HudLayout.TAP * 0.54, 44.0, "44 pt on the phone")
	assert_lt(HudLayout.CARD, HudLayout.TAP)
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var box := theme.get_stylebox(state, "CornerButton") as StyleBoxFlat
		# negative expand margins draw the card inside the control
		var width := HudLayout.TAP + box.expand_margin_left + box.expand_margin_right
		var height := HudLayout.TAP + box.expand_margin_top + box.expand_margin_bottom
		assert_eq(Vector2(width, height), Vector2.ONE * HudLayout.CARD, state)
		assert_eq(box.expand_margin_top, -HudLayout.EDGE, "%s: cards line up with the bar" % state)
	assert_eq(theme.get_type_variation_base("SpeedButton"), &"CornerButton")


func test_the_minimap_is_dark_with_a_pale_road_and_a_frame() -> void:
	var theme := load(THEME_PATH) as Theme
	var ground := theme.get_color("paper", "Minimap")
	assert_eq(ground.a, 1.0, "not a pale sheet over the board")
	assert_lt(ground.get_luminance(), 0.4)
	assert_gt(theme.get_color("road", "Minimap").get_luminance(), 0.75)
	assert_gt(theme.get_color("view", "Minimap").get_luminance(), 0.75, "a ring on dark ground")
	assert_true(theme.has_color("tower", "Minimap"))
	assert_true(theme.has_stylebox("frame", "Minimap"))


func test_the_minimaps_view_ring_stands_out_from_the_road() -> void:
	var theme := load(THEME_PATH) as Theme
	var edge := theme.get_color("view_edge", "Minimap")
	for behind in ["road", "view"]:
		var one := edge.srgb_to_linear().get_luminance() + 0.05
		var two := theme.get_color(behind, "Minimap").srgb_to_linear().get_luminance() + 0.05
		assert_gte(maxf(one, two) / minf(one, two), 4.5, "against the %s" % behind)
