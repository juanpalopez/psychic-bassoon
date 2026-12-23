## The command-line user arguments of a desktop run (`godot --path godot -- --strip-valley
## --seed=7`). Anything else is ignored.
class_name LaunchArgs
extends RefCounted

const STRIP_VALLEY := "--strip-valley"
const SEED := "--seed="
const LAYOUT := "--layout="
const FLIP := "--flip="
const MAX_SEED_LENGTH := 16


## Whether the 32 by 20 strip valley (the game board until #458) is asked for, to compare.
static func strip_valley(args: PackedStringArray) -> bool:
	return args.has(STRIP_VALLEY)


## The seed asked for with `--seed=N` (the last one wins), or null when there is none or it is
## not a whole number of at most 16 characters.
static func seed_value(args: PackedStringArray) -> Variant:
	var found: Variant = null
	for arg in args:
		if not arg.begins_with(SEED):
			continue
		var text := arg.trim_prefix(SEED)
		found = int(text) if text.is_valid_int() and text.length() <= MAX_SEED_LENGTH else null
	return found


## The layout asked for with `--layout=<id>` (the last one wins), or empty for the seed's pick. The
## sim checks the id against its library.
static func layout_id(args: PackedStringArray) -> StringName:
	var found := &""
	for arg in args:
		if arg.begins_with(LAYOUT):
			found = StringName(arg.trim_prefix(LAYOUT))
	return found


## The flip asked for with `--flip=none|x|y|xy` (the last one wins), or empty for the seed's pick.
## The sim checks it.
static func flip_value(args: PackedStringArray) -> StringName:
	var found := &""
	for arg in args:
		if arg.begins_with(FLIP):
			found = StringName(arg.trim_prefix(FLIP))
	return found
