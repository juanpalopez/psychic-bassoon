## The foes with a finished model and no clips yet: one mesh with its own painted map.
extends GutTest

const MODELS := preload("res://render/foes_view.gd").MODELS
## Per foe: the fewest and most triangles its model may have.
const TRIANGLES := {"inkShaman": Vector2i(800, 1400)}


func _view() -> FoesView:
	var view := FoesView.new()
	view.spread_enabled = false
	add_child_autofree(view)
	return view


func _arrays(view: FoesView, type: String) -> Array:
	return view.mesh_of(type).surface_get_arrays(0)


## Where on average the points that glow are (the map's glow is marked in the vertex alpha).
func _glow_centre(view: FoesView, type: String) -> Vector3:
	var arrays := _arrays(view, type)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var sum := Vector3.ZERO
	var count := 0
	for i in points.size():
		if colours[i].a < 0.99:
			sum += points[i]
			count += 1
	assert_gt(count, 0, type + " has something that glows")
	return sum / maxi(count, 1)


func test_each_still_is_one_mesh_in_the_triangle_budget_with_no_clips_yet() -> void:
	var view := _view()
	for type: String in TRIANGLES:
		assert_true(view.uses_model(type), type)
		var mesh := view.mesh_of(type)
		assert_eq(mesh.get_surface_count(), 1, type)
		var indices: PackedInt32Array = _arrays(view, type)[Mesh.ARRAY_INDEX]
		assert_between(indices.size() / 3, TRIANGLES[type].x, TRIANGLES[type].y, type)
		assert_null(FoeClips.from_file(MODELS[type].path), type)


func test_each_still_wears_its_own_map_with_mipmaps() -> void:
	var view := _view()
	for type: String in TRIANGLES:
		var paint := view.mesh_of(type).surface_get_material(0) as ShaderMaterial
		assert_eq(paint.shader, PaperLook.material("painted_map").shader, type)
		var map := paint.get_shader_parameter("colour_map") as Texture2D
		assert_true(map.get_image().has_mipmaps(), type)


func test_each_still_is_imported_as_the_clip_models_are() -> void:
	for type: String in TRIANGLES:
		var config := ConfigFile.new()
		assert_eq(config.load(MODELS[type].path + ".import"), OK, type)
		assert_eq(float(config.get_value("params", "animation/fps")), FoeClips.RATE, type)
		assert_eq(int(config.get_value("params", "gltf/embedded_image_handling")), 3, type)


func test_a_still_on_the_ground_stands_on_the_road() -> void:
	var view := _view()
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "inkShaman", 1, 0)
	view.update(game, 0.0)
	var scale := view.drawn_scale("inkShaman", 0)
	var low := view.mesh_of("inkShaman").get_aabb().position.y * scale
	assert_almost_eq(view.drawn_position("inkShaman", 0).y + low, FoesView.GROUND, 1e-5)


## Yaw 0 looks along +Z, so the right hand, which holds the glowing bottle, is at -X.
func test_the_shaman_faces_z_with_its_bottle_in_the_right_hand() -> void:
	var view := _view()
	var box := view.mesh_of("inkShaman").get_aabb()
	assert_gt(box.size.x, box.size.z, "wider than deep")
	assert_lt(_glow_centre(view, "inkShaman").x, -0.2)
