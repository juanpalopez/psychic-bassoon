## What the winning-back prototype adds to a game, as plain data (`GameState.reclaim`).
class_name ReclaimState
extends RefCounted

## The rules in play: a copy of `content/reclaim.gd`, so a balance run can change one.
var rules: Dictionary = {}
var heroes: Array[Hero] = []
## The sites (socket anchors) still under ink, and the first wave each can be cleared in.
var inked: Array[Vector2i] = []
var opens_at: Dictionary = {}
## Seconds each inked site has been cleared for, and the sites whose ambush already came out.
var progress: Dictionary = {}
var ambushed: Dictionary = {}
## The sites a hero is clearing this tick.
var clearing: Array[Vector2i] = []
## Every site, nearest the Heartstone by road first.
var ranked: Array[Vector2i] = []
## Seconds until the next wave comes by itself; below 0 while none is due.
var next_wave_in: float = -1.0
## Seconds of Hearty Helping left, by tower id.
var fed: Dictionary = {}


func is_inked(anchor: Vector2i) -> bool:
	return inked.has(anchor)


## Whether a site under ink can be cleared now, in wave `wave`.
func can_clear(anchor: Vector2i, wave: int) -> bool:
	return inked.has(anchor) and wave >= int(opens_at[anchor])


## How far a site is cleared, 0 to 1.
func share(anchor: Vector2i) -> float:
	return clampf(float(progress.get(anchor, 0.0)) / float(rules.clear_seconds), 0.0, 1.0)
