## The words the Messenger Crow carries for a game event; "" when the event is not worth a
## scroll.
class_name CrowAlerts
extends RefCounted

const ALERTS := preload("res://content/alerts.gd")
const WAVES := preload("res://content/waves.gd")


static func text_for(event: GameEvent) -> String:
	if event.kind == GameEvent.Kind.WAVE_LAUNCHED:
		if event.wave % WAVES.BOSS_EVERY == 0:
			return ALERTS.BOSS_COMING % event.wave
		return ALERTS.WAVE_COMING % event.wave
	if event.kind == GameEvent.Kind.WAVE_CLEARED:
		return ALERTS.WAVE_CLEARED % [event.wave, event.bonus]
	if event.kind == GameEvent.Kind.AMBUSH:
		return ALERTS.AMBUSH
	if event.kind == GameEvent.Kind.SITE_CLEARED:
		return ALERTS.SITE_CLEARED
	if event.kind == GameEvent.Kind.SITE_INKED:
		return ALERTS.SITE_INKED
	return ""
