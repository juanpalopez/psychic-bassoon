## What one valley section returns (#381): its strip's road, sockets, terrain and walkable
## ground, all in whole-board cell coordinates. The stitcher merges the six into one `GameMap`.
## The per-cell layers cover the section's strip only, stored row by row.
class_name SectionResult
extends RefCounted

## Why a socket is where it is, so the validators can ask for the right ones.
enum Tag { LOW, HIGH, BEND, MERGE, BANK }

const VALLEY := preload("res://content/valley/valley_rules.gd")

var id: int = 0
## The kind of section (a `ValleyPlan.Id`) and the empty cells (right, bottom) its socket blocks
## keep from the rect's edges, both from the slot.
var role: int = 0
var margin := Vector2i(VALLEY.STRIP_RIGHT_MARGIN, 0)
## The shortest straight runs on both sides of a turn that make it a bend (see `SectionSockets`).
var bend_run: int = 1
## The road band's width in cells; 0 (the strip valley) keeps blocks to the one-cell road rules.
var road_width: float = 0.0
var rect := Rect2i()
## The main road through the strip, from the slot's entry to its exit.
var road: Array[Vector2i] = []
## The curve foes walk through this strip when its road is a spline (`road` is its cells), else
## null: the stitcher then joins the road's cell centres.
var road_curve: RoadCurve = null
## The fork's second lane through this strip (#481), from the slot's `branch_entry` to its
## `branch_exit` in unit steps; empty when the strip has one road. The stitcher builds the branch
## route from each strip's branch where it has one and its road where it does not.
var branch: Array[Vector2i] = []
## The curve foes walk along the branch when it is a spline, else null (the cells' centres).
var branch_curve: RoadCurve = null
## The second road's cells before the main road (the feeder), ending next to the cell where it
## joins; only the section that holds the merge fills it.
var feeder: Array[Vector2i] = []
## The curve foes walk along the feeder when it is a spline (`feeder` is its cells), else null:
## the stitcher then joins the feeder's cell centres.
var feeder_curve: RoadCurve = null
## The road cell the feeder joins (-1, -1 without a feeder).
var feeder_join := Vector2i(-1, -1)
## The anchors (top-left cells) of the 2x2 socket blocks, each with its elevation level (0 to 2)
## and `Tag`, in parallel arrays.
var sockets: Array[Vector2i] = []
var socket_levels: Array[int] = []
var socket_tags: Array[int] = []
## One terrace (0 to `TERRAIN_LEVELS - 1`) and one `GameMap.Region` per cell of the strip, and
## whether a hero can stand there (1) or not (0: water, cliff, rock).
var heights := PackedByteArray()
var regions := PackedByteArray()
var walkable := PackedByteArray()
## The river's cells in this strip, top to bottom, the road's bridges over it and the cells of
## the bridges only a hero can use.
var river: Array[Vector2i] = []
var bridges: Array[GameMap.Bridge] = []
var hero_bridges: Array[Vector2i] = []
## How many of the last sockets a map piece placed (#574); the section's own socket range leaves
## them out.
var piece_sockets: int = 0


## An empty result for a slot: terrace 0, meadow, walkable everywhere.
static func create(slot: ValleyPlan.Slot) -> SectionResult:
	var result := SectionResult.new()
	result.id = slot.id
	result.role = slot.role if slot.role >= 0 else slot.id
	result.margin = slot.margin
	result.bend_run = slot.bend_run
	result.road_width = slot.road_width
	result.rect = slot.rect
	var count := slot.rect.size.x * slot.rect.size.y
	result.heights.resize(count)
	result.regions.resize(count)
	result.regions.fill(GameMap.Region.MEADOW)
	result.walkable.resize(count)
	result.walkable.fill(1)
	return result


## A result of its own with the same content: the arrays and layers are copied, the curves and the
## bridges (which nothing changes after the section is drawn) are shared. A map piece is written
## into a copy and kept only when the checks still pass.
func copy() -> SectionResult:
	var other := SectionResult.new()
	other.id = id
	other.role = role
	other.margin = margin
	other.bend_run = bend_run
	other.road_width = road_width
	other.rect = rect
	other.road = road.duplicate()
	other.road_curve = road_curve
	other.branch = branch.duplicate()
	other.branch_curve = branch_curve
	other.feeder = feeder.duplicate()
	other.feeder_curve = feeder_curve
	other.feeder_join = feeder_join
	other.sockets = sockets.duplicate()
	other.socket_levels = socket_levels.duplicate()
	other.socket_tags = socket_tags.duplicate()
	other.heights = heights.duplicate()
	other.regions = regions.duplicate()
	other.walkable = walkable.duplicate()
	other.river = river.duplicate()
	other.bridges = bridges.duplicate()
	other.hero_bridges = hero_bridges.duplicate()
	other.piece_sockets = piece_sockets
	return other


## True when the cell is inside the section's strip.
func has_cell(cell: Vector2i) -> bool:
	return rect.has_point(cell)


func height_at(cell: Vector2i) -> int:
	return heights[_index(cell)]


func set_height(cell: Vector2i, level: int) -> void:
	heights[_index(cell)] = level


func region_at(cell: Vector2i) -> int:
	return regions[_index(cell)]


func set_region(cell: Vector2i, region: int) -> void:
	regions[_index(cell)] = region


func is_walkable(cell: Vector2i) -> bool:
	return walkable[_index(cell)] == 1


func set_walkable(cell: Vector2i, value: bool) -> void:
	walkable[_index(cell)] = 1 if value else 0


## Adds a socket block anchored at `anchor`.
func add_socket(anchor: Vector2i, level: int, tag: int) -> void:
	sockets.append(anchor)
	socket_levels.append(level)
	socket_tags.append(tag)


func _index(cell: Vector2i) -> int:
	assert(has_cell(cell), "cell %s is outside the section" % cell)
	return (cell.y - rect.position.y) * rect.size.x + (cell.x - rect.position.x)
