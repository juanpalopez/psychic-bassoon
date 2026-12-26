## A player's order, run at the start of the next tick.
class_name StrongholdCommand
extends RefCounted

enum Kind { BUILD, START_NIGHT, MOVE, WHIRL }

var kind := Kind.BUILD
## The building it is about: a site's id, or the castle's.
var building_id: int = -1
var type: StringName = &""
## Where to send the Knight, in cells.
var to := Vector2.ZERO


## Builds `building_type` on a free site, or upgrades what stands there (then it may be empty).
static func build(id: int, building_type: StringName = &"") -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.building_id = id
	command.type = building_type
	return command


## Ends the day early.
static func start_night() -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.START_NIGHT
	return command


static func move(point: Vector2) -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.MOVE
	command.to = point
	return command


static func whirl() -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.WHIRL
	return command
