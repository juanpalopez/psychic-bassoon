## The words for a command the sim turned down.
class_name RejectText
extends RefCounted


static func of(reason: GameEvent.RejectReason) -> String:
	match reason:
		GameEvent.RejectReason.GAME_OVER:
			return "The game is over"
		GameEvent.RejectReason.NOT_A_SOCKET:
			return "Build on a socket"
		GameEvent.RejectReason.UNKNOWN_TOWER:
			return "Unknown tower"
		GameEvent.RejectReason.OCCUPIED:
			return "That plot is taken"
		GameEvent.RejectReason.NOT_ENOUGH_BUTTONS:
			return "Not enough Buttons"
		GameEvent.RejectReason.MAX_LEVEL:
			return "Already at the top level"
		GameEvent.RejectReason.NO_SUCH_TOWER:
			return "No such tower"
		GameEvent.RejectReason.WAVE_IN_PROGRESS:
			return "A wave is still coming"
		GameEvent.RejectReason.GAME_WON:
			return "You already won"
		GameEvent.RejectReason.FINAL_WAVE:
			return "That was the final wave"
		GameEvent.RejectReason.NOT_AT_TOP_LEVEL:
			return "Upgrade to the top level first"
		GameEvent.RejectReason.SPEC_ALREADY_CHOSEN:
			return "Already specialised"
		GameEvent.RejectReason.UNKNOWN_SPEC:
			return "Unknown specialisation"
		GameEvent.RejectReason.NO_SPEC:
			return "Choose a specialisation first"
		GameEvent.RejectReason.ABILITY_COOLING_DOWN:
			return "Still cooling down"
		GameEvent.RejectReason.NO_TARGET:
			return "No foe in reach"
		GameEvent.RejectReason.NO_HERO:
			return "There is no hero"
		GameEvent.RejectReason.NOT_WALKABLE:
			return "The hero cannot stand there"
		GameEvent.RejectReason.UNREACHABLE:
			return "The hero cannot get there"
		GameEvent.RejectReason.HERO_FALLEN:
			return "The hero has fallen"
		GameEvent.RejectReason.UNDER_INK:
			return "Clear the ink first"
	return "That did not work"
