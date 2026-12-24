## Which foes lean back from a blow just now (#630). A flinch starts when a foe that was not
## losing health loses some, so a beam that hurts it every tick leans it back once, not again
## and again; and not sooner than `GAP_TICKS` after the last one. It goes by sim ticks, so
## drawing the same tick twice changes nothing.
class_name FoeFlinch
extends RefCounted

## Ticks at the full lean, ticks in all, and the least ticks from one flinch to the next.
const HOLD_TICKS := 3
const TICKS := 5
const GAP_TICKS := 15
## The lean of a flinch that is wearing off.
const EASING := 0.5

## By foe id: the last tick seen, its health then, whether it was losing it and when the
## last flinch began.
var _seen := {}


## How far the foe leans, 0 to 1, when it shows `hp` at `tick`.
func lean(id: int, hp: float, tick: int) -> float:
	var foe: Dictionary = _seen.get_or_add(
		id, {"tick": tick, "hp": hp, "hurt": false, "start": -GAP_TICKS}
	)
	if tick != foe.tick:
		var hurt: bool = hp < foe.hp
		if hurt and not foe.hurt and tick - foe.start >= GAP_TICKS:
			foe.start = tick
		foe.tick = tick
		foe.hp = hp
		foe.hurt = hurt
	var age: int = tick - foe.start
	if age >= TICKS:
		return 0.0
	return 1.0 if age < HOLD_TICKS else EASING


## Drops the foes that are not in `drawn` (by id) any more.
func keep(drawn: Dictionary) -> void:
	if _seen.size() <= drawn.size():
		return  # nothing to drop worth listing the keys for, on every draw
	for id: int in _seen.keys():
		if not drawn.has(id):
			_seen.erase(id)


func forget(id: int) -> void:
	_seen.erase(id)


func reset() -> void:
	_seen.clear()
