## The slim top row as the game lays it out: its icons, its tap rects and the menu under it.
extends GutTest

const MAIN_SCENE := preload("res://main.tscn")


func _main(size: Vector2i = Vector2i(1280, 720)) -> Node:
	var port := SubViewport.new()
	port.size = size
	add_child_autofree(port)
	var main := MAIN_SCENE.instantiate()
	port.add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	return main


func _rect(main: Node, node: String) -> Rect2:
	return (main.get_node("Hud/" + node) as Control).get_global_rect()


func test_the_stat_icons_are_drawn_at_the_themes_size() -> void:
	var main: Node = await _main()
	var bar := main.get_node("Hud/TopBar") as TopBar
	var size := float(bar.get_theme_constant(&"icon_size", &"Chip"))
	assert_gt(size, 0.0)
	var icons := bar.find_children("*", "TextureRect", true, false)
	assert_eq(icons.size(), 2, "Buttons and Heartstone health")
	for icon: TextureRect in icons:
		assert_gte(icon.size.x, size, "%s is wide enough to see" % icon.tooltip_text)
		assert_gte(icon.size.y, size, "%s is tall enough to see" % icon.tooltip_text)


## A 375 pt tall phone draws the 720 canvas pixels in 375 pt.
func test_a_corner_tap_rect_is_44_pt_on_a_small_phone() -> void:
	assert_gte(HudLayout.TAP * 375.0 / 720.0, 44.0)


func test_the_menu_dropdown_starts_right_under_the_corner_buttons() -> void:
	for width in [1280, 1558]:
		var main: Node = await _main(Vector2i(width, 720))
		(main.get_node("Hud/MenuButton") as Button).button_pressed = true
		await get_tree().process_frame
		var tops: Array[float] = []
		for item in ["Sound", "NextSeed", "TowerGuide", "HowToPlay"]:
			var rect := _rect(main, item)
			tops.append(rect.position.y)
			for corner in ["MenuButton", "SpeedBar"]:
				assert_false(rect.intersects(_rect(main, corner)), "%s and %s" % [item, corner])
		assert_eq(tops.min(), HudLayout.TAP, "no gap but the cards' own")
