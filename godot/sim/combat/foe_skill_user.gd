## What one skill does: a stateless object that `FoeSkills` asks. Each skill extends it and is put
## in `GameState.skill_users` under its id. Limits across the board belong here, with their state
## on `GameState`.
class_name FoeSkillUser
extends RefCounted


## Whether the foe has a reason to use its skill now.
func wants(_game: GameState, _foe: Foe) -> bool:
	return false


## Sets `skill.spot_x` and `spot_y` for the wind-up; false when there is no valid spot.
func aim(_game: GameState, _foe: Foe, _skill: FoeSkill) -> bool:
	return false


## The wind-up is done: do the thing.
func act(_game: GameState, _foe: Foe, _skill: FoeSkill) -> void:
	pass
