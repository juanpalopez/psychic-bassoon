## The menu's way into the stronghold greybox. It shows with the rest of the menu.
extends Button

const SCENE := "res://stronghold.tscn"


func _ready() -> void:
	visible = false
	(get_node("../MenuButton") as Button).toggled.connect(func(on: bool) -> void: visible = on)
	pressed.connect(func() -> void: get_tree().change_scene_to_file(SCENE))
