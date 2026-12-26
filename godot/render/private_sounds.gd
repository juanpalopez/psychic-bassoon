## The sound effects that are not in this repository (`docs/art/AUDIO.md`): a build carries
## them in `res://private_sounds/` when `scripts/add-private-sounds.sh` brought them there.
## It only says which files exist and picks one.
class_name PrivateSounds
extends RefCounted

const DIRECTORY := "res://private_sounds/"
## More variations than any sound has.
const MAX_VARIATIONS := 9

## Whether a file is there; tests replace it. `ResourceLoader` sees an exported file too,
## which listing the folder does not.
var exists: Callable = func(path: String) -> bool: return ResourceLoader.exists(path)
## Which variation, and whether a foe grunts. Sound only: nothing to do with the game's streams.
var dice := RandomNumberGenerator.new()

## The files of each moment asked for so far (a build does not change while it runs).
var _variations := {}


## The path of one variation of `moment`, or "" when there is none.
func pick(moment: String) -> String:
	if moment == "":
		return ""
	var paths := variations(moment)
	return "" if paths.is_empty() else paths[dice.randi_range(0, paths.size() - 1)]


## Whether this time is one of the `chance` share of times.
func comes_up(chance: float) -> bool:
	return dice.randf() < chance


func variations(moment: String) -> PackedStringArray:
	if not _variations.has(moment):
		var paths := PackedStringArray()
		for number in range(1, MAX_VARIATIONS + 1):
			var path := "%ssfx_%s_%d.ogg" % [DIRECTORY, moment, number]
			# a missing number must not drop the ones after it
			if exists.call(path):
				paths.append(path)
		_variations[moment] = paths
	return _variations[moment]
