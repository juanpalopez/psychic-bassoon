## The Camp Cook's stew lands on the road: every pool of every throw stays inside the road band.
extends GutTest

const SEEDS: Array[int] = [1, 2, 3, 7]
const STEP := 0.15


func _line(route: Route) -> PackedVector3Array:
	var line := PackedVector3Array()
	var d := 0.0
	while d <= route.total:
		var point := route.position_at(d)
		line.append(Vector3(point.x, 0.0, point.y))
		d += STEP
	return line


## How far from the middle line the rim of the widest-reaching pool gets, over throws made all
## along `line`, looking up the road and down it.
func _farthest(line: PackedVector3Array) -> float:
	return maxf(_farthest_one_way(line, 1.0), _farthest_one_way(line, -1.0))


func _farthest_one_way(line: PackedVector3Array, way: float) -> float:
	var farthest := 0.0
	var total := CookLanding.length_of(line)
	var at := 0.0
	while at <= total:
		var from := CookLanding.point_at(line, at)
		var ahead := (
			(CookLanding.point_at(line, at + 0.5) - CookLanding.point_at(line, at - 0.5)) * way
		)
		var spots := CookLanding.spots(line, from, atan2(-ahead.z, ahead.x))
		for i in spots.size():
			var pool := CookLanding.pool(spots[i], i, 1.0, 0.1)
			for s in 24:
				var angle := TAU * s / 24.0
				var rim := Vector3(cos(angle), 0.0, sin(angle)) * CookLanding.pool_reach(angle)
				var point := pool * rim
				var near := CookLanding.point_at(line, CookLanding.along_of(line, point))
				var off := Vector2(point.x - near.x, point.z - near.z).length()
				farthest = maxf(farthest, off)
		at += 1.0
	return farthest


func test_every_pool_stays_on_the_game_boards_road() -> void:
	for board_seed in SEEDS:
		var game := Game.create(board_seed)
		var half := game.map.road_width / 2.0
		for route: Route in game.routes:
			var farthest := _farthest(_line(route))
			assert_between(farthest, 0.1, half, "seed %d" % board_seed)


func test_every_pool_stays_on_the_narrow_strip_boards_road() -> void:
	for board_seed in SEEDS:
		var game := Game.create_on_strip_valley(board_seed)
		var half := game.map.road_width / 2.0
		for route: Route in game.routes:
			var farthest := _farthest(_line(route))
			assert_between(farthest, 0.1, half, "seed %d" % board_seed)


func test_pools_land_ahead_the_way_the_cook_looks() -> void:
	var line := PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)])
	var from := Vector3(5.0, 0.0, 0.0)
	for spot in CookLanding.spots(line, from, 0.0):
		assert_gt(spot.origin.x, 6.0)
		assert_almost_eq(spot.basis.x.x, 1.0, 1e-5)
	for spot in CookLanding.spots(line, from, PI):
		assert_lt(spot.origin.x, 4.0)
		assert_almost_eq(spot.basis.x.x, -1.0, 1e-5)


func test_near_an_end_of_the_road_the_pools_stay_apart() -> void:
	var line := PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)])
	for case: Array in [[Vector3(10.0, 0.0, 0.0), 0.0], [Vector3(0.2, 0.0, 0.0), PI]]:
		var spots := CookLanding.spots(line, case[0], case[1])
		for i in spots.size():
			assert_almost_eq(spots[i].basis.determinant(), 1.0, 1e-4)
			assert_between(spots[i].origin.x, 0.29, 9.71)
		assert_almost_eq(absf(spots[0].origin.x - spots[2].origin.x), 1.1, 1e-3)


func test_no_road_no_pools() -> void:
	assert_eq(CookLanding.spots(PackedVector3Array(), Vector3.ZERO, 0.0).size(), 0)


func test_the_shapes_have_faces() -> void:
	var uv := Rect2(0.2, 0.2, 0.1, 0.1)
	for mesh: ArrayMesh in [CookMeshes.puddle(uv), CookMeshes.drop(uv), CookMeshes.puff()]:
		assert_gt(mesh.surface_get_array_len(0), 0)
