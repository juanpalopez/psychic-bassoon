## The sound effects that are not in this repository (`docs/art/AUDIO.md`): a build carries
## them in `res://private_audio/` when `scripts/fetch-private-audio.sh` brought them there.
## It only says which files exist and picks one.
class_name PrivateSounds
extends RefCounted

const DIRECTORY := "res://private_audio/"
## More variations than any sound has.
const MAX_VARIATIONS := 9

## Whether a file is there; tests replace it. `ResourceLoader` sees an exported file too,
## which listing the folder does not.
var exists: Callable = func(path: String) -> bool: return ResourceLoader.exists(path)
var rng := RandomNumberGenerator.new()

## The files of each moment asked for so far (a build does not change while it runs).
var _variations := {}


## The path of one variation of `moment`, or "" when there is none.
func pick(moment: String) -> String:
	if moment == "":
		return ""
	var paths := variations(moment)
	return "" if paths.is_empty() else paths[rng.randi_range(0, paths.size() - 1)]


func variations(moment: String) -> PackedStringArray:
	if not _variations.has(moment):
		var paths := PackedStringArray()
		for number in range(1, MAX_VARIATIONS + 1):
			var path := "%ssfx_%s_%d.ogg" % [DIRECTORY, moment, number]
			if not exists.call(path):
				break
			paths.append(path)
		_variations[moment] = paths
	return _variations[moment]
