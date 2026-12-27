## The Blot's portal and crystals (#621): where they stand and which way the portals look.
extends GutTest

const LOOKS := preload("res://render/diorama/diorama_looks.gd")

const SEEDS: Array[int] = [1, 7, 12]

## The tests only read these, so each seed is made once (#751).
var _fields := {}


func _field(map_seed: int) -> TerrainField:
	if not _fields.has(map_seed):
		_fields[map_seed] = TerrainField.from_map(MapGen.generate_layout_valley(map_seed))
	return _fields[map_seed]


func _gates(field: TerrainField) -> Array[Vector2]:
	var gates: Array[Vector2] = []
	for route in field.map.routes:
		gates.append(Vector2(route[0]) + Vector2(0.5, 0.5))
	return gates


func test_the_same_map_grows_the_same_crystals() -> void:
	var field := _field(7)
	var first := Landmarks.grow(field, _gates(field), [])
	var again := Landmarks.grow(field, _gates(field), [])
	assert_gt(first.size(), 0)
	assert_eq(first.size(), again.size())
	for k in first.size():
		assert_eq(first[k].at, again[k].at)
		assert_eq(first[k].size, again[k].size)


func test_crystals_keep_off_the_road_the_sockets_and_the_river() -> void:
	for map_seed in SEEDS:
		var field := _field(map_seed)
		var map := field.map
		var closed := {}
		for route in map.routes:
			for cell: Vector2i in route:
				closed[cell] = true
		for socket in map.sockets:
			for k in 4:
				closed[Vector2i(int(socket.x) + k % 2, int(socket.y) + k / 2)] = true
		for crystal in Landmarks.grow(field, _gates(field), []):
			var cell := Vector2i(crystal.at.floor())
			assert_false(closed.has(cell), "seed %d %s" % [map_seed, cell])
			assert_gte(field.level_at(cell), 0, "seed %d %s stands in the gorge" % [map_seed, cell])


func test_a_crystal_never_stands_on_a_tree() -> void:
	var field := _field(7)
	var free := Landmarks.grow(field, _gates(field), [])
	var tree := SceneryScatter.Placement.new()
	tree.kind = "pine"
	tree.at = free[0].at
	var left := Landmarks.grow(field, _gates(field), [tree])
	assert_eq(left.size(), free.size() - 1)


func test_a_portal_turns_toward_the_camera_but_never_far_off_its_road() -> void:
	var most := deg_to_rad(Landmarks.PORTAL_TURN)
	for inward: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		var road := atan2(-inward.y, inward.x)
		var turned := angle_difference(road, Landmarks.facing(inward))
		assert_between(turned, -most - 0.0001, most + 0.0001, str(inward))


func test_every_way_in_gets_one_portal_and_reduced_motion_holds_it_still() -> void:
	var field := _field(7)
	var marks := Landmarks.new()
	marks.reduced_motion = true
	add_child_autofree(marks)
	marks.build(field, [])
	var starts := {}
	for route in field.map.routes:
		starts[route[0]] = true
	var portals := marks.find_children("Portal*", "MeshInstance3D", false, false)
	assert_eq(portals.size(), starts.size())
	for portal in portals:
		var ring := portal.get_node("Ring") as MeshInstance3D
		var look := (ring.mesh as QuadMesh).material as ShaderMaterial
		assert_eq(look.get_shader_parameter("motion"), 0.0)
		var doors := 0
		for k in portal.mesh.get_surface_count():
			var door := portal.get_surface_override_material(k) as ShaderMaterial
			if door != null:
				doors += 1
				assert_eq(door.get_shader_parameter("motion"), 0.0)
		assert_eq(doors, 1, "the door")


## The ink follows the road: many roads turn right after their gate (seed 7 among them).
func test_the_ink_stays_on_the_road_on_many_maps() -> void:
	for map_seed in range(1, 101):
		var field := _field(map_seed)
		var half := field.map.road_width / 2.0 - LOOKS.CURB_WIDTH
		var lines := RoadBedBuilder.centrelines(field.routes)
		var off := 0
		for i in field.map.routes.size():
			var route: Array = field.map.routes[i]
			var inward := Vector2(field.entering(i))
			var door := Vector2(route[0]) + Vector2(0.5, 0.5) - inward * Landmarks.PORTAL_BACK
			var line := RoadBedBuilder.centrelines([field.routes[i]] as Array[Route])[0]
			for at in InkSpill.edges(line, door, half):
				if _gap(at, lines) > field.map.road_width / 2.0 + 0.01:
					off += 1
		assert_eq(off, 0, "seed %d: ink off the road" % map_seed)


## On a corner spawn the road comes in from another edge than its first step leaves by (seed 15).
func test_every_portal_stands_on_the_road_it_opens_onto() -> void:
	for map_seed in range(1, 101):
		var field := _field(map_seed)
		for i in field.map.routes.size():
			var start := Vector2(field.map.routes[i][0]) + Vector2(0.5, 0.5)
			var door := start - Vector2(field.entering(i)) * Landmarks.PORTAL_BACK
			var line := RoadBedBuilder.centrelines([field.routes[i]] as Array[Route])[0]
			assert_lt(_gap(door, [line]), 0.15, "seed %d route %d" % [map_seed, i])


## The drawn ink itself: it starts at its portal's door.
func test_the_board_draws_the_ink_from_each_portals_door() -> void:
	for map_seed in [7, 15]:
		var board := Board.new()
		board.map_seed = map_seed
		add_child_autofree(board)
		var inks: Array[MeshInstance3D] = [board.spawn_marker]
		for extra in board.find_child("OtherSpawns", false, false).get_children():
			inks.append(extra as MeshInstance3D)
		var portals := board.get_node("Landmarks").find_children("Portal*", "", false, false)
		assert_eq(inks.size(), portals.size(), "seed %d" % map_seed)
		for ink in inks:
			var vertices: PackedVector3Array = ink.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var mouth := ink.position + (vertices[0] + vertices[1]) / 2.0
			var near := INF
			for portal: Node3D in portals:
				var away := portal.position - mouth
				near = minf(near, Vector2(away.x, away.z).length())
			assert_lt(near, 0.2, "seed %d: ink starts at a door" % map_seed)


func test_no_portal_reaches_into_a_socket() -> void:
	for map_seed in range(1, 101):
		var field := _field(map_seed)
		var marks := Landmarks.new()
		add_child_autofree(marks)
		marks.build(field, [])
		var deepest := 0.0
		for portal: MeshInstance3D in marks.find_children("Portal*", "", false, false):
			for corner in portal.mesh.get_faces():
				var at := _cell_of(portal.transform * corner)
				for anchor in field.map.sockets:
					var side := Vector2.ONE * field.map.footprint
					var from := at - Vector2(anchor)
					var inside := from.min(side - from)
					deepest = maxf(deepest, minf(inside.x, inside.y))
		assert_almost_eq(deepest, 0.0, 0.02, "seed %d" % map_seed)


## The landmarks' triangles stay few: 806 a portal and 169 a crystal, at most about 7,700.
func test_the_landmarks_keep_to_their_triangles() -> void:
	for map_seed in range(1, 41):
		var field := _field(map_seed)
		var marks := Landmarks.new()
		add_child_autofree(marks)
		marks.build(field, [])
		var portals := marks.find_children("Portal*", "", false, false)
		var each: int = portals[0].mesh.get_faces().size() / 3
		var crystal := ModelLoader.mesh(Landmarks.CRYSTALS).get_faces().size() / 3
		var total := each * portals.size() + crystal * marks.crystals.size()
		assert_lte(total, 8000, "seed %d" % map_seed)


func _cell_of(world: Vector3) -> Vector2:
	var origin := BoardSpace.point_to_world(0.0, 0.0)
	var across := BoardSpace.point_to_world(1.0, 0.0) - origin
	var deep := BoardSpace.point_to_world(0.0, 1.0) - origin
	var from := world - origin
	return Vector2(
		from.dot(across) / across.length_squared(), from.dot(deep) / deep.length_squared()
	)


func _gap(at: Vector2, lines: Array[PackedVector2Array]) -> float:
	var near := INF
	for line in lines:
		for k in line.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])
			near = minf(near, at.distance_to(closest))
	return near
