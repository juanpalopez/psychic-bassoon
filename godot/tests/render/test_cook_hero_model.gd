## The Camp Cook's animated model and food files: the clips the game will ask for, their size,
## and that the importer keeps the poses (the ladle stays in his fist).
extends GutTest

const HERO := "res://assets/models/heroes/camp_cook_hero.glb"
const FOOD := "res://assets/models/heroes/camp_cook_food.glb"
## `run` is the trot of #631 and `splash` its throw.
const CLIPS: Array[String] = ["idle", "run", "attack", "splash", "fall", "rise"]
const FRAME := 1.0 / 24.0
## The middle of the fist on the ladle's handle, on the model at rest (model metres).
const GRIP := Vector3(-0.005, 0.277, 0.442)
const GRIP_SLACK := 0.005
## Over the 5,000 of a boss: the CREDITS row says by how much and why.
const MAX_TRIANGLES := 6000


func _spawn(path: String) -> Node3D:
	return add_child_autofree((load(path) as PackedScene).instantiate()) as Node3D


func _meshes(root: Node3D) -> Array[Node]:
	return root.find_children("*", "MeshInstance3D", true, false)


func _carried(skeleton: Skeleton3D, bone: String) -> Vector3:
	var i := skeleton.find_bone(bone)
	var pose := skeleton.get_bone_global_pose(i)
	return pose * skeleton.get_bone_global_rest(i).affine_inverse() * GRIP


func test_the_model_has_every_clip_and_the_stew_bones() -> void:
	var model := _spawn(HERO)
	var player := StopMotion.player_of(model)
	for clip in CLIPS:
		assert_true(player.has_animation(clip), clip)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for bone: String in ["ladle", "fist_R", "soup", "chunk", "drop1", "drop2"]:
		assert_gt(skeleton.find_bone(bone), -1, bone)


func test_it_is_one_mesh_within_its_triangles() -> void:
	var meshes := _meshes(_spawn(HERO))
	assert_eq(meshes.size(), 1)
	var mesh := (meshes[0] as MeshInstance3D).mesh
	assert_eq(mesh.get_surface_count(), 1)
	var indices: PackedInt32Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	assert_between(indices.size() / 3, 1, MAX_TRIANGLES)


func test_the_ladle_stays_in_the_fist_in_every_pose() -> void:
	var model := _spawn(HERO)
	var player := StopMotion.player_of(model)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for clip in CLIPS:
		player.play(clip)
		var worst := 0.0
		for frame in int(player.get_animation(clip).length / FRAME):
			player.seek(frame * FRAME, true)
			var ladle := _carried(skeleton, "ladle")
			worst = maxf(worst, ladle.distance_to(_carried(skeleton, "fist_R")))
		assert_lt(worst, GRIP_SLACK, clip)


func test_the_import_keeps_every_pose() -> void:
	# the importer's optimizer moved poses by up to 170 mm, and the arm came apart
	var settings := FileAccess.get_file_as_string(HERO + ".import")
	assert_string_contains(settings, '"optimizer/enabled": false')
	assert_string_contains(settings, "animation/fps=24")


func test_the_food_is_three_meshes_with_no_texture_of_their_own() -> void:
	var names: Array[String] = []
	for node in _meshes(_spawn(FOOD)):
		names.append(String(node.name))
		var mesh := (node as MeshInstance3D).mesh
		var material := mesh.surface_get_material(0) as BaseMaterial3D
		assert_null(material.albedo_texture if material != null else null, "no second copy")
	names.sort()
	assert_eq(names, ["bowl", "cube", "puddle"] as Array[String])
