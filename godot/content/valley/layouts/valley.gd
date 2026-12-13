## The valley's layout (#569, `docs/rfcs/2026-12-10-layout-library.md`, sections 3 and 9): the
## 3 by 2 shape of six zones on the 40 by 24 board. Places and jitters are whole cells, never
## percent: a row cut of 11 of 24 is not a whole percent, and a changed argument of `next_int`
## would change every later draw.
extends RefCounted

const LAYOUT := preload("res://content/valley/layout_rules.gd")

const DATA := {
	"id": "valley",
	"feature":
	"A river crossing between two meadows, a ridge above it and the keep at the far end.",
	"board": Vector2i(LAYOUT.COLS, LAYOUT.ROWS),
	# A tree of cuts. A cut splits its rectangle at `at` (a column for "x", a row for "y"), moved
	# by up to `jitter` cells either way; `low` is the side before the cut (left or above), `high`
	# the side after it. A side is a zone name or another cut, so the zones tile the board.
	"cuts":
	{
		"id": "left",
		"axis": "x",
		"at": 12,
		"jitter": 1,
		"low":
		{
			"id": "march_meadow",
			"axis": "y",
			"at": 11,
			"jitter": 1,
			"low": "outer_march",
			"high": "sunken_meadow",
		},
		"high":
		{
			"id": "right",
			"axis": "x",
			"at": 30,
			"jitter": 1,
			"low":
			{
				"id": "ridge_crossing",
				"axis": "y",
				"at": 11,
				"jitter": 1,
				"low": "broken_ridge",
				"high": "bluewater_crossing",
			},
			"high":
			{
				"id": "fold_heartkeep",
				"axis": "y",
				"at": 11,
				"jitter": 1,
				"low": "ancient_fold",
				"high": "heartkeep_approach",
			},
		},
	},
	# The layout's draws in order, one name each: a cut's jitter, the spawn, a gate, a river or the
	# Heartstone. It is the layout's own list and not a walk of the tree or "river, then gates":
	# every later draw from the stream follows it. Gates are drawn both before and after the
	# river, which reads `left`, `ridge_x` and the first crossing row.
	"draw":
	[
		"left",
		"right",
		"march_meadow",
		"ridge_crossing",
		"fold_heartkeep",
		"spawn",
		"march_gate",
		"ridge_gate",
		"river",
		"crossing_gate",
		"ridge_exit",
		"heartkeep_gate",
		"heartstone",
	],
	# The zones the road visits, in order; a gate lies between each pair of neighbours.
	"road":
	[
		"outer_march",
		"sunken_meadow",
		"bluewater_crossing",
		"broken_ridge",
		"ancient_fold",
		"heartkeep_approach",
	],
	# Where the road may cross a pair's shared border: `range` is whole cells along the border
	# (both included), counted from its `anchor` end ("start", the default: from the low end;
	# "end": back from the high end, so 1 is the last cell). The Crossing's gate has no range:
	# its row follows the river (`ValleyLayout`), and it names that river (`river`).
	"gates":
	[
		{"id": "march_gate", "from": "outer_march", "to": "sunken_meadow", "range": Vector2i(5, 6)},
		{
			"id": "crossing_gate",
			"from": "sunken_meadow",
			"to": "bluewater_crossing",
			"river": "river",
		},
		{
			"id": "ridge_gate",
			"from": "bluewater_crossing",
			"to": "broken_ridge",
			"range": Vector2i(6, 6),
			"anchor": "end",
		},
		{"id": "ridge_exit", "from": "broken_ridge", "to": "ancient_fold", "range": Vector2i(2, 3)},
		{
			"id": "heartkeep_gate",
			"from": "ancient_fold",
			"to": "heartkeep_approach",
			"range": Vector2i(4, 4),
		},
	],
	# The road starts on `edge` of the board on one of the cells `range` (along that edge).
	"spawn": {"edge": "west", "range": Vector2i(1, 4)},
	"heartstone": {"zone": "heartkeep_approach", "edge": "east", "range": Vector2i(19, 21)},
	# Source and mouth are an edge and a range of cells along it; the river wanders by up to
	# `wobble` cells off the straight line through `mids` waypoints and is `width` cells wide (to
	# the right of its centre line).
	"rivers":
	[
		{
			"id": "river",
			"source": {"edge": "north", "range": Vector2i(11, 14)},
			"mouth": {"edge": "south", "range": Vector2i(15, 18)},
			"mids": 2,
			"wobble": 2,
			"width": 2,
		},
	],
	# The fork (#481): the road splits into two lanes at the `split` gate and they meet again at the
	# `merge` gate, with the river's gate (the one without a range) between the two zones the
	# lanes run through. A layout with no `fork` has one road, and the hero crosses the river on
	# its bridge.
	"fork": {"split": "march_gate", "merge": "ridge_gate"},
	# The flips the seed may pick (`LayoutFlip`: "x", "y", "xy"); none yet. The draw assumes the road
	# runs west to east and the lower lane is below (#572 audit): the Crossing enters on its west
	# side and its rows are searched downward, `section_road` walks left to right, the Crossing's
	# sockets are counted on the west bank and the Ancient Fold's feeder starts at its top right
	# corner. A flip joins this list only when seeds 1..300 pass `ValleyChecks` with it.
	"mirror": [],
	# The zones in road order, with the `ValleyPlan.Id` each one plays (its kind), for the checks
	# and the hero graph.
	"zones":
	[
		{"name": "outer_march", "role": 0},
		{"name": "sunken_meadow", "role": 3},
		{"name": "bluewater_crossing", "role": 2},
		{"name": "broken_ridge", "role": 1},
		{"name": "ancient_fold", "role": 4},
		{"name": "heartkeep_approach", "role": 5},
	],  # Numbers measured for this layout. `hero_start` is the zone the hero's walk is measured from;
	# `hero_caps` the most steps it may need from there to the middle of a kind of zone
	# (`ValleyPlan.Id`, steps). Measured over seeds 1..300 and 3001..3300 on 40 by 24 with the
	# real regions and the fork on (worst Broken Ridge 33, Crossing 21, Heartkeep 35; the hero
	# crosses on either bridge), plus 4 steps. Before the fork and the regions: 44, 22, 36 over
	# seeds 1..3000.
	"tuning":
	{
		"hero_start": "sunken_meadow",
		"hero_caps": [Vector2i(1, 37), Vector2i(2, 25), Vector2i(5, 39)],
	},
}
