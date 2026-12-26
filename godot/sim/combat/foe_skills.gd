## The wind-up that foe skills share. A foe with a skill rests, waits until its user has a reason,
## waits a random time, winds up standing still, acts and recovers. Death, a freeze or (when the
## skill says so) the hero's hold cancels a wind-up, and the full rest follows. A guard's hold
## never stops a skill. While it winds up or recovers a foe does not strike (`Melee`). An Ink
## Vortex may drag it, and the chosen spot stays where it was. It runs after all damage, so a foe
## killed or frozen in its acting tick does not act.
class_name FoeSkills
extends RefCounted

const RULES := preload("res://content/game_rules.gd")
## The least ticks of rest left when something stopped a skill before its wind-up: it asks again no
## sooner than one clear tick after the release, so it never fires in the tick of release.
const AFTER_BLOCK_TICKS := 2

## The user of the id "test". Only tests set it; no skill of the game reads it.
static var test_user: FoeSkillUser = null


## The user of the skill `id`, or null. Each skill adds its arm, as `Specs` matches its kinds.
static func user_for(id: StringName) -> FoeSkillUser:
	match id:
		&"test":
			return test_user
	return null


## Gives `foe` the skill `id` with the numbers of `def` (`content/foe_skills.gd`). An unknown id
## is an error and gives nothing.
static func give(game: GameState, foe: Foe, id: StringName, def: Dictionary) -> void:
	if user_for(id) == null:
		push_error("unknown foe skill %s" % id)
		return
	var skill := FoeSkill.new()
	skill.id = id
	skill.ticks_left = _ticks(def.first_rest)
	skill.rest = _ticks(def.rest)
	skill.wait_min = _ticks(def.wait_min)
	skill.wait_max = _ticks(def.wait_max)
	skill.first_wait_min = _ticks(def.first_wait_min)
	skill.first_wait_max = _ticks(def.first_wait_max)
	skill.windup = _ticks(def.windup)
	skill.recover = _ticks(def.recover)
	skill.hero_hold_cancels = def.hero_hold_cancels
	# the foe's id keeps its stream its own
	skill.rng = Rng.derive(Rng.derive(game.seed, Streams.FOE_SKILLS).state, foe.id)
	foe.skill = skill


## One tick of every skill, foes in list order.
static func step(game: GameState) -> void:
	var skilled := false
	for foe in game.foes:
		var skill := foe.skill
		if skill == null:
			continue
		skilled = true
		if not foe.alive:
			continue
		if skill.phase == FoeSkill.Phase.WINDUP and _interrupted(game, foe, skill):
			_cancel(game, foe)
		else:
			_tick(game, foe, skill)
	if skilled:
		# last, so a foe killed by damage or by a later foe's act this tick is reported too
		for foe in game.foes:
			if not foe.alive and foe.skill != null and foe.skill.phase == FoeSkill.Phase.WINDUP:
				_cancel(game, foe)


static func _tick(game: GameState, foe: Foe, skill: FoeSkill) -> void:
	var frozen := foe.freeze_timer > RULES.TIMER_EPSILON
	var starting := skill.phase == FoeSkill.Phase.REST or skill.phase == FoeSkill.Phase.WAIT
	if starting and (frozen or _hero_stops(game, foe, skill)):
		_block(skill)
	elif not frozen:
		_advance(game, foe, skill)


## A freeze or a blocking hold before the wind-up: a rest stops where it is and carries on later;
## a wait is dropped, so the foe asks again and draws a new one.
static func _block(skill: FoeSkill) -> void:
	if skill.phase == FoeSkill.Phase.WAIT:
		skill.phase = FoeSkill.Phase.REST
		skill.ticks_left = AFTER_BLOCK_TICKS
	else:
		skill.ticks_left = maxi(skill.ticks_left, AFTER_BLOCK_TICKS)


static func _advance(game: GameState, foe: Foe, skill: FoeSkill) -> void:
	var user := user_for(skill.id)
	if user == null:
		push_error("unknown foe skill %s" % skill.id)
		return
	if skill.ticks_left > 0:
		skill.ticks_left -= 1
		if skill.ticks_left > 0:
			return
	# a phase that takes no ticks falls through to the next in the same tick
	match skill.phase:
		FoeSkill.Phase.REST:
			if not user.wants(game, foe):
				return
			skill.phase = FoeSkill.Phase.WAIT
			skill.ticks_left = _draw_wait(skill)
			if skill.ticks_left == 0:
				_advance(game, foe, skill)
		FoeSkill.Phase.WAIT:
			if not user.aim(game, foe, skill):
				# back to asking, next tick
				skill.phase = FoeSkill.Phase.REST
				return
			skill.first = false
			skill.phase = FoeSkill.Phase.WINDUP
			skill.ticks_left = skill.windup
			_emit(game, foe, GameEvent.Kind.FOE_WINDUP_STARTED)
			if skill.ticks_left == 0:
				_advance(game, foe, skill)
		FoeSkill.Phase.WINDUP:
			_emit(game, foe, GameEvent.Kind.FOE_SKILL_ACTED)
			user.act(game, foe, skill)
			skill.phase = FoeSkill.Phase.RECOVER
			skill.ticks_left = skill.recover
			if skill.ticks_left == 0:
				_rest(skill)
		FoeSkill.Phase.RECOVER:
			_rest(skill)


static func _hero_stops(game: GameState, foe: Foe, skill: FoeSkill) -> bool:
	return skill.hero_hold_cancels and game.hero != null and foe.engaged_guard_id == game.hero.id


## Whether a freeze or the hero's hold stops a living foe's wind-up.
static func _interrupted(game: GameState, foe: Foe, skill: FoeSkill) -> bool:
	return foe.freeze_timer > RULES.TIMER_EPSILON or _hero_stops(game, foe, skill)


static func _cancel(game: GameState, foe: Foe) -> void:
	_emit(game, foe, GameEvent.Kind.FOE_WINDUP_CANCELLED)
	_rest(foe.skill)


static func _rest(skill: FoeSkill) -> void:
	skill.phase = FoeSkill.Phase.REST
	skill.ticks_left = skill.rest


static func _draw_wait(skill: FoeSkill) -> int:
	var low := skill.first_wait_min if skill.first else skill.wait_min
	var high := skill.first_wait_max if skill.first else skill.wait_max
	if high <= low:
		return low
	return low + skill.rng.next_int(high - low + 1)


static func _emit(game: GameState, foe: Foe, kind: GameEvent.Kind) -> void:
	var event := GameEvent.of(kind)
	event.foe_id = foe.id
	event.foe_type = foe.type
	event.x = foe.skill.spot_x
	event.y = foe.skill.spot_y
	game.events.append(event)


static func _ticks(seconds: float) -> int:
	return int(floor(seconds * float(RULES.TICK_RATE) + 0.5))
