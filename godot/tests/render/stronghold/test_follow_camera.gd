extends GutTest

const PHONE := Vector2(1560, 720)

var _camera: FollowCamera


func before_each() -> void:
	var map := StrongholdMap.valley()
	BoardSpace.use_map(map.cols, map.rows)
	_camera = add_child_autofree(FollowCamera.new())


func after_each() -> void:
	BoardSpace.reset()


func test_it_looks_at_the_point_it_follows() -> void:
	var point := BoardSpace.point_to_world(20.0, 12.0)
	_camera.follow(point, 0.0, true)
	var middle := _camera.get_viewport().get_visible_rect().size / 2.0
	assert_almost_eq(_camera.cell_point(middle), Vector2(20.0, 12.0), Vector2.ONE * 0.05)


func test_it_eases_towards_a_point_that_moved() -> void:
	_camera.follow(Vector3.ZERO, 0.0, true)
	var start := _camera.position.x
	_camera.follow(Vector3(10.0, 0.0, 0.0), 0.1)
	assert_between(_camera.position.x - start, 1.0, 9.0)


func test_the_overview_has_room_for_the_whole_map() -> void:
	var size := BoardSpace.size()
	for aspect: float in [4.0 / 3.0, PHONE.x / PHONE.y]:
		var high := FollowCamera.cells_high_for(size, aspect)
		assert_gt(high * aspect, size.x)
		assert_gt(high, size.y * sin(deg_to_rad(FollowCamera.PITCH_MAP)))
