## A guard of a Guard Tent: it goes after foes near the tent and comes back to its post.
class_name StrongholdGuard
extends RefCounted

var id: int = 0
var tent_id: int = 0
## Where it is and where it stands when no foe is near, in cells.
var x: float = 0.0
var y: float = 0.0
var post := Vector2.ZERO
var hp: float = 0.0
var max_hp: float = 0.0
## Seconds until it begins to heal after a blow.
var heal_wait: float = 0.0
var cooldown: float = 0.0
## Seconds until a fallen guard is back.
var down_for: float = 0.0
## The foe it goes after or strikes, or -1.
var foe_id: int = -1


func alive() -> bool:
	return down_for <= 0.0
