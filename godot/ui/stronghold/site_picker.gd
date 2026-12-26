## Which building a tap on the ground means.
class_name SitePicker
extends RefCounted

## How far beside a building a tap still counts, in cells.
const ROOM := 0.35


## The building the player sees under a tap: the nearest one the ray from the camera meets, up to
## its drawn height, else the site on or right beside the ground there. Null for open ground.
static func along(state: StrongholdState, origin: Vector3, normal: Vector3) -> StrongholdBuilding:
	var best: StrongholdBuilding = null
	var best_way := INF
	for site: StrongholdBuilding in [state.castle] + state.sites:
		if site.level == 0:
			continue
		var tall := Vector3(1.0, BuildingsView.height_of(site), 1.0)
		for index in site.cells:
			var cell := state.map.cell_at(index)
			var box := AABB(BoardSpace.point_to_world(cell.x, cell.y), tall)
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
