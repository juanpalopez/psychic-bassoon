## The layouts and maps a test script only reads, each made once (#751): one takes about a second.
## A test that changes what it is given, or compares two generations of a seed, makes its own.
class_name ValleyCache
extends RefCounted

var _layouts := {}
var _maps := {}


## `ValleyLayout.generate(seed, 40, 24, forked)`.
func layout(seed: int, forked: bool = ValleyLayout.LAYOUT.FORK_LANES) -> ValleyLayout:
	var key := [seed, forked]
	if not _layouts.has(key):
		_layouts[key] = ValleyLayout.generate(seed, 40, 24, forked)
	return _layouts[key]


## `MapGen.generate_layout_valley(seed)`.
func map(seed: int) -> GameMap:
	if not _maps.has(seed):
		_maps[seed] = MapGen.generate_layout_valley(seed)
	return _maps[seed]
