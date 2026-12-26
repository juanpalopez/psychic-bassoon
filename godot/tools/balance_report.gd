## What `balance_run.gd` says about a set of runs (#682): the median length of all games and of
## won ones, and the Heartstone health each foe type took. It reads the records of
## `BalanceBoard.play`; nothing here plays a game.
class_name BalanceReport
extends RefCounted

const FOES := preload("res://content/foes.gd")
const RULES := preload("res://content/game_rules.gd")


## Adds what one leak really took to `lost` and returns the health that is left. A leak event
## names the foe's whole leak, also when the Heartstone had less than that.
static func count_loss(lost: Dictionary, health: int, type: String, leak: int) -> int:
	var taken := mini(health, leak)
	if taken > 0:
		lost[type] = lost.get(type, 0) + taken
	return health - taken


## The middle value, or the mean of the two middle ones; 0.0 for no values.
static func median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	var half := sorted.size() / 2
	if sorted.size() % 2 == 1:
		return sorted[half]
	return (sorted[half - 1] + sorted[half]) / 2.0


static func minutes(ticks: int) -> float:
	return float(ticks) / RULES.TICK_RATE / 60.0


## `games`, `minutes` (median of all), `won`, `won_minutes` (median of the won), `cut` (games the
## time limit stopped) and `lost` (health by foe type, every type listed).
static func summary(results: Array[Dictionary]) -> Dictionary:
	var all: Array[float] = []
	var won: Array[float] = []
	var cut := 0
	var lost := {}
	for type in FOES.FOE_IDS:
		lost[type] = 0
	for r in results:
		all.append(minutes(r.ticks))
		if r.won:
			won.append(minutes(r.ticks))
		if r.cut:
			cut += 1
		for type in r.lost:
			lost[type] = lost.get(type, 0) + r.lost[type]
	return {
		"games": results.size(),
		"minutes": median(all),
		"won": won.size(),
		"won_minutes": median(won),
		"cut": cut,
		"lost": lost,
	}


static func summary_lines(label: String, results: Array[Dictionary]) -> Array[String]:
	var s := summary(results)
	var total := 0
	for type in s.lost:
		total += s.lost[type]
	var shares: Array[String] = []
	for type in s.lost:
		var share: float = 100.0 * s.lost[type] / total if total > 0 else 0.0
		shares.append("%s %d (%.0f%%)" % [type, s.lost[type], share])
	var won_median := "%.1f minutes" % s.won_minutes if s.won > 0 else "none"
	return [
		(
			"%s: %d games, median %.1f minutes, %d won, won median %s, %d cut at the time limit"
			% [label, s.games, s.minutes, s.won, won_median, s.cut]
		),
		"%s: Heartstone health lost %d: %s" % [label, total, ", ".join(shares)],
	]


## The `lost` column of a game's row: `type:health` pairs in the content's order (a type the
## content does not list comes last), `-` for none.
static func lost_cell(lost: Dictionary) -> String:
	var types: Array = FOES.FOE_IDS.duplicate()
	for type in lost:
		if not types.has(type):
			types.append(type)
	var parts: Array[String] = []
	for type in types:
		if lost.has(type):
			parts.append("%s:%d" % [type, lost[type]])
	return ",".join(parts) if not parts.is_empty() else "-"
