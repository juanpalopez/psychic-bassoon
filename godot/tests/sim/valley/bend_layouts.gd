## Layouts with a bent river and two Bluewater Crossings (#588,
## `docs/rfcs/2026-12-10-layout-library.md`, step 7): test data, never part of the game. Nothing
## in `godot/content` names them, so no flag or seed can pick them. BEND is one river that runs in
## an N (down through the middle column, east along the south, up through the east column and out
## by the east edge) and is crossed twice, by two Crossings; TWIN is the same zones with two
## rivers, one for each Crossing. The cuts, ranges and waypoints were tuned by measuring seeds
## 1..300 (the Crossings need the river's far bank in reach of the exit, the Ridge room between
## its entry and exit, and the Heartkeep Approach room to turn to the east edge). The hero caps
## are the worst steps over those seeds (BEND: Ridge 36, Crossing 49, Heartkeep 46; TWIN: 35, 49,
## 61) plus 4.
extends RefCounted

const LAYOUT := preload("res://content/valley/layout_rules.gd")


## The zones: the March on the west, then in the middle column the Ridge above the first
## Crossing, and in the east column the second Crossing above the Heartkeep Approach. The road
## runs March, Crossing, Ridge, Crossing, Heartkeep.
static func _zones(river_ids: Array, hero_caps: Array[Vector2i]) -> Dictionary:
	var data := {
		"id": "bend",
		"feature": "A river that bends twice, crossed once on each arm.",
		"board": Vector2i(LAYOUT.COLS, LAYOUT.ROWS),
		"cuts":
		{
			"id": "west_east",
			"axis": "x",
			"at": 9,
			"jitter": 1,
			"low": "outer_march",
			"high":
			{
				"id": "middle_east",
				"axis": "x",
				"at": 26,
				"jitter": 1,
				"low":
				{
					"id": "ridge_first",
					"axis": "y",
					"at": 10,
					"jitter": 0,
					"low": "broken_ridge",
					"high": "first_crossing",
				},
				"high":
				{
					"id": "second_keep",
					"axis": "y",
					"at": 12,
					"jitter": 1,
					"low": "second_crossing",
					"high": "heartkeep_approach",
				},
			},
		},
		"draw":
		[
			"west_east",
			"middle_east",
			"ridge_first",
			"second_keep",
			"spawn",
			"first_exit",
			"second_exit",
			"first_gate",
			"second_gate",
			"heartstone",
		],
		"road":
		[
			"outer_march",
			"first_crossing",
			"broken_ridge",
			"second_crossing",
			"heartkeep_approach",
		],
		"gates":
		[
			{
				"id": "first_gate",
				"from": "outer_march",
				"to": "first_crossing",
				"river": "river",
			},
			{
				"id": "first_exit",
				"from": "first_crossing",
				"to": "broken_ridge",
				"range": Vector2i(10, 11),
			},
			{
				"id": "second_gate",
				"from": "broken_ridge",
				"to": "second_crossing",
				"river": "river",
			},
			{
				"id": "second_exit",
				"from": "second_crossing",
				"to": "heartkeep_approach",
				"range": Vector2i(4, 5),
				"anchor": "end",
			},
		],
		"spawn": {"edge": "south", "range": Vector2i(1, 6)},
		"heartstone": {"zone": "heartkeep_approach", "edge": "east", "range": Vector2i(16, 19)},
		"rivers": [],
		"zones":
		[
			{"name": "outer_march", "role": 0},
			{"name": "first_crossing", "role": 2},
			{"name": "broken_ridge", "role": 1},
			{"name": "second_crossing", "role": 2},
			{"name": "heartkeep_approach", "role": 5},
		],
		"tuning":
		{
			"hero_start": "outer_march",
			"hero_caps": hero_caps,
		},
	}
	# the rivers are drawn after the Crossings' exits and before their gates
	var at: int = data["draw"].find("first_gate")
	for id: String in river_ids:
		data["draw"].insert(at, id)
		at += 1
	return data


## One river that bends twice.
static func bend() -> Dictionary:
	var data := _zones(["river"], [Vector2i(1, 40), Vector2i(2, 53), Vector2i(5, 50)])
	data["rivers"] = [
		{
			"id": "river",
			"source": {"edge": "west", "range": Vector2i(6, 8)},
			"mouth": {"edge": "east", "range": Vector2i(1, 2)},
			"through": [Vector2i(13, 9), Vector2i(13, 20), Vector2i(29, 20), Vector2i(29, 2)],
			"mids": 1,
			"wobble": 1,
			"width": 2,
		},
	]
	return data


## Two rivers, one for each Crossing.
static func twin() -> Dictionary:
	var data := _zones(["river", "brook"], [Vector2i(1, 39), Vector2i(2, 53), Vector2i(5, 65)])
	data["id"] = "twin"
	data["rivers"] = [
		{
			"id": "river",
			"source": {"edge": "west", "range": Vector2i(6, 8)},
			"mouth": {"edge": "south", "range": Vector2i(13, 14)},
			"through": [Vector2i(13, 9)],
			"mids": 1,
			"wobble": 1,
			"width": 2,
		},
		{
			"id": "brook",
			"source": {"edge": "south", "range": Vector2i(29, 30)},
			"mouth": {"edge": "east", "range": Vector2i(1, 2)},
			"through": [Vector2i(29, 2)],
			"mids": 1,
			"wobble": 1,
			"width": 2,
		},
	]
	data["gates"][2]["river"] = "brook"
	return data
