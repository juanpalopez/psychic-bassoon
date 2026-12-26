## The whole stronghold game as plain data. Only `Stronghold.tick` changes it.
class_name StrongholdState
extends RefCounted

enum Phase { DAY, NIGHT }
enum Outcome { PLAYING, WON, LOST }

var seed: int = 0
var map: StrongholdMap = null
var tick_count: int = 0
var phase := Phase.DAY
var outcome := Outcome.PLAYING
## The night being fought, or the last one that was; 0 on the first day.
var night: int = 0
## Seconds left of the day, or seconds since dusk.
var clock: float = 0.0
var buttons: int = 0
var castle: StrongholdBuilding = null
## Everything the player built, oldest first.
var sites: Array[StrongholdBuilding] = []
var knight: StrongholdKnight = null
var guards: Array[StrongholdGuard] = []
var foes: Array[StrongholdFoe] = []
## The foes still to come tonight (by day: the raid of the coming night), soonest first.
var raid: Array[StrongholdRaid] = []
## The ways to the castle, and to the nearest house or the castle for foes that raid.
var to_castle: FlowField = null
var to_houses: FlowField = null
## What the player built on each cell, by map index: `built` also holds what lies folded flat,
## `blocks` only what stands and stops a foe.
var built: Dictionary[int, StrongholdBuilding] = {}
var blocks: Dictionary[int, StrongholdBuilding] = {}
## The cells the Knight walks round, with what they add to a way: all that stands but walls.
var solid: Dictionary[int, int] = {}
## Every cell a foe cannot walk through, with what it adds to a way.
var prices: Dictionary[int, int] = {}
## The standing stakes by map index: foes walk over them.
var stakes: Dictionary[int, StrongholdBuilding] = {}
## What foes strike when it is in reach: the castle and what stands, but no walls and no stakes.
var targets: Array[StrongholdBuilding] = []
## True once a building went up or fell: the ways are found again on the next tick.
var ways_changed: bool = true
## Counts how often the ways were found, and the count the guards were last mustered for.
var ways_found: int = 0
var mustered_for: int = -1
var rng: Rng = null
var next_id: int = 0
var pending: Array[StrongholdCommand] = []
## What happened in the last tick.
var events: Array[StrongholdEvent] = []
