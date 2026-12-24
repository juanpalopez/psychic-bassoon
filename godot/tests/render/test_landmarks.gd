## The Blot's portal and crystals (#621): where they stand and which way the portals look.
extends GutTest

const LOOKS := preload("res://render/diorama/diorama_looks.gd")

const SEEDS: Array[int] = [1, 7, 12]


func _field(map_seed: int) -> TerrainField:
	return TerrainField.from_map(MapGen.generate_layout_valley(map_seed))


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


## The ink follows the road: many roads turn right after their gate (seed 7 among them).
func test_the_ink_stays_on_the_road_on_many_maps() -> void:
	for map_seed in range(1, 101):
		var field := _field(map_seed)
		var half := field.map.road_width / 2.0 - LOOKS.CURB_WIDTH
		var lines := RoadBedBuilder.centrelines(field.routes)
		var off := 0
		for i in field.map.routes.size():
			var route: Array = field.map.routes[i]
			var inward := Vector2(route[1] - route[0])
			var door := Vector2(route[0]) + Vector2(0.5, 0.5) - inward * Landmarks.PORTAL_BACK
			var line := RoadBedBuilder.centrelines([field.routes[i]] as Array[Route])[0]
			for at in InkSpill.edges(line, door, half):
				if _gap(at, lines) > field.map.road_width / 2.0 + 0.01:
					off += 1
		assert_eq(off, 0, "seed %d: ink off the road" % map_seed)


func _gap(at: Vector2, lines: Array[PackedVector2Array]) -> float:
	var near := INF
	for line in lines:
		for k in line.size() - 1:
			var closest := Geometry2D.get_closest_point_to_segment(at, line[k], line[k + 1])
			near = minf(near, at.distance_to(closest))
	return near
