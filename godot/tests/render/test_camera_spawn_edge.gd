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
