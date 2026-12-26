## Godot's importer thins an animation's keys by default, which moves a model off the poses
## Blender baked, so an animated GLB imports with that optimizer off.
extends GutTest

const MODELS := "res://assets/models"
const SETTING := "optimizer/enabled"
## The animated models that still import with the optimizer on. Take one off once it is turned
## off and the model looked at; add none.
const EXCEPTIONS := [
	"enemies/corrugated_orc.glb",
	"enemies/scrap_goblin.glb",
	"heroes/camp_cook.glb",
	"heroes/knight_of_cardboard.glb",
	"towers/guard_tent.glb",
	"towers/kitchen_mess_tent.glb",
	"towers/spool_guard.glb",
	"towers/thimble_mortar.glb",
	"units/guard.glb",
]


func _files(folder: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".glb.import"):
			out.append(folder.path_join(file.trim_suffix(".import")))
	for inner in DirAccess.get_directories_at(folder):
		out.append_array(_files(folder.path_join(inner)))
	return out


func _is_animated(path: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(path)
	var header: Dictionary = JSON.parse_string(
		bytes.slice(20, 20 + bytes.decode_u32(12)).get_string_from_utf8()
	)
	return header.has("animations")


func _keeps_every_key(path: String) -> bool:
	var config := ConfigFile.new()
	assert_eq(config.load(path + ".import"), OK, path)
	var nodes: Dictionary = config.get_value("params", "_subresources", {}).get("nodes", {})
	for node: String in nodes:
		if nodes[node].get(SETTING, true) == false:
			return true
	return false


func test_every_animated_model_imports_with_the_optimizer_off() -> void:
	var thinned: Array[String] = []
	var seen := 0
	for path in _files(MODELS):
		if _is_animated(path):
			seen += 1
			if not _keeps_every_key(path):
				thinned.append(path.trim_prefix(MODELS + "/"))
	assert_gt(seen, 0)
	# as text, so a failure names the model
	var added := thinned.filter(func(path: String) -> bool: return not path in EXCEPTIONS)
	var stale := EXCEPTIONS.filter(func(path: String) -> bool: return not path in thinned)
	assert_eq(", ".join(added), "", "imports with the optimizer on: turn it off")
	assert_eq(", ".join(stale), "", "no longer an exception: take it off the list")
