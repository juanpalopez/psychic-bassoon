## Import script for models with a painted map: stores the map as lossy WebP inside the scene.
## The importer keeps embedded images lossless, which made each map several times larger in the
## game file than in its GLB. Set it as `import_script/path` in the model's `.import` file.
@tool
extends EditorScenePostImport

const QUALITY := 0.9


func _post_import(scene: Node) -> Object:
	for node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for surface in mesh.get_surface_count():
			var material := mesh.surface_get_material(surface) as BaseMaterial3D
			if material != null and material.albedo_texture is ImageTexture:
				material.albedo_texture = _compressed(material.albedo_texture)
	return scene


func _compressed(texture: Texture2D) -> PortableCompressedTexture2D:
	var out := PortableCompressedTexture2D.new()
	out.create_from_image(
		texture.get_image(), PortableCompressedTexture2D.COMPRESSION_MODE_LOSSY, false, QUALITY
	)
	return out
