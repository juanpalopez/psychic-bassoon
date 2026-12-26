## The aggregate root: the whole game as plain data. Only `Game.tick` mutates
## it, and only after `Game.submit` queued the commands it runs.
class_name GameState
extends RefCounted

var seed: int = 0
var map: GameMap = null
## The main route (`routes[0]`), built once from the map.
var route: Route = null
## Every route from the spawn to the Heartstone; foes pick one.
var routes: Array[Route] = []
## The straight line a flying foe takes for each route, from where the route starts to the middle
## of the Heartstone (same index as `routes`).
var air_routes: Array[Route] = []
var tick_count: int = 0
var buttons: int = 0
var heartstone_health: int = 0
## Number of the wave most recently launched; 0 before the first.
var wave: int = 0
var running: bool = false
var over: bool = false
## True once `WIN_WAVE` has been cleared; like `over`, it stops the game.
var won: bool = false
var towers: Array[Tower] = []
## The guards of the Guard Tents, in the order they were raised.
var guards: Array[Guard] = []
## The hero the player moves (the Knight on the game board), or null, and the walkable graph it
## paths on.
var hero: Hero = null
var hero_graph: HeroGraph = null
## Areas an ability opened that act for a while (Ink Vortex), in the order they opened.
var zones: Array[Zone] = []
## Foes on the board, in the order they spawned.
var foes: Array[Foe] = []
## Waves still releasing foes.
var spawners: Array[Spawner] = []
## Random stream for wave composition, separate from the map's.
var rng: Rng = null
## With a second spawn source: how much further along `routes[1]` a point of the main road
## is than along `routes[0]` (the second route's feeder is the extra length).
var second_offset: float = 0.0
## For each branch route of a fork (the route index is the key), its `RouteLink` to the main
## road; empty on a map without a fork.
var links: Dictionary = {}
## Whether a foe with no route given draws one at random (the detour of the old fixtures);
## otherwise it walks the main road.
var random_lanes: bool = false
## Random stream that picks which route each foe takes.
var route_rng: Rng = null
var next_id: int = 0
## The `FoeSkillUser` of each skill id a foe may hold.
var skill_users: Dictionary[StringName, FoeSkillUser] = {}
## Commands waiting for the next tick, in submission order.
var pending: Array[Command] = []
## Events from the last tick only.
var events: Array[GameEvent] = []
