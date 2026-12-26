## Which building a tap on the ground means.
class_name SitePicker
extends RefCounted

## How far beside a building a tap still counts, in cells.
const ROOM := 0.35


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
