## A place to build in the valley and what stands on it: the castle, a wall, a house or a tower.
class_name StrongholdBuilding
extends RefCounted

var id: int = 0
## What may be built here (ids of `content/stronghold/rules.gd`).
var types: Array[StringName] = []
var area: int = 0
## The open cells it covers, as map indices.
var cells := PackedInt32Array()
## Its middle, in cells.
var x: float = 0.0
var y: float = 0.0
## What stands here, or empty for a free site.
var type: StringName = &""
## 0 for a free site, then 1 to 3.
var level: int = 0
var hp: float = 0.0
var max_hp: float = 0.0
## False on a free site and while it lies folded flat until the morning.
var standing: bool = false
## Seconds until a tower shoots again.
var cooldown: float = 0.0
