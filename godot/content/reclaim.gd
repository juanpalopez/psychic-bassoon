## Winning back the valley (a prototype behind `--valley`, not in the normal game): some tower
## sites start under ink, a hero clears one by standing beside it, three weaker heroes replace the
## Knight alone, and waves come on a clock. Data only; every number is a first guess.
extends RefCounted

const RULES := {
	# sites open from the start: the ones nearest the Heartstone by road
	"open_sites": 5,
	# the rest split evenly into groups, nearest first; a group can be cleared from this wave on
	"group_waves": [0, 3, 6],
	"clear_seconds": 8.0,
	# how near its centre (cells) a hero has to stand
	"clear_reach": 2.6,
	"clear_buttons": 20,
	# goblins that come out half-way through: base, plus one more every `ambush_per` waves
	"ambush_base": 2,
	"ambush_per": 3,
	# seconds from the last foe of a wave to the next wave; 0 waits for the player
	"clock": 25.0,
	# Buttons a second for calling the next wave before its time
	"early_per_second": 1.5,
	# health, damage and ability damage a hero gains with each wave, as a share of its start
	"growth": 0.08,
	# from this wave on, every `retake_every` waves the ink takes back an empty site; 0 never
	"retake_from": 6,
	"retake_every": 2,
	# foes have this share of their normal health, plus `ink_feeds` for every site under ink
	"foe_health": 1.2,
	"ink_feeds": 0.1,
	"heroes": ["valleyKnight", "campCook", "lanternScribe"],
}
