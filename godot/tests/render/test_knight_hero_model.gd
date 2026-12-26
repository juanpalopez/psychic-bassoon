## The Knight's model file: the clips the game asks for and their length, its size, the blow on
## the pose the game's damage falls on, the sword and shield held, and an import that keeps the
## poses as they were baked.
extends GutTest

const FRAMES := {"idle": 48, "run": 18, "attack": 24, "whirl": 16, "fall": 24, "rise": 20}
const FRAME := 1.0 / 24.0
const TRIANGLES := 6208
## Model metres (the knight is one metre tall).
const GRIP_SLACK := 0.005
const BLADE_SLACK := 0.03
const HELD := {"sword": "fist_R", "shield": "fist_L"}
## The middle of each item's handle, on the model at rest (model metres).
const HANDLE := {"sword": Vector3(0.029, 0.595, 0.513), "shield": Vector3(0.125, 0.545, -0.292)}

var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _mesh: MeshInstance3D


func before_each() -> void:
	var model := (load(KnightModel.MODEL) as PackedScene).instantiate() as Node3D
	add_child_autofree(model)
	_player = StopMotion.player_of(model)
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_mesh = model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D


## The vertices (at rest) that `bone` carries; every piece of the model is rigid.
func _part(bone: String) -> PackedVector3Array:
	var arrays := _mesh.mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / vertices.size()
	var out := PackedVector3Array()
	for i in vertices.size():
		for k in per:
			if weights[i * per + k] > 0.5:
				if _mesh.skin.get_bind_name(bones[i * per + k]) == bone:
					out.append(vertices[i])
	assert_gt(out.size(), 0, bone)
	return out


## How `bone` has moved its part from the rest pose.
func _moved(bone: String) -> Transform3D:
	var i := _skeleton.find_bone(bone)
	return _skeleton.get_bone_global_pose(i) * _skeleton.get_bone_global_rest(i).affine_inverse()


## How far forward (+X) the sword reaches, `seconds` into the attack.
func _reach(blade: PackedVector3Array, seconds: float) -> float:
	_player.play("attack")
	_player.seek(seconds, true)
	var moved := _moved("sword")
	var out := -INF
	for point in blade:
		out = maxf(out, (moved * point).x)
	return out


func test_every_clip_keeps_its_length_at_24_poses_a_second() -> void:
	for clip: String in FRAMES:
		assert_almost_eq(_player.get_animation(clip).length, FRAMES[clip] * FRAME, 1e-4, clip)


func test_every_track_keeps_every_key() -> void:
	for clip: String in FRAMES:
		var animation := _player.get_animation(clip)
		var thinned := 0
		for track in animation.get_track_count():
			var keys := animation.track_get_key_count(track)
			var whole: bool = keys == FRAMES[clip] + 1
			for key in keys:
				var time := animation.track_get_key_time(track, key)
				whole = whole and absf(time - key * FRAME) < 1e-4
			thinned += 0 if whole else 1
		assert_eq(thinned, 0, "%s: tracks not keyed on every pose" % clip)


func test_it_is_one_mesh_of_the_recorded_size() -> void:
	assert_eq(_mesh.mesh.get_surface_count(), 1)
	var indices: PackedInt32Array = _mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	assert_eq(indices.size() / 3, TRIANGLES)


func test_the_blade_is_out_front_when_the_blow_falls() -> void:
	var blade := _part("sword")
	var furthest := -INF
	for frame in FRAMES["attack"]:
		furthest = maxf(furthest, _reach(blade, frame * FRAME))
	assert_gt(_reach(blade, KnightModel.HIT_SECONDS), furthest - BLADE_SLACK, "at the blow")
	var drawn_back := _reach(blade, KnightModel.HIT_SECONDS - KnightModel.WIND_UP)
	assert_lt(drawn_back, furthest / 2.0, "a swing starts with the sword back")


func test_the_sword_and_shield_stay_in_the_fists_in_every_pose() -> void:
	for item: String in HELD:
		var fist := _part(HELD[item])
		var middle := Vector3.ZERO
		for point in fist:
			middle += point / fist.size()
		for clip: String in FRAMES:
			_player.play(clip)
			var worst := 0.0
			for frame in FRAMES[clip] + 1:
				_player.seek(frame * FRAME, true)
				var handle: Vector3 = _moved(item) * HANDLE[item]
				worst = maxf(worst, handle.distance_to(_moved(HELD[item]) * middle))
			assert_lt(worst, GRIP_SLACK, "%s in %s" % [item, clip])


func test_the_import_keeps_every_pose() -> void:
	# the importer's optimizer thins the keys, and the joints come apart
	var settings := FileAccess.get_file_as_string(KnightModel.MODEL + ".import")
	assert_string_contains(settings, '"optimizer/enabled": false')
	assert_string_contains(settings, "animation/fps=24")


func test_its_painted_map_is_stored_with_mipmaps() -> void:
	# the import script makes them: a map inside a GLB arrives with none
	var knight: KnightModel = add_child_autofree(KnightModel.new())
	var mesh := knight.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var paint := mesh.material_override as ShaderMaterial
	var map := paint.get_shader_parameter("colour_map") as Texture2D
	assert_is(map, PortableCompressedTexture2D)
	assert_true(map.get_image().has_mipmaps())
