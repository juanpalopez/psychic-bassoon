## A skinned foe model made ready for a MultiMesh, which cannot skin (#157): its mesh carries two
## bones and a weight per vertex, and every pose of every clip is one row of a small float
## texture (three texels a bone). The shader `painted_clips` poses each foe from the row in its
## instance custom data, so a crowd of one type is still one draw call.
class_name FoeClips
extends RefCounted

## Poses kept and played per second of a clip, one held until the next and never blended
## (the clips are keyed at 24; STYLE.md, Movement).
const RATE := 24.0
const TEXELS_PER_BONE := 3
## The models look along +X; the foes' yaw 0 looks along +Z.
const TURN := -PI / 2.0

var mesh: ArrayMesh
var poses: ImageTexture
## Clip name -> its first row, and its number of rows.
var _first := {}
var _count := {}


## The clips of a model file, or null when it is missing or has no skeleton and clips.
static func from_file(path: String) -> FoeClips:
	var packed := ModelLoader.scene(path)
	if packed == null:
		return null
	var root := packed.instantiate()
	var made := FoeClips.new()
	var ready := made._read(root)
	root.free()
	return made if ready else null


func seconds(clip: String) -> float:
	return (_count[clip] - 1) / RATE


## The middle of the body in the last pose of `clip` (metres, from the model's origin): where a
## fallen foe lies.
func end_centre(clip: String) -> Vector3:
	var points := posed(_first[clip] + _count[clip] - 1)
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box.get_center()


## The mesh's points posed by texture row `row`, as the shader does it.
func posed(row: int) -> PackedVector3Array:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var custom: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
	var image := poses.get_image()
	var out := PackedVector3Array()
	for v in points.size():
		var rest := Vector4(points[v].x, points[v].y, points[v].z, 1.0)
		var at := Vector3.ZERO
		for slot in 2:
			var share := custom[v * 4 + 2] if slot == 0 else 1.0 - custom[v * 4 + 2]
			var bone := int(custom[v * 4 + slot]) * TEXELS_PER_BONE
			for axis in 3:
				var texel := image.get_pixel(bone + axis, row)
				at[axis] += share * Vector4(texel.r, texel.g, texel.b, texel.a).dot(rest)
		out.append(at)
	return out


## The texture row of `clip` at `time` seconds; a looping clip wraps, any other stops
## on its last pose.
func row(clip: String, time: float, loops: bool) -> int:
	var length := seconds(clip)
	var at := fposmod(time, length) if loops else clampf(time, 0.0, length)
	return _first[clip] + mini(int(floorf(at * RATE + 1e-4)), _count[clip] - 1)


func _read(root: Node) -> bool:
	var skinned := root.find_children("*", "MeshInstance3D", true, false)
	var player := StopMotion.player_of(root)
	if skinned.is_empty() or player == null:
		return false
	var body := skinned[0] as MeshInstance3D
	var skeleton := body.get_parent() as Skeleton3D
	if skeleton == null or body.skin == null:
		return false
	mesh = _flat_mesh(body.mesh)
	var rows: Array[PackedFloat32Array] = []
	for clip in player.get_animation_list():
		var animation := player.get_animation(clip)
		_first[String(clip)] = rows.size()
		_count[String(clip)] = int(floorf(animation.length * RATE + 0.5)) + 1
		for frame: int in _count[String(clip)]:
			rows.append(_pose(skeleton, body.skin, animation, frame / RATE))
	var data := PackedByteArray()
	for pose in rows:
		data.append_array(pose.to_byte_array())
	var width := body.skin.get_bind_count() * TEXELS_PER_BONE
	poses = ImageTexture.create_from_image(
		Image.create_from_data(width, rows.size(), false, Image.FORMAT_RGBAF, data)
	)
	var imported := body.mesh.surface_get_material(0) as BaseMaterial3D
	var paint := PaperLook.material("painted_clips").duplicate() as ShaderMaterial
	paint.set_shader_parameter("poses", poses)
	# the import keeps the embedded map without mipmaps, and a small figure needs them
	var map := imported.albedo_texture.get_image()
	map.generate_mipmaps()
	paint.set_shader_parameter("colour_map", ImageTexture.create_from_image(map))
	mesh.surface_set_material(0, paint)
	return true


## The mesh with its two strongest bones and the first one's weight in CUSTOM0.
func _flat_mesh(source: Mesh) -> ArrayMesh:
	var from := source.surface_get_arrays(0)
	var bones: PackedInt32Array = from[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = from[Mesh.ARRAY_WEIGHTS]
	var count := (from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var stride := bones.size() / count
	var custom := PackedFloat32Array()
	for v in count:
		var share := weights[v * stride] + weights[v * stride + 1]
		custom.append(bones[v * stride])
		custom.append(bones[v * stride + 1])
		custom.append(weights[v * stride] / share)
		custom.append(0.0)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	# the vertex colours tint the paint, so a model that has them keeps them
	for kind: int in [
		Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX
	]:
		arrays[kind] = from[kind]
	arrays[Mesh.ARRAY_CUSTOM0] = custom
	var made := ArrayMesh.new()
	var format := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, format)
	return made


## One pose: per bind, the three rows of the matrix that takes a rest vertex to its place.
func _pose(skeleton: Skeleton3D, skin: Skin, clip: Animation, time: float) -> PackedFloat32Array:
	var placed: Array[Transform3D] = []
	for bone in skeleton.get_bone_count():
		var parent := skeleton.get_bone_parent(bone)
		var local := _local(skeleton, clip, bone, time)
		placed.append(local if parent < 0 else placed[parent] * local)
	var turned := Transform3D(Basis(Vector3.UP, TURN), Vector3.ZERO)
	var out := PackedFloat32Array()
	for bind in skin.get_bind_count():
		var bone := skin.get_bind_bone(bind)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(bind))
		var moved := turned * placed[bone] * skin.get_bind_pose(bind)
		for axis in 3:
			out.append(moved.basis.x[axis])
			out.append(moved.basis.y[axis])
			out.append(moved.basis.z[axis])
			out.append(moved.origin[axis])
	return out


## Where `clip` puts a bone against its parent; a track the import left out is the rest.
func _local(skeleton: Skeleton3D, clip: Animation, bone: int, time: float) -> Transform3D:
	var rest := skeleton.get_bone_rest(bone)
	var at := rest.origin
	var turn := rest.basis.get_rotation_quaternion()
	for track in clip.get_track_count():
		if clip.track_get_path(track).get_concatenated_subnames() != skeleton.get_bone_name(bone):
			continue
		match clip.track_get_type(track):
			Animation.TYPE_POSITION_3D:
				at = clip.position_track_interpolate(track, time)
			Animation.TYPE_ROTATION_3D:
				turn = clip.rotation_track_interpolate(track, time)
	return Transform3D(Basis(turn), at)
