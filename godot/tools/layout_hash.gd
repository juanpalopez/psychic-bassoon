## One hash over the layout valley for a range of seeds, to prove that a change to the layout code
## leaves the default board as it was. Run it on `main` and on the head and compare:
##
##   godot --headless --path godot -s tools/layout_hash.gd -- --from=1 --to=300
##
## It hashes the grid, routes and curves (as float bits), sockets, heights, regions, walkable,
## river, bridges and hero bridges of `MapGen.generate_layout_valley`; fields added later are left
## out on purpose. `--per-seed` also prints one line per seed, to find the first that differs.
extends SceneTree


func _init() -> void:
	var from := 1
	var to := 300
	var per_seed := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--from="):
			from = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			to = int(arg.trim_prefix("--to="))
		elif arg == "--per-seed":
			per_seed = true
	var all := HashingContext.new()
	all.start(HashingContext.HASH_SHA256)
	for seed in range(from, to + 1):
		var text := _describe(MapGen.generate_layout_valley(seed, true))
		all.update(text.to_utf8_buffer())
		if per_seed:
			print("%d %s" % [seed, text.sha256_text().substr(0, 12)])
	print("seeds %d..%d sha256 %s" % [from, to, all.finish().hex_encode()])
	quit()


func _describe(map: GameMap) -> String:
	if map == null:
		return "null\n"
	var parts: Array = [map.seed, map.cols, map.rows, map.tiles, map.path, map.routes]
	parts.append_array([map.sockets, map.elevation, map.heights, map.regions, map.walkable])
	parts.append_array([map.river, map.hero_bridges, map.sources, map.feeder_length])
	for curve: RoadCurve in map.route_curves:
		parts.append([curve.cells, curve.cell_points])
		parts.append([_bits(curve.xs), _bits(curve.ys)])
	for bridge in map.bridges:
		parts.append([bridge.cell, bridge.horizontal, bridge.route, bridge.path_index])
	return var_to_str(parts) + "\n"


func _bits(values: PackedFloat64Array) -> String:
	return var_to_str(values.to_byte_array().hex_encode())
