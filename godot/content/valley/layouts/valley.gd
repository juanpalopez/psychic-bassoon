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
	# The order the cuts' jitters are drawn from the layout's stream, one draw each. It is the
	# layout's own list and not a walk of the tree: every later draw from the stream follows it.
	"draw": ["left", "right", "march_meadow", "ridge_crossing", "fold_heartkeep"],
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
	],
}
