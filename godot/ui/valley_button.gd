## The menu's switch between the normal game and the winning-back prototype.
class_name ValleyButton
extends Button

const TOP := 488.0


func _init() -> void:
	theme = preload("res://ui/hud_theme.tres")
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -314.0
	offset_right = -HudLayout.EDGE
	offset_top = TOP
	offset_bottom = TOP + HudLayout.ROW
	visible = false


func show_mode(valley: bool) -> void:
	text = "Play the normal game" if valley else "Win back the valley"
