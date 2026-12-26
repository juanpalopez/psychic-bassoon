## Helpers for the stronghold tests: running ticks, and finding a site to build on.
class_name StrongholdKit
extends RefCounted


static func run(state: StrongholdState, seconds: float) -> void:
	for i in int(ceil(seconds / Stronghold.TICK_SECONDS)):
		Stronghold.tick(state)


static func do(state: StrongholdState, command: StrongholdCommand) -> void:
	Stronghold.submit(state, command)
	Stronghold.tick(state)


## The first free site that takes `type`, in `area`.
static func site_for(state: StrongholdState, type: StringName, area: int = 0) -> StrongholdBuilding:
	for site in state.sites:
		if site.level == 0 and site.area == area and site.types.has(type):
			return site
	return null


static func has_event(state: StrongholdState, kind: StrongholdEvent.Kind) -> bool:
	return state.events.any(func(event: StrongholdEvent) -> bool: return event.kind == kind)
