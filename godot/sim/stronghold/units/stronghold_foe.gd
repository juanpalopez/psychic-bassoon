## A foe in the open valley: it walks down a flow field and strikes what stands in its way.
class_name StrongholdFoe
extends RefCounted

var id: int = 0
## A foe id from `content/stronghold/rules.gd`.
var type: StringName = &""
## Where it is, in cells (a cell's centre is its column and row plus a half).
var x: float = 0.0
var y: float = 0.0
var hp: float = 0.0
var max_hp: float = 0.0
var damage: float = 0.0
## Seconds until it can strike again.
var cooldown: float = 0.0
## How far it has walked, in cells, for its walk clip.
var walked: float = 0.0
## Where it walks beside the middle of a cell, -1 to 1.
var side: float = 0.0
## Seconds it still walks slowly.
var slow_for: float = 0.0
## Seconds it still goes after the Knight for a blow they gave it, and whether it does now.
var angry_for: float = 0.0
var chasing: bool = false
## Whether it strikes something now, and where that stands.
var striking: bool = false
var strikes_at := Vector2.ZERO
