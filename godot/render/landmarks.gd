## The Blot's landmarks on the board: a stone portal with a glowing rune over the road where the
## foes come in, and clusters of purple crystals round it and in the rocks. They are drawn from
## the map's cells and seed only (`CellHash`), so the same map always gets the same ones, and
## nothing stands on the road, a socket, the river or a cliff's edge.
class_name Landmarks
extends Node3D

const PORTAL := "res://assets/models/terrain/portal.glb"
const CRYSTALS := "res://assets/models/terrain/crystals.glb"
## The rune's glow.
const RUNE := Color("a03cff")
## How much wider than the road the portal is, how tall for its width, and how far behind the
## spawn cell's middle it stands (cells).
const PORTAL_WIDTH := 1.75
const PORTAL_HEIGHT := 0.85
const PORTAL_BACK := 0.7
## How far a portal may turn from the road toward the camera (degrees), so its door shows.
const PORTAL_TURN := 28.0
## Sparks that rise from a door.
const SPARKS := 16
## The light on the ground: how wide for a crystal's height, and how far off the ground it lies.
const GLOW_WIDTH := 2.4
const GLOW_LIFT := 0.03
## Crystals: how far round a portal they gather (cells), the chance of one in a cell there and in
## the rocks, how far past the board they grow, and their size (metres tall).
const GATHER := 6.0
const NEAR_CHANCE := 0.2
const ROCKS_CHANCE := 0.05
const PAST := 6
const SMALL := 0.7
const TALL := 1.5
## A cluster's foot, as a share of its height, and how far it keeps from a tree.
const FOOT := 0.36
const SALT_GROW := 301

## Holds the door, the sparks and the glow still. Set before `build`.
var reduced_motion := false
## Where the crystals stand (kept because a headless MultiMesh cannot be read back).
var crystals: Array[SceneryScatter.Placement] = []


## Draws the landmarks of `field`'s map; `scenery` is what already stands there.
func build(field: TerrainField, scenery: Array[SceneryScatter.Placement]) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var gates: Array[Vector2] = []
	for route in field.map.routes:
		var gate := Vector2(route[0]) + Vector2(0.5, 0.5)
		if not gates.has(gate):
			gates.append(gate)
			_portal(field, route)
	crystals = grow(field, gates, scenery)
	_draw_crystals(field)


## The crystals for `field`, near the `gates` and in the rocks.
static func grow(
	field: TerrainField, gates: Array[Vector2], scenery: Array[SceneryScatter.Placement]
) -> Array[SceneryScatter.Placement]:
	var map := field.map
	var keep_off := SceneryScatter.Obstacles.new(field)
	var taken := {}
	for prop in scenery:
		if prop.kind != "grass" and prop.kind != "dirt":
			taken[Vector2i(prop.at.floor())] = true
	var found: Array[SceneryScatter.Placement] = []
	for row in range(-PAST, map.rows + PAST):
		for col in range(-PAST, map.cols + PAST):
			var cell := Vector2i(col, row)
			var at := Vector2(cell) + Vector2(0.5, 0.5)
			var on_board := Rect2i(0, 0, map.cols, map.rows).has_point(cell)
			var chance := 0.0
			if on_board and map.region_at(cell) == GameMap.Region.ROCKS:
				chance = ROCKS_CHANCE
			for gate in gates:
				if at.distance_to(gate) < GATHER:
					chance = NEAR_CHANCE
			if taken.has(cell) or CellHash.of(col, row, map.seed, SALT_GROW) >= chance:
				continue
			var one := SceneryScatter.Placement.new()
			one.kind = "boulder"
			one.at = at
			one.size = lerpf(SMALL, TALL, CellHash.of(col, row, map.seed, SALT_GROW + 1))
			one.radius = one.size * FOOT
			one.turn = TAU * CellHash.of(col, row, map.seed, SALT_GROW + 2)
			one.stretch = 1.0
			if SceneryScatter.on_one_terrace(field, one) and keep_off.clear(one):
				found.append(one)
	return found


func _portal(field: TerrainField, route: Array) -> void:
	var mesh := PaperLook.dress(ModelLoader.mesh(PORTAL))
	if mesh == null:
		return
	var inward := Vector2(route[1] - route[0])
	var at := Vector2(route[0]) + Vector2(0.5, 0.5) - inward * PORTAL_BACK
	var width := field.map.road_width * PORTAL_WIDTH
	var gate := MeshInstance3D.new()
	gate.name = "Portal%d" % get_child_count()
	gate.mesh = mesh
	for k in mesh.get_surface_count():
		if _is(PORTAL, k, "PK_Rune"):
			gate.set_surface_override_material(k, PaperLook.magic(RUNE, RUNE))
		elif _is(PORTAL, k, "PK_PortalDoor"):
			gate.set_surface_override_material(k, _moving("portal_door"))
	gate.position = BoardSpace.point_to_world(at.x, at.y)
	gate.position.y = field.top_at(route[0])
	gate.scale = Vector3(width, width * PORTAL_HEIGHT, width)
	# the model's door looks along x
	gate.rotation.y = facing(inward)
	add_child(gate)
	if not reduced_motion:
		gate.add_child(_sparks())


## Which way a portal looks: along the road (`inward`, sim cells), turned toward the camera by at
## most `PORTAL_TURN`.
static func facing(inward: Vector2) -> float:
	var road := atan2(-inward.y, inward.x)
	var yaw := deg_to_rad(CameraRig.YAW_DEGREES)
	var camera := atan2(-cos(yaw), sin(yaw))
	var most := deg_to_rad(PORTAL_TURN)
	return road + clampf(angle_difference(road, camera), -most, most)


static func _is(path: String, surface: int, look: String) -> bool:
	var own := ModelLoader.mesh(path).surface_get_material(surface)
	return own != null and own.resource_name.begins_with(look)


func _moving(look: String) -> ShaderMaterial:
	var made := PaperLook.material(look)
	made.set_shader_parameter("motion", 0.0 if reduced_motion else 1.0)
	return made


## Scraps of glowing paper drifting up and out of a door (`sparks.gdshader` moves them).
func _sparks() -> MultiMeshInstance3D:
	var scrap := QuadMesh.new()
	scrap.size = Vector2.ONE * 2.0
	scrap.material = PaperLook.material("sparks")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = scrap
	many.instance_count = SPARKS
	for k in SPARKS:
		many.set_instance_transform(k, Transform3D.IDENTITY)
	var sparks := MultiMeshInstance3D.new()
	sparks.name = "Sparks"
	sparks.multimesh = many
	# the shader moves them, so the engine cannot know how far they reach
	sparks.custom_aabb = AABB(Vector3(-0.2, 0.0, -0.6), Vector3(1.2, 1.4, 1.2))
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sparks


func _draw_crystals(field: TerrainField) -> void:
	var mesh := ModelLoader.mesh(CRYSTALS)
	if mesh == null or crystals.is_empty():
		return
	mesh = mesh.duplicate() as Mesh
	mesh.surface_set_material(0, _moving("crystal"))
	var patch := PlaneMesh.new()
	patch.size = Vector2.ONE * GLOW_WIDTH
	patch.center_offset = Vector3.UP * GLOW_LIFT
	patch.material = PaperLook.material("ground_glow")
	_draw_many("Crystals", mesh, field)
	var glow := _draw_many("CrystalGlow", patch, field)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One `mesh` at every crystal.
func _draw_many(node_name: String, mesh: Mesh, field: TerrainField) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = crystals.size()
	for k in crystals.size():
		var stand := SceneryScatter.instance_transform(crystals[k], Callable(field, "top_at"))
		many.set_instance_transform(k, stand)
	var node := MultiMeshInstance3D.new()
	node.name = node_name
	node.multimesh = many
	add_child(node)
	return node
