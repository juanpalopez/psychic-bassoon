## Which building a tap on the ground means.
class_name SitePicker
extends RefCounted

## How far beside a building a tap still counts, in cells.
const ROOM := 0.35
## How wide the castle, its keep, and a house or a tower are drawn, in cells.
const CASTLE_WIDE := 3.2
const KEEP_WIDE := 1.6
const HOUSE_WIDE := 1.6


## The building the player sees under a tap: the nearest one the ray from the camera meets, up to
## its drawn height, else the site on or right beside the ground there. Null for open ground.
static func along(state: StrongholdState, origin: Vector3, normal: Vector3) -> StrongholdBuilding:
	var best: StrongholdBuilding = null
	var best_way := INF
	for site: StrongholdBuilding in [state.castle] + state.sites:
		if site.level == 0:
			continue
		for box in _boxes(state.map, site):
			var hit: Variant = box.intersects_ray(origin, normal)
			if hit != null and origin.distance_to(hit) < best_way:
				best = site
				best_way = origin.distance_to(hit)
	if best != null:
		return best
	var ground: Variant = BoardSpace.ground_hit(origin, normal)
	if ground == null:
		return null
	return at(state, Vector2(ground.x, ground.z) + BoardSpace.size() / 2.0)


## The castle or the site whose cells lie under or right beside `point` (in cells), or null.
static func at(state: StrongholdState, point: Vector2) -> StrongholdBuilding:
	var best: StrongholdBuilding = null
	var best_gap := ROOM
	for site: StrongholdBuilding in [state.castle] + state.sites:
		for index in site.cells:
			var gap := _gap(Rect2(state.map.cell_at(index), Vector2.ONE), point)
			if gap < best_gap:
				best = site
				best_gap = gap
	return best


static func _gap(cell: Rect2, point: Vector2) -> float:
	return point.distance_to(point.clamp(cell.position, cell.end))


## The room a building is drawn in: a wall cell by cell, the castle as its walls and its keep, so
## that the ground seen beside the keep is not taken for the castle.
static func _boxes(map: StrongholdMap, site: StrongholdBuilding) -> Array[AABB]:
	var boxes: Array[AABB] = []
	var tall := BuildingsView.height_of(site)
	var foot := BoardSpace.point_to_world(site.x, site.y)
	match site.type:
		&"wall":
			for index in site.cells:
				var cell := map.cell_at(index)
				boxes.append(
					AABB(BoardSpace.point_to_world(cell.x, cell.y), Vector3(1.0, tall, 1.0))
				)
		&"castle":
			var walls := tall - BuildingsView.KEEP_ROOF_HEIGHT
			boxes.append(_box(foot, CASTLE_WIDE, walls / BuildingsView.KEEP))
			boxes.append(_box(foot, KEEP_WIDE, tall))
		_:
			boxes.append(_box(foot, HOUSE_WIDE, tall))
	return boxes


static func _box(foot: Vector3, wide: float, tall: float) -> AABB:
	return AABB(foot - Vector3(wide, 0.0, wide) / 2.0, Vector3(wide, tall, wide))
