## The shapes of the Camp Cook's food effects (#631), built in code: a pool of stew, a drop of it
## and a puff of steam. The stew's shapes take their colour from a patch of the model's colour map.
class_name CookMeshes
extends RefCounted

## How wide a puff of steam is.
const PUFF_SIZE := 0.3


## A small patch of the colour map that is stew: around the middle of the pot's surface.
static func stew_uv(surface: Mesh) -> Rect2:
	var uvs: PackedVector2Array = surface.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
	var box := Rect2(uvs[0], Vector2.ZERO)
	for uv in uvs:
		box = box.expand(uv)
	return box.grow_individual(
		-box.size.x * 0.25, -box.size.y * 0.25, -box.size.x * 0.25, -box.size.y * 0.25
	)


## A thick pool of radius one: a soft dome with gentle swells and an edge that fades out.
static func puddle(uv: Rect2) -> ArrayMesh:
	const SIDES := 36
	const RINGS: Array[float] = [0.3, 0.55, 0.76, 0.91, 1.0]
	const HEIGHTS: Array[float] = [0.94, 0.8, 0.58, 0.28, 0.0]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var add := func(at: Vector3, alpha: float) -> void:
		tool.set_color(Color(Color.WHITE, alpha))
		tool.set_uv(uv.get_center() + Vector2(at.x, at.z) * uv.size * 0.4)
		tool.add_vertex(at)
	add.call(Vector3(0.0, 1.0, 0.0), 1.0)
	for r in RINGS.size():
		for s in SIDES:
			var angle := TAU * float(s) / SIDES
			var out := RINGS[r] * CookLanding.pool_reach(angle)
			var swell := 1.0 + 0.3 * RINGS[r] * sin(2.0 * angle + 4.0 * RINGS[r])
			var alpha := 0.0 if r == RINGS.size() - 1 else 1.0
			add.call(Vector3(cos(angle) * out, HEIGHTS[r] * swell, sin(angle) * out), alpha)
	for s in SIDES:
		var next := (s + 1) % SIDES
		for i in [0, 1 + s, 1 + next]:
			tool.add_index(i)
		for r in RINGS.size() - 1:
			var a := 1 + r * SIDES
			var b := a + SIDES
			for i in [a + s, b + next, a + next, a + s, b + s, b + next]:
				tool.add_index(i)
	tool.generate_normals()
	return tool.commit()


## One drop of stew, radius one.
static func drop(uv: Rect2) -> ArrayMesh:
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	var arrays := sphere.get_mesh_arrays()
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	for i in uvs.size():
		uvs[i] = uv.position + uvs[i] * uv.size
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## A soft round scrap that turns to the camera, clear at its rim: one puff of steam.
static func puff() -> ArrayMesh:
	const SIDES := 12
	var points := PackedVector3Array()
	var colours := PackedColorArray()
	for i in SIDES:
		var from := TAU * float(i) / SIDES
		var to := TAU * float(i + 1) / SIDES
		var next := Vector3(cos(to), sin(to) * 0.8, 0.0) * 0.5 * PUFF_SIZE
		var here := Vector3(cos(from), sin(from) * 0.8, 0.0) * 0.5 * PUFF_SIZE
		points.append_array([Vector3.ZERO, next, here])
		colours.append_array([Color.WHITE, Color(Color.WHITE, 0.0), Color(Color.WHITE, 0.0)])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colours
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func steam_paint() -> StandardMaterial3D:
	var steam := StandardMaterial3D.new()
	steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	steam.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	steam.billboard_keep_scale = true
	steam.vertex_color_use_as_albedo = true
	steam.albedo_color = TerrainPalette.STEAM
	steam.cull_mode = BaseMaterial3D.CULL_DISABLED
	return steam
