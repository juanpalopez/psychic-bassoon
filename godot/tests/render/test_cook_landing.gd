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


## How far from the middle line the rim of the widest-reaching pool gets, over throws landing
## all along `line`, thrown up the road and down it.
func _farthest(line: PackedVector3Array) -> float:
	return maxf(_farthest_one_way(line, 1.0), _farthest_one_way(line, -1.0))


func _farthest_one_way(line: PackedVector3Array, way: float) -> float:
	var farthest := 0.0
	var total := CookLanding.length_of(line)
	var at := 0.0
	while at <= total:
		var target := CookLanding.point_at(line, at)
		var from := CookLanding.point_at(line, at - 2.0 * way)
		var spots := CookLanding.spots(line, target, from)
		for i in spots.size():
			var pool := CookLanding.pool(spots[i], i, 1.0, 0.1)
			for s in 24:
				var angle := TAU * s / 24.0
				var rim := Vector3(cos(angle), 0.0, sin(angle)) * CookLanding.pool_reach(angle)
				var point := pool * rim
				var near := CookLanding.point_at(line, CookLanding.along_of(line, point))
				var off := Vector2(point.x - near.x, point.z - near.z).length()
				# past an end there is no road to measure from
				if at > 1.2 and at < total - 1.2:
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


func test_the_pools_are_centred_where_the_throw_lands() -> void:
	var line := PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)])
	var target := Vector3(6.0, 0.0, 0.3)
	for from: Vector3 in [Vector3(4.0, 0.0, 0.0), Vector3(8.0, 0.0, 0.0)]:
		var spots := CookLanding.spots(line, target, from)
		var way := 1.0 if from.x < target.x else -1.0
		assert_almost_eq(spots[1].origin.x, target.x, 1e-4)
		assert_almost_eq(spots[1].origin.z, target.z, 0.05, "not snapped to the road's middle")
		assert_almost_eq(spots[1].basis.x.x, way, 1e-5)
		assert_almost_eq(spots[2].origin.x - spots[0].origin.x, 1.1 * way, 1e-4)


func test_at_an_end_of_the_road_the_pools_stay_apart() -> void:
	var line := PackedVector3Array([Vector3.ZERO, Vector3(10.0, 0.0, 0.0)])
	for x: float in [0.0, 10.0]:
		var spots := CookLanding.spots(line, Vector3(x, 0.0, 0.0), Vector3(5.0, 0.0, 0.0))
		for spot in spots:
			assert_almost_eq(spot.basis.determinant(), 1.0, 1e-4)
		assert_almost_eq(spots[1].origin.x, x, 1e-4)
		assert_almost_eq(absf(spots[0].origin.x - spots[2].origin.x), 1.1, 1e-3)


func test_no_road_no_pools() -> void:
	assert_eq(CookLanding.spots(PackedVector3Array(), Vector3.ZERO, Vector3.ZERO).size(), 0)


func test_the_shapes_have_faces() -> void:
	var uv := Rect2(0.2, 0.2, 0.1, 0.1)
	for mesh: ArrayMesh in [CookMeshes.puddle(uv), CookMeshes.drop(uv), CookMeshes.puff()]:
		assert_gt(mesh.surface_get_array_len(0), 0)
