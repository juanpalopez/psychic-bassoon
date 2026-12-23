## The run's opening view for a spawn on any of the four edges (#573): which edge a spawn is on,
## the pan that puts it a quarter of the way in from that edge, and the whole start view on a
## hand-made board with the spawn on each edge and the Heartstone near the middle.
extends GutTest

const PHONE_CANVAS := Vector2i(1558, 720)
const COLS := 40
const ROWS := 24


func before_each() -> void:
	BoardSpace.use_map(COLS, ROWS)


func after_each() -> void:
	BoardSpace.reset()


func _rig() -> CameraRig:
	var port := SubViewport.new()
	port.size = PHONE_CANVAS
	add_child_autofree(port)
	var rig := CameraRig.new()
	rig.canvas_height = float(PHONE_CANVAS.y)
	port.add_child(rig)
	rig.frame(float(PHONE_CANVAS.x) / float(PHONE_CANVAS.y))
	return rig


func _min_pixels() -> float:
	return TapZoom.MIN_POINTS * float(PHONE_CANVAS.y) / 390.0


func test_a_spawn_is_on_the_edge_it_is_nearest_to() -> void:
	var board := Vector2(COLS, ROWS)
	assert_eq(CameraRig.spawn_edge(Vector2i(0, 12), board), CameraRig.Edge.WEST)
	assert_eq(CameraRig.spawn_edge(Vector2i(20, 0), board), CameraRig.Edge.NORTH)
	assert_eq(CameraRig.spawn_edge(Vector2i(20, ROWS - 1), board), CameraRig.Edge.SOUTH)
	assert_eq(CameraRig.spawn_edge(Vector2i(COLS - 1, 12), board), CameraRig.Edge.EAST)


func test_a_corner_spawn_counts_as_west_so_todays_boards_keep_their_view() -> void:
	var board := Vector2(COLS, ROWS)
	assert_eq(CameraRig.spawn_edge(Vector2i(0, 0), board), CameraRig.Edge.WEST)
	assert_eq(CameraRig.spawn_edge(Vector2i(0, ROWS - 1), board), CameraRig.Edge.WEST)


func test_the_west_pan_is_the_old_pan() -> void:
	var spawn := Vector2(-19.5, 1.0)
	var ground := Vector2(20.0, 11.0)
	assert_eq(
		CameraRig.start_pan_for(spawn, ground, CameraRig.YAW_DEGREES, CameraRig.Edge.WEST),
		CameraRig.start_pan(spawn, ground.x, CameraRig.YAW_DEGREES)
	)


func test_each_pan_moves_from_the_spawn_toward_the_inside_of_the_board() -> void:
	var spawn := Vector2(3.0, -2.0)
	var ground := Vector2(20.0, 11.0)
	var turn := Basis(Vector3.UP, deg_to_rad(CameraRig.YAW_DEGREES))
	var right := turn * Vector3.RIGHT
	var back := turn * Vector3.BACK
	var share := 0.5 - CameraRig.START_SPAWN_SHARE
	var expected := {
		CameraRig.Edge.WEST: Vector2(right.x, right.z) * ground.x * share,
		CameraRig.Edge.EAST: -Vector2(right.x, right.z) * ground.x * share,
		CameraRig.Edge.NORTH: Vector2(back.x, back.z) * ground.y * share,
		CameraRig.Edge.SOUTH: -Vector2(back.x, back.z) * ground.y * share,
	}
	for edge in expected:
		var pan := CameraRig.start_pan_for(spawn, ground, CameraRig.YAW_DEGREES, edge)
		assert_almost_eq(pan.distance_to(spawn + expected[edge]), 0.0, 1e-9, str(edge))


func test_the_start_view_shows_the_spawn_on_each_edge_with_the_heartstone_inside() -> void:
	var size := Vector2(PHONE_CANVAS)
	# the Heartstone stands near the middle of the board, in every case
	var heart := BoardSpace.cell_to_world(COLS / 2, ROWS / 2)
	for spawn_cell in [
		Vector2i(0, 12), Vector2i(20, 0), Vector2i(20, ROWS - 1), Vector2i(COLS - 1, 12)
	]:
		var rig := _rig()
		var spawn := BoardSpace.cell_to_world(spawn_cell.x, spawn_cell.y)
		rig.start_view(spawn, 2.0, _min_pixels())
		var where := str(spawn_cell)
		var camera := rig.camera()
		var at := camera.unproject_position(spawn)
		assert_false(camera.is_position_behind(spawn), "spawn in front, " + where)
		assert_true(Rect2(Vector2.ZERO, size).has_point(at), "spawn on screen, " + where)
		assert_gte(rig.zoom, CameraRig.START_MIN_ZOOM, where)
		var range := rig.pan_range()
		assert_true(
			rig.pan.clamp(range.position, range.end) == rig.pan, "pan inside its range, " + where
		)
		# the spawn sits nearer its own edge of the screen than the middle of the board does
		var middle := camera.unproject_position(heart)
		match CameraRig.spawn_edge(spawn_cell, Vector2(COLS, ROWS)):
			CameraRig.Edge.WEST:
				assert_lt(at.x, middle.x, where)
			CameraRig.Edge.EAST:
				assert_gt(at.x, middle.x, where)
			CameraRig.Edge.NORTH:
				assert_lt(at.y, middle.y, where)
			CameraRig.Edge.SOUTH:
				assert_gt(at.y, middle.y, where)


func test_a_tie_between_edges_goes_to_west_then_north_then_south_then_east() -> void:
	var board := Vector2(COLS, ROWS)
	assert_eq(CameraRig.spawn_edge(Vector2i(0, 0), board), CameraRig.Edge.WEST, "NW corner")
	assert_eq(CameraRig.spawn_edge(Vector2i(0, ROWS - 1), board), CameraRig.Edge.WEST, "SW corner")
	assert_eq(CameraRig.spawn_edge(Vector2i(COLS - 1, 0), board), CameraRig.Edge.NORTH, "NE corner")
	assert_eq(
		CameraRig.spawn_edge(Vector2i(COLS - 1, ROWS - 1), board), CameraRig.Edge.SOUTH, "SE corner"
	)
	# nearer to one edge than another by a cell: no tie, the nearer wins
	assert_eq(CameraRig.spawn_edge(Vector2i(2, 1), board), CameraRig.Edge.NORTH)
	assert_eq(CameraRig.spawn_edge(Vector2i(1, 2), board), CameraRig.Edge.WEST)


func test_a_spawn_point_a_cell_off_each_edge_opens_on_that_edges_quarter() -> void:
	# the sim's spawn point can sit outside the board; without holding it on the board
	# `world_to_cell` answers NO_CELL, which would read as west for every edge
	var size := Vector2(PHONE_CANVAS)
	var half := Vector2(COLS, ROWS) / 2.0
	var cases := [
		[Vector3(-half.x - 1.0, 0.0, 0.5), Vector2(0.25, 0.5)],
		[Vector3(half.x + 1.0, 0.0, 0.5), Vector2(0.75, 0.5)],
		[Vector3(0.5, 0.0, -half.y - 1.0), Vector2(0.5, 0.25)],
		[Vector3(0.5, 0.0, half.y + 1.0), Vector2(0.5, 0.75)],
	]
	for item in cases:
		var spawn: Vector3 = item[0]
		var want: Vector2 = item[1]
		var rig := _rig()
		rig.start_view(spawn, 2.0, _min_pixels())
		var share: Vector2 = rig.camera().unproject_position(spawn) / size
		assert_lt((share - want).length(), 0.005, "%s share %s, want %s" % [spawn, share, want])


func test_the_spawn_lands_a_quarter_of_the_way_in_on_every_edge() -> void:
	# expected shares are the design's quarter and three quarters, not read from the rig
	var size := Vector2(PHONE_CANVAS)
	var cases := [
		[Vector2i(0, 12), Vector2(0.25, 0.5)],
		[Vector2i(COLS - 1, 12), Vector2(0.75, 0.5)],
		[Vector2i(20, 0), Vector2(0.5, 0.25)],
		[Vector2i(20, ROWS - 1), Vector2(0.5, 0.75)],
	]
	for item in cases:
		var cell: Vector2i = item[0]
		var rig := _rig()
		var spawn := BoardSpace.cell_to_world(cell.x, cell.y)
		rig.start_view(spawn, 2.0, _min_pixels())
		var share: Vector2 = rig.camera().unproject_position(spawn) / size
		var want: Vector2 = item[1]
		assert_lt((share - want).length(), 0.005, "%s share %s, want %s" % [cell, share, want])


func test_the_start_depth_draws_the_spawn_on_its_quarter_at_any_pitch() -> void:
	var canvas := Vector2(PHONE_CANVAS)
	var fov := 20.0
	var distance := 30.0
	var screen_height := 2.0 * distance * tan(deg_to_rad(fov) / 2.0)
	var spawn := Vector2(3.0, -2.0)
	var wants := {CameraRig.Edge.NORTH: 0.25, CameraRig.Edge.SOUTH: 0.75}
	for pitch in [CameraRig.MIN_PITCH, CameraRig.MAX_PITCH]:
		for edge in wants:
			var depth := CameraRig.start_depth(screen_height, pitch, fov, edge)
			var pan := CameraRig.start_pan_for(
				spawn, Vector2(0.0, depth), CameraRig.YAW_DEGREES, edge
			)
			var eye := (
				Vector3(pan.x, 0.0, pan.y)
				+ CameraRig.eye_offset(distance, pitch, CameraRig.YAW_DEGREES)
			)
			var basis := CameraRig.view_basis(pitch, CameraRig.YAW_DEGREES)
			var at := CameraRig.project(Vector3(spawn.x, 0.0, spawn.y), eye, basis, fov, canvas)
			# the pan is a 32-bit Vector2, so the share is only good to about 1e-6
			assert_almost_eq(at.y / canvas.y, wants[edge], 1e-4, "%s at %s" % [edge, pitch])
