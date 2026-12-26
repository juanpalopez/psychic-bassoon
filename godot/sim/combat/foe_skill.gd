## A foe's skill: where it is in its cycle. Plain data; `FoeSkills` moves it. Times are in ticks.
class_name FoeSkill
extends RefCounted

enum Phase { REST, WAIT, WINDUP, RECOVER }

## Names its `FoeSkillUser` in `GameState.skill_users`.
var id: StringName = &""
var phase: Phase = Phase.REST
## Ticks left of the phase; 0 while the foe waits for a reason or to be let go.
var ticks_left: int = 0
## Whether the first wind-up is still to come, which has its own, shorter wait.
var first: bool = true
## Where the skill goes, set by `FoeSkillUser.aim` and fixed for the wind-up.
var spot_x: float = 0.0
var spot_y: float = 0.0
## The foe's own stream, so no foe shifts another's waits.
var rng: Rng = null
var rest: int = 0
var wait_min: int = 0
var wait_max: int = 0
var first_wait_min: int = 0
var first_wait_max: int = 0
var windup: int = 0
var recover: int = 0
var hero_hold_cancels: bool = false


## Whether the foe stands still for its skill.
func is_casting() -> bool:
	return phase == Phase.WINDUP or phase == Phase.RECOVER
