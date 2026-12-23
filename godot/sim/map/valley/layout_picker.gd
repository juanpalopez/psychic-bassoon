## Which layout of the library a seed plays (#572). The pick is drawn from a stream of its own
## (`Streams.VALLEY_PICK`), never the map's, so a layout or a flip added later moves no other draw.
## The draw is made even with one layout on the board, so the stream is the same every time. The
## flip is drawn after the layout from the same stream, among no flip and the ones the layout
## allows (`mirror`); the debug flag may ask for any flip, allowed or not.
class_name LayoutPicker
extends RefCounted

const LIBRARY := preload("res://content/valley/layout_library.gd")


## The layout `wanted` (the debug flag), or the seed's pick among `on_board` when it is empty or
## not in the library (that one logs a warning), flipped by `flip_wanted` (`--flip=`;
## `LayoutFlip.OFF` for no flip) or the seed's pick. Returns
## `{"id": StringName, "flip": StringName, "data": Dictionary}`, `data` already flipped.
static func pick(
	seed: int,
	wanted: StringName = &"",
	flip_wanted: StringName = &"",
	on_board: Array = LIBRARY.ON_BOARD,
	library: Dictionary = LIBRARY.ALL
) -> Dictionary:
	var rng := Rng.derive(seed, Streams.VALLEY_PICK)
	var id: StringName = &""
	if not on_board.is_empty():
		id = on_board[rng.next_int(on_board.size())]
	if wanted != &"":
		if library.has(wanted):
			id = wanted
		else:
			push_warning("layout %s is not in the library, the seed's pick is used" % wanted)
	var options: Array = [LayoutFlip.NONE]
	options.append_array(library[id].get("mirror", []))
	var flip: StringName = options[rng.next_int(options.size())]
	if flip_wanted == LayoutFlip.OFF:
		flip = LayoutFlip.NONE
	elif flip_wanted != &"":
		if LayoutFlip.ALL.has(flip_wanted):
			flip = flip_wanted
		else:
			push_warning("flip %s is not none, x, y or xy, the seed's pick is used" % flip_wanted)
	return {"id": id, "flip": flip, "data": LayoutFlip.apply(library[id], flip)}
