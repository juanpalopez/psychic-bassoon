## Expressive-range report of the valley generator (#568): how varied the game board's maps are
## over many seeds. Read-only: it builds maps through `MapGen` and reads public fields only.
## Run: godot --headless --path godot -s tools/expressive_range.gd -- --n=1000 --from=1 > out.txt
## Retries per map are not reachable through public fields (the attempt loop in
## `ValleyLayout.generate` is local), so the report does not list them.
extends SceneTree

const LAYOUT := preload("res://content/valley/layout_rules.gd")


## A short stable hash of a route's cells: equal cells give equal text.
static func shape_hash(cells: Array[Vector2i]) -> String:
	var parts := PackedStringArray()
	for c in cells:
		parts.append("%d.%d" % [c.x, c.y])
	return ",".join(parts).md5_text().substr(0, 12)


## The longest run of steps in one direction, counted as `ValleyLayout` counts it (0 for no cells).
static func longest_straight(cells: Array[Vector2i]) -> int:
	if cells.is_empty():
		return 0
	var longest := 1
	var run := 1
	for i in range(2, cells.size()):
		run = run + 1 if cells[i] - cells[i - 1] == cells[i - 1] - cells[i - 2] else 1
		longest = maxi(longest, run)
	return longest


static func sequence_key(names: Array[StringName]) -> String:
	var parts := PackedStringArray()
	for n in names:
		parts.append(str(n))
	return ",".join(parts)


static func tally(counts: Dictionary, key: String) -> void:
	counts[key] = counts.get(key, 0) + 1


## Counts per bucket start (value floored to a multiple of `width`), keys in ascending order.
static func histogram(values: Array, width: float) -> Dictionary:
	var raw := {}
	for v in values:
		var b := int(floor(float(v) / width) * width)
		raw[b] = raw.get(b, 0) + 1
	var keys := raw.keys()
	keys.sort()
	var out := {}
	for k in keys:
		out[k] = raw[k]
	return out


static func mean(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var total := 0.0
	for v in values:
		total += float(v)
	return total / float(values.size())


static func maximum(values: Array) -> float:
	var best := 0.0
	for v in values:
		best = maxf(best, float(v))
	return best


## The numbers of one seed's layout valley, or an empty dictionary when it gave no map (the game
## board would fall back to the strip valley). `ms` is the time of `MapGen.generate_layout_valley`;
## no public call gives both layout and map, so the layout is built a second time (same stream,
## same result) for its template sequences and diagonal share.
static func measure(seed: int) -> Dictionary:
	var t := Time.get_ticks_usec()
	var map := MapGen.generate_layout_valley(seed, true)
	var ms := float(Time.get_ticks_usec() - t) / 1000.0
	var layout := ValleyLayout.generate(seed, LAYOUT.COLS, LAYOUT.ROWS, LAYOUT.FORK_LANES, true)
	if map == null or layout == null:
		return {}
	var lane_index := 0
	if not map.sources.is_empty() and map.sources[0].size() > 1:
		lane_index = map.sources[0][1]
	var main: Array[Vector2i] = []
	main.assign(map.routes[0])
	var lower: Array[Vector2i] = []
	lower.assign(map.routes[lane_index])
	return {
		"main_hash": shape_hash(main),
		"lower_hash": shape_hash(lower),
		"sequence": sequence_key(layout.route_segments),
		"lane_sequence": sequence_key(layout.lane_segments),
		"road_length": main.size(),
		"diagonal_share": layout.diagonal_share(),
		"longest_straight": longest_straight(main),
		"sockets": map.sockets.size(),
		"ms": ms,
	}


func _print_counts(title: String, counts: Dictionary) -> void:
	print("%s: %d distinct" % [title, counts.size()])
	var keys := counts.keys()
	keys.sort_custom(
		func(a, b) -> bool: return counts[a] > counts[b] or (counts[a] == counts[b] and a < b)
	)
	for k in keys:
		print("  %5d  %s" % [counts[k], k])


func _print_hist(title: String, values: Array, width: float) -> void:
	print("%s (bucket %s)" % [title, width])
	var h := histogram(values, width)
	for k in h:
		print("  %6s: %d" % [k, h[k]])


func _init() -> void:
	var n := 1000
	var first := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--n="):
			n = int(arg.trim_prefix("--n="))
		if arg.begins_with("--from="):
			first = int(arg.trim_prefix("--from="))
	var mains := {}
	var lowers := {}
	var seqs := {}
	var lane_seqs := {}
	var cols := {"road_length": [], "diagonal_share": [], "longest_straight": [], "sockets": []}
	var times: Array[float] = []
	var failed := 0
	for seed in range(first, first + n):
		var r := measure(seed)
		if r.is_empty():
			failed += 1
			continue
		tally(mains, r["main_hash"])
		tally(lowers, r["lower_hash"])
		tally(seqs, r["sequence"])
		tally(lane_seqs, r["lane_sequence"])
		for k in cols:
			cols[k].append(r[k])
		times.append(r["ms"])
	print(
		(
			"expressive range: seeds %d from %d, layout valley gave no map (fallback) %d"
			% [n, first, failed]
		)
	)
	print("distinct main road shapes: %d" % mains.size())
	print("distinct lower lane shapes: %d" % lowers.size())
	_print_counts("route template sequences", seqs)
	_print_counts("lane template sequences", lane_seqs)
	_print_hist("road length (cells)", cols["road_length"], 10.0)
	var pct: Array = []
	for v in cols["diagonal_share"]:
		pct.append(v * 100.0)
	_print_hist("diagonal share (percent)", pct, 5.0)
	_print_hist("longest straight leg (cells)", cols["longest_straight"], 2.0)
	_print_hist("socket count", cols["sockets"], 1.0)
	print("generation time ms: mean %.1f slowest %.1f" % [mean(times), maximum(times)])
	quit()
