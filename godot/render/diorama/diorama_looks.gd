## The diorama props' sizes in one place: the road bed and the bridges. Their colours are in the
## diorama's one palette, `TerrainPalette` (render/paper/terrain_palette.gd). Render-only
## numbers: none of them changes the game.
class_name DioramaLooks
extends RefCounted

## The road bed, in cells. A bed is `ROAD_WIDTH` wide (`ROAD_WOBBLE` is the slack the cuts and the
## scenery leave round its edge), and it sits `BED_LIFT` above the
## terrain top, under where the foes walk (`TerrainField.ROAD_HEIGHT`), with a paper lip
## `LIP_HEIGHT` above it along each edge, so it reads as a bed sunk between its lips. The lip's
## crest is `LIP_CREST` in from the outer edge and it falls to the bed over `LIP_WIDTH`; the outer
## edge meets the ground `EDGE_LIFT` above the terrain top.
## This is the old boards' width (`GameMap.road_width` defaults to it, a test checks); a map with a
## wide band carries its own.
const ROAD_WIDTH := 0.9
const ROAD_WOBBLE := 0.025
const BED_LIFT := 0.006
const LIP_HEIGHT := 0.12
const LIP_CREST := 0.03
const LIP_WIDTH := 0.09
## How wide the curb is painted, from the outer edge in (cells).
const CURB_WIDTH := 0.16
const EDGE_LIFT := 0.002
## Drawing only: the route's polyline is rounded by this many corner-cutting passes (Chaikin),
## then thinned to points at most `ROAD_STEP` apart where it runs straight, and no further than
## `ROAD_BEND_DEGREES` off line where it bends.
const ROAD_SMOOTH_PASSES := 4
const ROAD_STEP := 0.75
const ROAD_BEND_DEGREES := 6.0
## A road carries on this many cells past the board edge it enters from: just behind the portal
## the foes come out of (`Landmarks`), which hides its end.
const ROAD_RUN_OUT := 0.75
## A point of a later route this close to an earlier route's line is on that road already (the
## second route runs on the main road after the join).
const JOIN_EPSILON := 0.02
## The round flagstone yard under the Heartstone: its radius in cells (inside the 2x2 block), or,
## when part of the block stands on a higher terrace, the round end of the road in its last cell.
const HEART_YARD_RADIUS := 0.92
const HEART_CAP_RADIUS := 0.47
## On a road wider than the old one, the yard is at least this much wider than the road's half
## width (a lip's width, so the yard still reads as a round end to the road).
const HEART_YARD_MARGIN := 0.1
## The bed is cut for a bridge over its cell grown this far across the road (cells each side) at
## the old width; `RoadDimensions.bed_cut_across` grows it for a wider road.
const BED_CUT_ACROSS := 1.0

## The bed runs under a bridge's ends by this much (cells), and a dark sheet lies this far under
## the planks' tops.
const BED_UNDER_DECK := 0.01
const GAP_DEPTH := 0.04
## The bridges: a flat deck `BRIDGE_SPAN` cells long centred on the bridge cell (its ends rest on
## the banks, over the road bed's cut ends), of `PLANKS` planks `DECK_WIDTH` across. Its top is
## where foes and guards stand on a bridge cell
## (`TerrainField.ROAD_HEIGHT` above the banks), so it does not sag. A crossing of several bridge
## cells is one bridge, `BRIDGE_SPAN` plus a cell for each cell more. The road bed stops just
## under the deck's ends.
const BRIDGE_SPAN := 1.7
## On a road wider than the old one the deck is this much longer, and this much wider than the
## road's own growth, so the bridge reads as its own object. The old narrow boards keep the
## small deck: a longer one would run its posts onto the tower pads by the bank.
const WIDE_SPAN_EXTRA := 0.4
const WIDE_DECK_EXTRA := 0.18
## The most bridge cells one crossing spans (the deck finds its banks no further out).
const BRIDGE_MAX_CELLS := 4
const PLANKS := 7
const DECK_WIDTH := 0.96
const PLANK_THICKNESS := 0.05
const PLANK_FILL := 0.9
## How far a plank's corner strays along the road, as a share of the gap between planks, so its
## edges are not ruled. Under 1, or neighbouring planks overlap.
const PLANK_JITTER := 0.9
## Posts at the four corners, their caps' inner faces on the deck's edge, so their middles stand
## `POST_OUT` from the road's at the old width: from `POST_DROP` under the deck to `POST_RISE`
## over it, with a pyramid cap and rope bindings (at these shares of the rise) as wide as
## `CAP_WIDTH`, on legs `LEG_WIDTH` across. `CAP_WIDTH` gives the bridge's footprint too
## (`RoadBedBuilder.deck_rect`). On the strip valley's one cell crossings a cap reaches up to 0.32
## cells into a socket block.
const POST_WIDTH := 0.3
const POST_RISE := 0.52
const POST_DROP := 0.18
const CAP_WIDTH := 0.34
const CAP_HEIGHT := 0.14
const POST_OUT := 0.65
const BINDING_AT: Array[float] = [0.3, 0.74]
const BINDING_HEIGHT := 0.1
const LEG_WIDTH := 0.2
## Wear, on a few planks of each bridge: an end broken off (no further than `BROKEN_INTO` inside
## the road's edge, one corner further than the other by `BROKEN_SLANT`), a
## crack this wide at one end, one end sunk this far.
const BROKEN_INTO := 0.02
const BROKEN_SLANT := 0.3
const CRACK_WIDTH := 0.07
const PLANK_SINK := 0.035
const SUNK_SHADE := 0.3
## Along each side, a flat rail `RAIL_HEIGHT` over the deck (its middle) on balusters about
## `BALUSTER_PITCH` apart, and a beam along the plank ends, its top `SIDE_BEAM_SINK` under theirs,
## `SIDE_BEAM_OUT` out from the deck's edge.
const RAIL_HEIGHT := 0.22
const RAIL_WIDTH := 0.07
const BALUSTER_WIDTH := 0.055
const BALUSTER_PITCH := 0.24
const SIDE_BEAM_OUT := 0.06
const SIDE_BEAM_SINK := 0.015
const SIDE_BEAM_WIDTH := 0.15
const SIDE_BEAM_HEIGHT := 0.09
## Under a deck more than `TRESTLE_MIN_DROP` above the ground at the bridge cell (a gorge), square
## legs stand in pairs at these shares of the span, `TRESTLE_OUT` across from the middle.
const TRESTLE_MIN_DROP := 0.3
const TRESTLE_AT: Array[float] = [0.32, 0.68]
const TRESTLE_OUT := 0.36
const TRESTLE_SIZE := 0.11

## How far a plank's tone may stray from the plank colour (a share either way).
const PLANK_TONE := 0.2

## The scenery scatter (#326). It covers the board and a ring `SCATTER_RING` cells past each
## edge (inside the diorama's `TerrainField.MARGIN`), in four chunks for culling: the board and
## `SCATTER_CENTRE_MARGIN` cells round it, and the ring beyond, each cut in two at the board's
## middle column. Ground cover (dirt and grass) and shrubs grow only in the two middle chunks;
## the ring holds the forest and the boulders in lighter meshes.
const SCATTER_RING := 32
const SCATTER_CENTRE_MARGIN := 6
## Past the board, regions come from smooth noise with a value every `OUTSIDE_NOISE_CELL` cells:
## forest above `OUTSIDE_FOREST_ABOVE` (less `OUTSIDE_FOREST_GROWTH` at full distance, so the
## forest thickens further out), boulders below `OUTSIDE_ROCKS_BELOW` on a second field, meadow
## elsewhere. Within `OUTSIDE_CARRY` cells of the edge, a forest or rocks edge cell carries on.
const OUTSIDE_NOISE_CELL := 6
const OUTSIDE_FOREST_ABOVE := 0.38
const OUTSIDE_FOREST_GROWTH := 0.3
const OUTSIDE_ROCKS_BELOW := 0.16
const OUTSIDE_CARRY := 3
## How far out (cells) the scatter reaches its full density and size.
const OUTSIDE_FULL := 12.0

## Props per cell, by prop and region (MEADOW, FOREST, ROCKS, DIRT) on the board.
const DENSITY := {
	"pine": [0.07, 0.3, 0.08, 0.0],
	"broadleaf": [0.025, 0.12, 0.0, 0.01],
	"shrub": [0.04, 0.2, 0.12, 0.08],
	"boulder": [0.05, 0.03, 0.4, 0.06],
	"dirt": [0.015, 0.0, 0.03, 0.6],
	"grass": [1.0, 0.48, 0.45, 0.34],
}
## Past the board, at full distance, the trees cover `OUTSIDE_COVER` times as much ground and
## each is up to `OUTSIDE_TREE_SCALE` times as big, so their count per cell is the table's times
## the cover over the size squared. The triangles go with the count: raising `OUTSIDE_COVER`
## raises them, raising `OUTSIDE_TREE_SCALE` lowers them (fewer, bigger trees).
const OUTSIDE_COVER := 3.0
const OUTSIDE_TREE_SCALE := 2.4
## The size each prop's mesh is built to (its footprint radius at scale 1, cells). A placement's
## footprint is measured on the mesh itself (`SceneryProps.reach`), so it never lies about it.
const PROP_RADIUS := {
	"pine": 0.56,
	"broadleaf": 0.34,
	"shrub": 0.2,
	"boulder": 0.34,
	"dirt": 0.3,
	"grass": 0.12,
}
## How much further than its footprint a prop keeps off the road, a socket or the Heartstone, a
## bridge and the river. A tree's crown leans over a tower, so trees keep well clear; grass and
## dirt may lie right against the road bed.
const KEEP_OFF_ROAD := {
	"pine": 0.3, "broadleaf": 0.3, "shrub": 0.1, "boulder": 0.1, "dirt": 0.0, "grass": 0.0
}
const KEEP_OFF_SOCKET := {
	"pine": 0.5, "broadleaf": 0.5, "shrub": 0.15, "boulder": 0.15, "dirt": 0.0, "grass": 0.0
}
const KEEP_OFF_BRIDGE := 0.15
const KEEP_OFF_RIVER := 0.1
## Size: on the board a prop is drawn at `SCALE_MIN` to `SCALE_MAX`; trees past the board grow up
## to `OUTSIDE_TREE_SCALE` times that at full distance. A tree's height strays by `TREE_STRETCH`.
const SCALE_MIN := 0.9
const SCALE_MAX := 1.3
const TREE_STRETCH := 0.15
## How much a prop's instance tint strays (a share either way), so no two read the same.
const TINT := 0.08
