## A player's order, run at the start of the next tick.
class_name StrongholdCommand
extends RefCounted

enum Kind { BUILD, START_NIGHT, MOVE, WHIRL, STEER, ATTACK, PLACE, UPGRADE, REMOVE }

var kind := Kind.BUILD
## The building it is about: a site's id, or the castle's.
var building_id: int = -1
var type: StringName = &""
## The first cell of a new building: its top left one.
var cell := Vector2i.ZERO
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
## Puts up a new building with its top left cell on `at`.
static func place(building_type: StringName, at: Vector2i) -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.PLACE
	command.type = building_type
	command.cell = at
	return command


## Upgrades a building; a wall takes the pieces that touch it along.
static func upgrade(id: int) -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.UPGRADE
	command.building_id = id
	return command


## Takes a building down for part of what it cost.
static func remove(id: int) -> StrongholdCommand:
	var command := StrongholdCommand.new()
	command.kind = Kind.REMOVE
	command.building_id = id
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
