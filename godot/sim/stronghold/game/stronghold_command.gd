## A player's order, run at the start of the next tick.
class_name StrongholdCommand
extends RefCounted

enum Kind { BUILD, START_NIGHT, MOVE, WHIRL, STEER, ATTACK }

var kind := Kind.BUILD
## The building it is about: a site's id, or the castle's.
var building_id: int = -1
var type: StringName = &""
## Where to send the Knight, in cells; for `STEER` the direction to walk in.
var to := Vector2.ZERO
## The foe to go after.
var foe_id: int = -1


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


## Walks the Knight in a direction until another order; no direction stops them.
static func steer(direction: Vector2) -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.STEER
	command.to = direction
	return command


## Sends the Knight after one foe.
static func attack(id: int) -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.ATTACK
	command.foe_id = id
	return command


static func whirl() -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.WHIRL
	return command
