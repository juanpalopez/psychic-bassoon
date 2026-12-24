## The crown banners on the cliffs (#621): where they may hang.
extends GutTest

const SEEDS: Array[int] = [1, 7, 12, 40]


func _field(map_seed: int) -> TerrainField:
	return TerrainField.from_map(MapGen.generate_layout_valley(map_seed))


func test_banners_hang_well_apart_on_cliffs_with_room_and_never_over_the_road() -> void:
	for map_seed in SEEDS:
		var field := _field(map_seed)
		var map := field.map
		var spots := Banners.choose(field)
		assert_between(spots.size(), 1, Banners.MOST, "seed %d" % map_seed)
		for k in spots.size():
			var foot := spots[k].cell + spots[k].down
			var drop := field.level_at(spots[k].cell) - field.level_at(foot)
			assert_gte(drop, Banners.LEAST_DROP, "seed %d %s" % [map_seed, foot])
			if map.in_bounds(foot):
				assert_ne(map.tiles[foot.y][foot.x], GameMap.Tile.ROAD, "seed %d" % map_seed)
			for other in k:
				var apart := Vector2(spots[k].cell - spots[other].cell).length()
				assert_gte(apart, Banners.APART, "seed %d" % map_seed)


func test_the_same_map_hangs_the_same_banners() -> void:
	var first := Banners.choose(_field(7))
	var again := Banners.choose(_field(7))
	assert_eq(first.size(), again.size())
	for k in first.size():
		assert_eq(first[k].cell, again[k].cell)
		assert_eq(first[k].down, again[k].down)


func test_a_banner_looks_away_from_its_cliff_and_hangs_under_the_lip() -> void:
	var field := _field(7)
	for spot in Banners.choose(field):
		var stand := Banners.hang(field, spot)
		var looks := stand.basis.z.normalized()
		assert_almost_eq(looks.x, float(spot.down.x), 0.001)
		assert_almost_eq(looks.z, float(spot.down.y), 0.001)
		assert_lt(stand.origin.y, field.top_at(spot.cell))


## The review of #647: a banner reached into socket blocks, over the gorge and into the ground at
## its foot, on seeds the four above never met.
func test_on_many_maps_a_banner_keeps_out_of_sockets_the_river_and_the_ground() -> void:
	var mesh := ModelLoader.mesh(Banners.MODEL)
	for map_seed in range(1, 101):
		var field := _field(map_seed)
		var map := field.map
		var spots := Banners.choose(field)
		assert_between(spots.size(), 1, Banners.MOST, "seed %d" % map_seed)
		var wrong: Array[String] = []
		for spot in spots:
			var side := Vector2i(spot.down.y, spot.down.x)
			var bottom := (Banners.hang(field, spot) * mesh.get_aabb()).position.y
			for k in range(-1, 2):
				var foot := spot.cell + side * k + spot.down
				if field.is_gorge(foot):
					wrong.append("gorge %s" % foot)
				for anchor in map.sockets:
					if Rect2i(anchor, Vector2i.ONE * map.footprint).has_point(foot):
						wrong.append("socket %s" % foot)
				if bottom < field.surface_height(foot):
					wrong.append("sunk %s" % foot)
		assert_eq(wrong, [] as Array[String], "seed %d" % map_seed)
