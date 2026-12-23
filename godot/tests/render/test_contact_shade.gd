## The shade the road and the sockets keep on the grass beside them.
extends GutTest


func test_it_fades_from_a_things_edge() -> void:
	assert_eq(ContactShade.strength(-0.2), 1.0, "under it")
	assert_almost_eq(ContactShade.strength(ContactShade.REACH / 2.0), 0.5, 1e-6)
	assert_eq(ContactShade.strength(ContactShade.REACH), 0.0, "out of reach")


func test_the_road_and_the_sockets_shade_the_ground_and_open_grass_is_clear() -> void:
	var game := Game.create(1)
	var field := TerrainField.from_map(game.map, game.routes)
	var picture := ContactShade.image(field)
	for cell: Vector2i in [game.map.path[4], game.map.path[game.map.path.size() / 2]]:
		assert_gt(_at(picture, Vector2(cell) + Vector2(0.5, 0.5)), 0.95, "road %s" % cell)
	var half := float(game.map.footprint) / 2.0
	for anchor in game.map.sockets:
		assert_gt(_at(picture, Vector2(anchor) + Vector2(half, half)), 0.95, "socket %s" % anchor)
	var clear := 0
	for row in game.map.rows:
		for col in game.map.cols:
			if _at(picture, Vector2(col + 0.5, row + 0.5)) == 0.0:
				clear += 1
	assert_gt(clear, game.map.rows * game.map.cols / 3, "most grass is in the open")


func _at(picture: Image, sim: Vector2) -> float:
	var pixel := Vector2i((sim + Vector2.ONE * ContactShade.MARGIN) * ContactShade.PIXELS)
	return picture.get_pixelv(pixel).r
