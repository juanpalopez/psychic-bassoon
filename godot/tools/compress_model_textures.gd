## Import script for models with a painted map: stores the map as lossy WebP inside the scene.
## The importer keeps embedded images lossless, which made each map several times larger in the
## game file than in its GLB. Set it as `import_script/path` in the model's `.import` file.
@tool
extends EditorScenePostImport

const QUALITY := 0.9
## Models whose map gets mipmaps: a map inside a GLB arrives with none, and the Knight's
## stitches sparkle at game size without them.
const MIPMAPPED: Array[String] = ["res://assets/models/heroes/knight_of_cardboard.glb"]


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and material.albedo_texture is ImageTexture:
				material.albedo_texture = _compressed(
					material.albedo_texture, get_source_file() in MIPMAPPED
				)
	return scene


func _compressed(texture: Texture2D, mipmaps: bool) -> PortableCompressedTexture2D:
	var image := texture.get_image()
	if mipmaps:
		image.generate_mipmaps()
	var out := PortableCompressedTexture2D.new()
	out.create_from_image(image, PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, QUALITY)
	return out
