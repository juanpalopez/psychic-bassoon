## One foe of tonight's raid: what comes, out of which cave and when.
class_name StrongholdRaid
extends RefCounted

var type: StringName = &""
## The cave's place in `CAVES` of the valley map.
var cave: int = 0
## Seconds after dusk.
var at: float = 0.0


static func of(foe_type: StringName, from_cave: int, seconds: float) -> StrongholdRaid:
	var raid := StrongholdRaid.new()
	raid.type = foe_type
	raid.cave = from_cave
	raid.at = seconds
	return raid
