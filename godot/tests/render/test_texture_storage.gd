## Colour textures are stored lossy, so that a new model or picture does not make the game's
## download larger unnoticed (#708).
extends GutTest

const PAPER := "res://assets/textures/paper"
const MODELS := "res://assets/models"
const LOSSY := 1
const QUALITY := 0.9
## Numbers for the shaders, not a picture: lossy storage would change them.
const DATA := ["paper_noise.png.import"]


func test_the_paper_pictures_are_stored_lossy() -> void:
	var checked := 0
	for file in DirAccess.get_files_at(PAPER):
		if not file.ends_with(".import") or file in DATA:
			continue
		var settings := ConfigFile.new()
		assert_eq(settings.load(PAPER.path_join(file)), OK, file)
		assert_eq(settings.get_value("params", "compress/mode"), LOSSY, file)
		assert_eq(settings.get_value("params", "compress/lossy_quality"), QUALITY, file)
		checked += 1
	assert_gt(checked, 0)


func test_no_model_holds_a_lossless_map() -> void:
	var maps := 0
	for folder in DirAccess.get_directories_at(MODELS):
		for file in DirAccess.get_files_at(MODELS.path_join(folder)):
			if not file.ends_with(".glb"):
				continue
			for map in _maps_of(MODELS.path_join(folder).path_join(file)):
				# a map the importer extracts (its default for a new model) is lossless too
				assert_true(
					map is PortableCompressedTexture2D,
					(
						"%s: set gltf/embedded_image_handling to 3 and " % file
						+ "import_script/path to tools/compress_model_textures.gd"
					)
				)
				maps += 1
	assert_gt(maps, 0)


func _maps_of(path: String) -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	var scene: Node = (load(path) as PackedScene).instantiate()
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and material.albedo_texture != null:
				out.append(material.albedo_texture)
	scene.free()
	return out
