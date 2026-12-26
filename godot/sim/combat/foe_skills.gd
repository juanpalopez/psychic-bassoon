## The wind-up that foe skills share. A foe with a skill rests, waits until its user has a reason,
## waits a random time, winds up standing still, acts and recovers. Death, a freeze or (when the
## skill says so) the hero's hold cancels a wind-up, and the full rest follows. It runs after all
## damage, so a foe killed or frozen in its acting tick does not act.
class_name FoeSkills
extends RefCounted

const RULES := preload("res://content/game_rules.gd")


## Gives `foe` the skill `id` with the numbers of `def` (`content/foe_skills.gd`).
static func give(game: GameState, foe: Foe, id: StringName, def: Dictionary) -> void:
	assert(game.skill_users.has(id), "register the skill's user before a foe gets the skill")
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
	# no skill registered, no foe can hold one: nothing to walk through
	if game.skill_users.is_empty():
		return
	for foe in game.foes:
		var skill := foe.skill
		if skill == null:
			continue
		if skill.phase == FoeSkill.Phase.WINDUP and _cancels(game, foe, skill):
			_emit(game, foe, GameEvent.Kind.FOE_WINDUP_CANCELLED)
			_rest(skill)
		elif foe.alive and foe.freeze_timer <= RULES.TIMER_EPSILON:
			_advance(game, foe, skill)


static func _advance(game: GameState, foe: Foe, skill: FoeSkill) -> void:
	var user: FoeSkillUser = game.skill_users[skill.id]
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
			if foe.engaged_guard_id != -1:
				return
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


static func _cancels(game: GameState, foe: Foe, skill: FoeSkill) -> bool:
	if not foe.alive or foe.freeze_timer > RULES.TIMER_EPSILON:
		return true
	return skill.hero_hold_cancels and game.hero != null and foe.engaged_guard_id == game.hero.id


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
