extends GutTest

var _state: StrongholdState
var _tower: StrongholdBuilding


func before_each() -> void:
	_state = Stronghold.create(1)
	_tower = StrongholdKit.put(_state, &"spoolGuard")
	StrongholdKit.wall_line(_state, Rect2i(30, 25, 3, 1))
	BoardSpace.use_map(_state.map.cols, _state.map.rows)


func after_each() -> void:
	BoardSpace.reset()


func test_a_tap_on_any_cell_of_a_building_picks_it() -> void:
	for site in _state.sites:
		for index in site.cells:
			var middle := Vector2(_state.map.cell_at(index)) + Vector2.ONE * 0.5
			assert_eq(SitePicker.at(_state, middle), site)


func test_a_tap_on_the_castle_picks_the_castle() -> void:
	assert_eq(SitePicker.at(_state, Vector2(34.5, 21.5)), _state.castle)


func test_open_ground_picks_nothing_and_a_near_miss_still_counts() -> void:
	assert_null(SitePicker.at(_state, Vector2(34.5, 25.0)))
	var near := Vector2(28.0 - SitePicker.ROOM * 0.5, 18.0)
	assert_eq(SitePicker.at(_state, near), _tower)
	assert_null(SitePicker.at(_state, Vector2(28.0 - SitePicker.ROOM * 1.5, 18.0)))


## Taps the point `height` above a place, seen from the south at the near camera's pitch.
func _tap(point: Vector2, height: float) -> StrongholdBuilding:
	var seen := BoardSpace.point_to_world(point.x, point.y) + Vector3.UP * height
	var normal := Vector3(0.0, -sin(deg_to_rad(48.0)), -cos(deg_to_rad(48.0)))
	return SitePicker.along(_state, seen - normal * 40.0, normal)


func test_a_tap_on_the_castles_roof_picks_the_castle() -> void:
	var top := BuildingsView.height_of(_state.castle)
	for share: float in [0.1, 0.5, 0.95]:
		assert_eq(_tap(Vector2(34.5, 21.5), top * share), _state.castle)


func test_a_tap_on_the_ground_picks_what_stands_there() -> void:
	assert_eq(_tap(Vector2(29.0, 18.0), 0.0), _tower)
	assert_null(_tap(Vector2(34.5, 25.0), 0.0))


func test_the_ground_seen_beside_the_keep_is_not_the_castle() -> void:
	for x: float in [32.9, 36.1]:
		assert_null(_tap(Vector2(x, 18.3), 0.0))
	assert_eq(_tap(Vector2(34.5, 18.9), 0.0), _state.castle, "the keep hides this ground")
