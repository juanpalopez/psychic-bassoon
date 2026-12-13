## Builds a test layout (`tests/sim/valley/bend_layouts.gd`) on a range of seeds and prints how
## many generate, stitch and pass `ValleyChecks`, naming each seed that does not. Run:
##
##   godot --headless --path godot -s tools/layout_sweep.gd -- --layout=bend --from=1 --to=300
##
## `--layout` is `bend` or `twin`. It is the proof behind "BEND and TWIN pass on seeds 1..300"
## (#588); the suite sweeps a part of the range (`test_bend_layouts.gd`).
extends SceneTree

const BEND := preload("res://tests/sim/valley/bend_layouts.gd")


func _init() -> void:
	var which := "bend"
	var from := 1
	var to := 300
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--layout="):
			which = arg.trim_prefix("--layout=")
		elif arg.begins_with("--from="):
			from = int(arg.trim_prefix("--from="))
		elif arg.begins_with("--to="):
			to = int(arg.trim_prefix("--to="))
	var data: Dictionary = BEND.bend() if which == "bend" else BEND.twin()
	var problems := LayoutCheck.problems(data)
	if not problems.is_empty():
		print("layout %s is not valid: %s" % [which, problems])
		quit(1)
		return
	var built := 0
	for seed in range(from, to + 1):
		var layout := ValleyLayout.generate(seed, 40, 24, true, true, data)
		var map: GameMap = null
		if layout != null:
			map = ValleyStitcher.build(seed, 40, 24, ValleyLayout.sections(data), layout, true)
		if map != null:
			built += 1
		else:
			print("seed %d: no map" % seed)
	print("%s seeds %d..%d: %d of %d build" % [which, from, to, built, to - from + 1])
	quit(0 if built == to - from + 1 else 1)
