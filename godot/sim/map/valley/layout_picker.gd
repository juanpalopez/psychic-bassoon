## Which layout of the library a seed plays (#572). The pick is drawn from a stream of its own
## (`Streams.VALLEY_PICK`), never the map's, so a layout or a flip added later moves no other draw.
## The draw is made even with one layout on the board, so the stream is the same every time.
class_name LayoutPicker
extends RefCounted

const LIBRARY := preload("res://content/valley/layout_library.gd")


## The layout `wanted` (the debug flag), or the seed's pick among `on_board` when it is empty or
## not in the library (that one logs a warning). Returns `{"id": StringName, "data": Dictionary}`.
static func pick(
	seed: int,
	wanted: StringName = &"",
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
	return {"id": id, "data": library[id]}
