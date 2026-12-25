## The board the balance tool plays on (#458): `strip`, `layout` or `default`, and a run of the
## scripted bot on it. It lives in the tool, not in `godot/sim`, so the bot's runner is untouched;
## `BotRunner.play_with` makes its own game, so this plays the same loop on the named board.
class_name BalanceBoard
extends RefCounted

const RULES := preload("res://content/game_rules.gd")
const TICKS_PER_MINUTE := RULES.TICK_RATE * 60


## The game for a seed on a board. Null (with an error) when the board cannot be made. A
## `pace` above 0 sets the map's foe pace before any tick, so no foe has spawned yet (a foe takes
## its speed when it spawns); 0 keeps the board's own pace.
static func game_for(
	board: String, map_seed: int, pace: float = 0.0, layout_id: StringName = &""
) -> GameState:
	var game := _game_for(board, map_seed, layout_id)
	if game != null:
		apply_pace(game, pace)
	return game


## Sets the foe pace of the game's map when `pace` is above 0; any other value leaves the map's
## own pace alone. Called before the first tick.
static func apply_pace(game: GameState, pace: float) -> void:
	if pace > 0.0:
		game.map.foe_pace = pace


static func _game_for(board: String, map_seed: int, layout_id: StringName) -> GameState:
	match board:
		"layout":
			return Game.create_on_layout_valley(map_seed, layout_id)
		"strip":
			# named after the generator, not `Game.create`: the default board flips to the layout
			# valley in #458 and `strip` must keep meaning the strip valley
			# create_on_strip_valley falls back to the route-first map silently; a sweep must not
			if MapGen.generate_valley(map_seed) == null:
				push_error("strip valley failed for seed %d" % map_seed)
				return null
			return Game.create_on_strip_valley(map_seed)
		_:
			return Game.create_on_game_board(map_seed, layout_id)


## Plays `map_seed` on `board` with `profile` like `BotRunner.play`, and returns the same
## record (empty when the board cannot be made), with two more keys (#682): `lost`, the
## Heartstone health each foe type took, and `cut`, true when the time limit stopped a game
## that had neither ended nor cleared its waves. `pace` and `layout_id` are
## `game_for`'s (`layout_id` names a layout of the library, empty for the seed's pick).
static func play(
	board: String,
	map_seed: int,
	profile: Dictionary,
	max_waves: int,
	max_ticks: int = BalanceArgs.DEFAULT_MINUTES * TICKS_PER_MINUTE,
	pace: float = 0.0,
	layout_id: StringName = &""
) -> Dictionary:
	var game := game_for(board, map_seed, pace, layout_id)
	if game == null:
		return {}
	# keep the bot in a variable: a Callable on a temporary would lose its object
	var bot := ScriptedBot.new(profile)
	var act := bot.act
	var kills := 0
	var leaks := 0
	var rejected := 0
	var waves := []
	var since_clear := {"kills": 0, "leaks": 0, "ticks": 0}
	var waves_cleared := 0
	var ticks := 0
	var lost := {}
	var health := game.heartstone_health
	while ticks < max_ticks and not game.over and not game.won and waves_cleared < max_waves:
		act.call(game)
		Game.tick(game)
		ticks += 1
		since_clear.ticks += 1
		for event in game.events:
			match event.kind:
				GameEvent.Kind.FOE_KILLED:
					kills += 1
					since_clear.kills += 1
				GameEvent.Kind.FOE_LEAKED:
					leaks += 1
					since_clear.leaks += 1
					health = BalanceReport.count_loss(lost, health, event.foe_type, event.leak)
				GameEvent.Kind.COMMAND_REJECTED:
					rejected += 1
				GameEvent.Kind.WAVE_CLEARED:
					waves_cleared = event.wave
					(
						waves
						. append(
							{
								"wave": event.wave,
								"kills": since_clear.kills,
								"leaks": since_clear.leaks,
								"ticks": since_clear.ticks,
								"buttons": game.buttons,
								"towers": game.towers.size(),
							}
						)
					)
					since_clear = {"kills": 0, "leaks": 0, "ticks": 0}
	var levels := [0, 0, 0]
	for tower in game.towers:
		levels[tower.level] += 1
	return {
		"seed": map_seed,
		"waves_cleared": waves_cleared,
		"over": game.over,
		"won": game.won,
		"died_on_wave": game.wave if game.over else 0,
		"heartstone_health": game.heartstone_health,
		"towers": game.towers.size(),
		"sockets": game.map.sockets.size(),
		"tower_levels": levels,
		"buttons": game.buttons,
		"kills": kills,
		"leaks": leaks,
		"rejected": rejected,
		"ticks": ticks,
		"waves": waves,
		"unfinished": since_clear,
		"lost": lost,
		"cut": not (game.over or game.won) and waves_cleared < max_waves and ticks >= max_ticks,
	}


## The run `balance_run.gd` makes for one seed and one profile, from the parsed options: the
## board (`default` when none is given), the waves, the pace and the time limit. The tool calls
## this and nothing else, so a test of it covers what the command line does.
static func play_for_args(args: Dictionary, map_seed: int, profile: Dictionary) -> Dictionary:
	var board: String = args.board if args.board != "" else "default"
	var max_ticks: int = args.minutes * TICKS_PER_MINUTE
	return play(board, map_seed, profile, args.waves, max_ticks, args.pace, args.layout)
