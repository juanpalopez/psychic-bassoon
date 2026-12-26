## The building sites of the valley stand on open ground, and each wall line closes its pass.
extends GutTest

const VALLEY := preload("res://content/stronghold/valley_map.gd")
const RULES := preload("res://content/stronghold/rules.gd")


func test_every_site_stands_on_its_own_area() -> void:
	var map := StrongholdMap.valley()
	for site in VALLEY.SITES:
		var middle: Vector2i = site.cells.get_center()
		if site.types != VALLEY.WALLS:
			assert_eq(map.area_of(middle), site.area, "site %s" % site.cells)


func test_no_two_sites_share_a_cell() -> void:
	for i in VALLEY.SITES.size():
		assert_false(VALLEY.SITES[i].cells.intersects(VALLEY.CASTLE), "site %d" % i)
		for j in range(i + 1, VALLEY.SITES.size()):
			assert_false(VALLEY.SITES[i].cells.intersects(VALLEY.SITES[j].cells), "%d, %d" % [i, j])


func test_the_five_walls_of_the_heartkeep_close_it() -> void:
	var map := StrongholdMap.valley()
	var closed := map.links.duplicate()
	for site in VALLEY.SITES:
		if site.types != VALLEY.WALLS or site.area != 0:
			continue
		for y in range(site.cells.position.y, site.cells.end.y):
			for x in range(site.cells.position.x, site.cells.end.x):
				for from in map.ground.size():
					for step in 8:
						if closed[from * 8 + step] == map.index(Vector2i(x, y)):
							closed[from * 8 + step] = StrongholdMap.NO_CELL
	map.links = closed
	var field := FlowField.toward(map, PackedInt32Array([map.index(VALLEY.CASTLE.get_center())]))
	for cave in VALLEY.CAVES:
		# the field runs from the castle outwards along the same links
		assert_false(field.is_reached(cave.cell), "cave %s" % cave.cell)


func test_every_building_has_three_levels() -> void:
	for type: StringName in RULES.BUILDINGS:
		assert_eq(RULES.BUILDINGS[type].cost.size(), 3, type)
		assert_eq(RULES.BUILDINGS[type].hp.size(), 3, type)
