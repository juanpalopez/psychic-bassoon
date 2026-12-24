## Which way a fighter or the foe it fights looks. A held foe turns to its holder (a chasing one
## to the hero), a guard to its foe; let go, each turns back to the road. Yaw 0 looks along +Z,
## as the models do. Render only: it reads the game.
class_name FoeFacing
extends RefCounted

## Close enough to the road's way (radians) that a released foe is walking straight again.
const SETTLED := 0.01


## Whether `foe` strikes the hero without being held: let go by a move order, it is the hero's
## chaser and hits while in reach (the sim drops `chaser_id` on the tick it gets out).
static func chases_hero(game: GameState, foe: Foe) -> bool:
	var hero := game.hero
	return foe.engaged_guard_id == -1 and hero != null and hero.alive and hero.chaser_id == foe.id


## Where the fighter holding `foe` is drawn, or the hero it chases (world x and z), or
## `Vector2.INF` when it is gone.
## The hero is drawn `hero_offset` from where the game has it (it steps in to strike).
static func holder_point(game: GameState, foe: Foe, hero_offset: Vector2) -> Vector2:
	var hero := game.hero
	if (hero != null and hero.alive and hero.id == foe.engaged_guard_id) or chases_hero(game, foe):
		var at := BoardSpace.point_to_world(hero.x, hero.y)
		return Vector2(at.x, at.z) + hero_offset
	for guard in game.guards:
		if guard.alive and guard.id == foe.engaged_guard_id:
			var post := game.routes[guard.route].position_at(guard.post)
			var world := BoardSpace.point_to_world(post.x, post.y)
			return Vector2(world.x, world.z)
	return Vector2.INF


## The share of the way a turn goes in `ticks` sim ticks, `per_tick` of it each: by game time,
## so it is as fast at 2x and 3x and on a slow frame, and nothing moves while paused.
static func eased(per_tick: float, ticks: int) -> float:
	return 1.0 - pow(1.0 - per_tick, maxi(ticks, 0))


## The yaw one ease step on from `yaw`, `share` of the way there on the short way round: while
## `held`, to `target` as seen from `from` (it stays put if either is unknown), else to `road`.
static func next_yaw(
	yaw: float, road: float, held: bool, from: Vector2, target: Vector2, share: float
) -> float:
	if not held:
		return lerp_angle(yaw, road, share)
	var to := target - from
	if not to.is_finite() or to.length_squared() <= 1e-6:
		return yaw
	return lerp_angle(yaw, atan2(to.x, to.y), share)
