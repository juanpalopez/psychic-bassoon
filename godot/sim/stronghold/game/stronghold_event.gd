## Something that happened in a tick, for the view and the HUD.
class_name StrongholdEvent
extends RefCounted

enum Kind {
	BUILT, REMOVED, FELL, NIGHT_STARTED, MORNING, FOE_DIED, KNIGHT_FELL, WHIRLED, SHOT, REFUSED
}
enum Refusal { NONE, NOT_HERE, NOT_ENOUGH_BUTTONS, CASTLE_FIRST, TOP_LEVEL, FOLDED }

var kind := Kind.BUILT
## The building or the foe it is about.
var id: int = -1
## The Buttons a morning paid, or the id of the foe a tower shot.
var amount: int = 0
var refusal := Refusal.NONE


static func of(event_kind: Kind, about: int = -1, paid: int = 0) -> StrongholdEvent:
	var event := StrongholdEvent.new()
	event.kind = event_kind
	event.id = about
	event.amount = paid
	return event
