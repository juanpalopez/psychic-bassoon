## The building sites of the valley stand on open ground, and each wall line closes its pass.
extends GutTest

const VALLEY := preload("res://content/stronghold/valley_map.gd")
const RULES := preload("res://content/stronghold/rules.gd")


func test_every_site_stands_on_its_own_area() -> void:
	var map := StrongholdMap.valley()
	for site in VALLEY.SITES:
		if site.types == VALLEY.WALLS:
			continue
		for y in range(site.cells.position.y, site.cells.end.y):
			for x in range(site.cells.position.x, site.cells.end.x):
				assert_eq(map.area_of(Vector2i(x, y)), site.area, "site %s" % site.cells)


func test_no_two_sites_share_a_cell() -> void:
	for i in VALLEY.SITES.size():
		assert_false(VALLEY.SITES[i].cells.intersects(VALLEY.CASTLE), "site %d" % i)
		for j in range(i + 1, VALLEY.SITES.size()):
			assert_false(VALLEY.SITES[i].cells.intersects(VALLEY.SITES[j].cells), "%d, %d" % [i, j])


func test_the_walls_of_every_area_close_it() -> void:
	for area in 5:
		var field := _field_behind_walls(area)
		for cave in VALLEY.CAVES:
			# the walls of the middle keep every cave out, those of an area its own caves
			if area == 0 or cave.area == area:
				assert_false(field.is_reached(cave.cell), "area %d, cave %s" % [area, cave.cell])


## The way to the castle when nobody can step on the walls of `area`.
func _field_behind_walls(area: int) -> FlowField:
	var map := StrongholdMap.valley()
	for site in VALLEY.SITES:
		if site.types != VALLEY.WALLS or site.area != area:
			continue
		for y in range(site.cells.position.y, site.cells.end.y):
			for x in range(site.cells.position.x, site.cells.end.x):
				map.ground[map.index(Vector2i(x, y))] = StrongholdMap.Ground.CLIFF
	map._link_cells()
	return FlowField.toward(map, PackedInt32Array([map.index(VALLEY.CASTLE.get_center())]))


func test_every_building_has_three_levels() -> void:
	for type: StringName in RULES.BUILDINGS:
		assert_eq(RULES.BUILDINGS[type].cost.size(), 3, type)
		assert_eq(RULES.BUILDINGS[type].hp.size(), 3, type)
		if RULES.BUILDINGS[type].has("pay"):
			assert_eq(RULES.BUILDINGS[type].pay.size(), 3, type)
	for type: StringName in RULES.SHOOTERS:
		assert_eq(RULES.SHOOTERS[type].damage.size(), 3, type)
		assert_eq(RULES.SHOOTERS[type].range.size(), 3, type)
