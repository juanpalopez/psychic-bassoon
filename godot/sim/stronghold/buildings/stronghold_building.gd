## What stands in the valley: the castle, a wall, a house or a tower.
class_name StrongholdBuilding
extends RefCounted

var id: int = 0
## The cells it covers, as map indices.
var cells := PackedInt32Array()
## Its middle, in cells.
var x: float = 0.0
var y: float = 0.0
## An id of `BUILDINGS` in `content/stronghold/rules.gd`.
var type: StringName = &""
## 1 to 3.
var level: int = 1
var hp: float = 0.0
var max_hp: float = 0.0
## False while it lies folded flat until the morning.
var standing: bool = true
## Seconds until it begins to heal after a blow.
var heal_wait: float = 0.0
## Seconds until a tower shoots again.
var cooldown: float = 0.0
