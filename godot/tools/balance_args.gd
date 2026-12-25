## The command line of `tools/balance_run.gd`, checked: a mistyped option is an
## error with a message, not a quiet run of the wrong inputs.
class_name BalanceArgs
extends RefCounted

const RULES := preload("res://content/game_rules.gd")
const LIBRARY := preload("res://content/valley/layout_library.gd")
const PROFILES := preload("res://content/bot_profiles.gd")
const DEFAULT_SEEDS: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
const DEFAULT_WAVES := 20
## A safety stop for a run that never ends, far above a normal game (about 20 to 60 minutes), so
## that the tool can measure how long a game takes (#682).
const DEFAULT_MINUTES := 120
## The boards the bot can play (#458): the strip valley, the layout valley, and whatever
## `Game.create` plays on its default board.
const BOARDS: Array[String] = ["strip", "layout", "default"]


## What the options say: `seeds`, `profiles`, `waves`, `detail`, `board` (empty when
## `--board=` is not given, which plays the default board and prints no board line),
## `pace` (0.0 when not given), `layout` (a layout id of the library, empty when not
## given), `minutes` (the time limit of one game) and `error`, which is empty when every
## argument was understood.
static func parse(args: PackedStringArray) -> Dictionary:
	var out := {
		"seeds": DEFAULT_SEEDS.duplicate(),
		"profiles": PROFILES.PROFILE_IDS.duplicate(),
		"waves": DEFAULT_WAVES,
		"detail": false,
		"board": "",
		"pace": 0.0,
		"layout": &"",
		"minutes": DEFAULT_MINUTES,
		"error": "",
	}
	for arg in args:
		if arg.begins_with("--seeds="):
			var seeds: Array[int] = []
			for part in arg.trim_prefix("--seeds=").split(","):
				if not part.is_valid_int():
					return _bad(out, arg, "a seed must be a whole number")
				if seeds.has(int(part)):
					return _bad(out, arg, "seed %s is listed twice" % part)
				seeds.append(int(part))
			out.seeds = seeds
		elif arg.begins_with("--profiles="):
			var ids: Array[String] = []
			for part in arg.trim_prefix("--profiles=").split(","):
				if not PROFILES.PROFILES.has(part):
					return _bad(out, arg, "unknown profile %s" % part)
				if ids.has(part):
					return _bad(out, arg, "profile %s is listed twice" % part)
				ids.append(part)
			out.profiles = ids
		elif arg.begins_with("--waves="):
			var text := arg.trim_prefix("--waves=")
			if not text.is_valid_int() or int(text) < 1:
				return _bad(out, arg, "waves must be a whole number of at least 1")
			if int(text) > RULES.WIN_WAVE:
				return _bad(out, arg, "a run ends at wave %d, when it is won" % RULES.WIN_WAVE)
			out.waves = int(text)
		elif arg.begins_with("--minutes="):
			var text := arg.trim_prefix("--minutes=")
			if not text.is_valid_int() or int(text) < 1:
				return _bad(out, arg, "minutes must be a whole number of at least 1")
			out.minutes = int(text)
		elif arg.begins_with("--board="):
			var board := arg.trim_prefix("--board=")
			if not BOARDS.has(board):
				return _bad(out, arg, "unknown board %s (use %s)" % [board, "|".join(BOARDS)])
			out.board = board
		elif arg.begins_with("--pace="):
			var text := arg.trim_prefix("--pace=")
			if not text.is_valid_float() or float(text) <= 0.0:
				return _bad(out, arg, "pace must be a number above 0")
			out.pace = float(text)
		elif arg.begins_with("--layout="):
			var layout := StringName(arg.trim_prefix("--layout="))
			if not LIBRARY.ALL.has(layout):
				return _bad(out, arg, "unknown layout %s (use %s)" % [layout, LIBRARY.ALL.keys()])
			out.layout = layout
		elif arg == "--detail":
			out.detail = true
		else:
			return _bad(out, arg, "unknown option")
	return out


static func usage() -> String:
	var options := (
		"[--seeds=1,2,3] [--profiles=%s] [--waves=20] [--board=%s] [--pace=1.0] "
		+ "[--layout=<id>] [--minutes=%d] [--detail]"
	)
	return (
		"usage: godot --headless --path godot -s tools/balance_run.gd -- "
		+ options % ["|".join(PROFILES.PROFILE_IDS), "|".join(BOARDS), DEFAULT_MINUTES]
	)


static func _bad(out: Dictionary, arg: String, reason: String) -> Dictionary:
	out.error = "%s: %s" % [arg, reason]
	return out
