## The clock of the valley: a day to build, then a night with a raid, until the last night is won.
class_name StrongholdDays
extends RefCounted

const RULES := preload("res://content/stronghold/rules.gd")
const VALLEY := preload("res://content/stronghold/valley_map.gd")


## Moves the clock; at night it lets the raid in, and the last foe's fall brings the morning.
static func step(state: StrongholdState, delta: float) -> void:
	if state.phase == StrongholdState.Phase.DAY:
		state.clock -= delta
		if state.clock <= 0.0:
			start_night(state)
		return
	state.clock += delta
	while not state.raid.is_empty() and state.raid[0].at <= state.clock:
		var next: StrongholdRaid = state.raid.pop_front()
		StrongholdFoes.spawn(state, next.type, VALLEY.CAVES[next.cave].cell)
	if state.raid.is_empty() and state.foes.is_empty():
		_morning(state)


static func start_night(state: StrongholdState) -> void:
	if state.phase == StrongholdState.Phase.NIGHT:
		return
	state.buttons += int(floor(maxf(0.0, state.clock) / RULES.EARLY_NIGHT_SECONDS))
	state.phase = StrongholdState.Phase.NIGHT
	state.night += 1
	state.clock = 0.0
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.NIGHT_STARTED, state.night))


## Decides the raid of the coming night, so that the player can see by day where it comes from.
static func plan_raid(state: StrongholdState) -> void:
	var night := state.night + 1
	var caves := _caves_for(state, night)
	var types: Array[StringName] = []
	var strength := RULES.RAID_BASE + RULES.RAID_PER_NIGHT * night
	strength += RULES.RAID_PER_NIGHT_SQUARED * night * night
	var orc_chance := minf(RULES.ORC_MOST, RULES.ORC_BASE + RULES.ORC_PER_NIGHT * night)
	if night < RULES.FIRST_ORC_NIGHT:
		orc_chance = 0.0
	while strength > 0.0:
		var orc := state.rng.next_float() < orc_chance
		types.append(&"corrugatedOrc" if orc else &"scrapGoblin")
		strength -= RULES.FOE_PRICE[types.back()]
	var seconds := RULES.RAID_SECONDS + RULES.RAID_SECONDS_PER_NIGHT * night
	state.raid.clear()
	for i in types.size():
		@warning_ignore("integer_division")
		var group := i * RULES.GROUPS / types.size()
		var at := float(group) * seconds / float(RULES.GROUPS)
		at += state.rng.next_float() * RULES.GROUP_SPREAD
		state.raid.append(StrongholdRaid.of(types[i], caves[group % caves.size()], at))
	# groups can overlap; equal times keep a fixed order, so a seed always replays
	state.raid.sort_custom(
		func(a: StrongholdRaid, b: StrongholdRaid) -> bool:
			return a.at < b.at or (a.at == b.at and a.cave < b.cave)
	)


## One cave each on as many sides as the night calls for.
static func _caves_for(state: StrongholdState, night: int) -> Array[int]:
	var sides := 1
	if night >= RULES.TWO_SIDES_FROM:
		sides = 3 if night >= RULES.THREE_SIDES_FROM else 2
	var caves: Array[int] = []
	var used: Array[StringName] = []
	while caves.size() < sides:
		var cave := state.rng.next_int(VALLEY.CAVES.size())
		if not used.has(VALLEY.CAVES[cave].side):
			used.append(VALLEY.CAVES[cave].side)
			caves.append(cave)
	return caves


static func _morning(state: StrongholdState) -> void:
	if state.night >= RULES.NIGHTS:
		state.outcome = StrongholdState.Outcome.WON
		return
	# only what still stands pays
	var pay := StrongholdBuildings.income(state)
	state.buttons += pay
	StrongholdBuildings.mend(state)
	state.phase = StrongholdState.Phase.DAY
	state.clock = RULES.DAY_SECONDS
	state.events.append(StrongholdEvent.of(StrongholdEvent.Kind.MORNING, state.night, pay))
	plan_raid(state)
