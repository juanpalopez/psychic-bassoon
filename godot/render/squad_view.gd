## The winning-back prototype on the board: its heroes, the ink on the sites, the Scribe's bolts,
## and what a tap means with several heroes. It reads the game and hands out commands.
class_name SquadView
extends Node3D

signal ordered(command: Command)
signal said(text: String)

const BOLT_SECONDS := 0.22
const NEAR_CELLS := 3

## The hero the player picked, or null.
var picked: Hero = null

var _game: GameState
var _board: Board
var _views: Array[HeroView] = []
var _ink := InkSites.new()
var _bolts: Array[MeshInstance3D] = []


func _init() -> void:
	add_child(_ink)


## Shows a new game; one without the prototype hides everything.
func bind(game: GameState, board: Board) -> void:
	_game = game
	_board = board
	picked = null
	for view in _views:
		remove_child(view)
		view.queue_free()
	_views.clear()
	for bolt in _bolts:
		bolt.queue_free()
	_bolts.clear()
	_ink.reset()
	if game.reclaim == null:
		return
	for hero in game.reclaim.heroes:
		var view := HeroView.new(hero.type)
		add_child(view)
		_views.append(view)


func sync(game_seconds: float, drawn_cells: Callable) -> void:
	if _game == null or _game.reclaim == null:
		return
	if picked != null and not picked.alive:
		picked = null
	_ink.sync(_game, _board.socket_top, game_seconds)
	for i in _views.size():
		var hero := _game.reclaim.heroes[i]
		var foe := Melee.held_foe(_game, hero)
		var seen: Vector2 = drawn_cells.call(foe.id) if foe != null else Vector2.INF
		_views[i].sync(hero, _board.surface_height, hero == picked, foe, game_seconds, seen)
	_move_bolts(game_seconds)


## How far each hero is drawn from where the game has it (world x and z), by hero id.
func offset_of(hero_id: int) -> Vector2:
	for i in _views.size():
		if _game.reclaim.heroes[i].id == hero_id:
			var at := _views[i].drawn_offset()
			return Vector2(at.x, at.z)
	return Vector2.ZERO


func head_of(index: int) -> Vector3:
	return _views[index].head()


## A tap on the world. True when it was about a hero or the ink and goes no further.
func tap(position: Vector2, cell: Vector2i, camera: Camera3D, tap_pixels: float) -> bool:
	var hit: Hero = null
	for i in _views.size():
		var hero := _game.reclaim.heroes[i]
		var feet := camera.unproject_position(_views[i].position + _views[i].drawn_offset())
		var head := camera.unproject_position(_views[i].head())
		if hero.alive and HeroPick.hits_hero(position, feet, head, tap_pixels):
			if hit == null or hero != picked:
				hit = hero
	var anchor := (
		_game.map.socket_anchor_at(cell) if cell != BoardSpace.NO_CELL else GameMap.NO_SOCKET
	)
	# the ink is a bigger target than the hero that may stand in front of it
	if anchor != GameMap.NO_SOCKET and _game.reclaim.is_inked(anchor):
		_send_to_ink(anchor)
		return true
	if hit != null:
		picked = null if hit == picked else hit
		return true
	if picked == null:
		return false
	if cell != BoardSpace.NO_CELL and _game.hero_graph.is_open(cell):
		if anchor != GameMap.NO_SOCKET:
			picked = null
			return false
		ordered.emit(Command.move_hero(cell.x, cell.y, picked.id))
		return true
	picked = null
	return false


## The picked hero goes to clear a site; with nobody picked, the nearest one that is free.
func _send_to_ink(anchor: Vector2i) -> void:
	var state := _game.reclaim
	if not state.can_clear(anchor, _game.wave):
		said.emit("The ink here is too thick until wave %d" % int(state.opens_at[anchor]))
		return
	var centre := _game.map.socket_centre(anchor)
	var hero := picked
	if hero == null:
		var best := INF
		for other in state.heroes:
			var gap := centre.distance_to(Vector2(other.x, other.y))
			if other.alive and other.foe_id == -1 and gap < best:
				best = gap
				hero = other
	if hero == null:
		said.emit("Every hero is busy")
		return
	var spot := beside(_game, hero, centre)
	if spot == BoardSpace.NO_CELL:
		said.emit("The hero cannot get there")
		return
	if spot != hero.cell:
		ordered.emit(Command.move_hero(spot.x, spot.y, hero.id))
	said.emit("%s clears the ink" % hero_name(hero))


## The open cell next to `centre` that `hero` reaches with the shortest way round.
static func beside(game: GameState, hero: Hero, centre: Vector2) -> Vector2i:
	var best := BoardSpace.NO_CELL
	var best_gap := INF
	var reach := float(game.reclaim.rules.clear_reach) - 0.1
	for dy in range(-NEAR_CELLS, NEAR_CELLS + 1):
		for dx in range(-NEAR_CELLS, NEAR_CELLS + 1):
			var cell := Vector2i(int(centre.x) + dx, int(centre.y) + dy)
			var middle := Vector2(cell) + Vector2(0.5, 0.5)
			if centre.distance_to(middle) > reach or not game.hero_graph.is_open(cell):
				continue
			var gap := (
				middle.distance_to(Vector2(hero.x, hero.y)) + 0.2 * centre.distance_to(middle)
			)
			if gap < best_gap and not game.hero_graph.walk(hero.cell, cell).is_empty():
				best_gap = gap
				best = cell
	return best


static func hero_name(hero: Hero) -> String:
	return Heroes.HEROES.DEFS[hero.type].name


## The Scribe shot at a foe drawn at `to`.
func shoot(hero_id: int, to: Vector3) -> void:
	for i in _views.size():
		if _game.reclaim.heroes[i].id != hero_id:
			continue
		_views[i].cast(Vector2(to.x, to.z))
		var bolt := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.16
		ball.height = 0.32
		bolt.mesh = ball
		bolt.material_override = PaperLook.magic(ScribeFigure.CYAN)
		bolt.position = _views[i].head()
		bolt.set_meta("from", bolt.position)
		bolt.set_meta("to", to)
		bolt.set_meta("age", 0.0)
		add_child(bolt)
		_bolts.append(bolt)


func _move_bolts(seconds: float) -> void:
	for bolt: MeshInstance3D in _bolts.duplicate():
		var age: float = bolt.get_meta("age") + seconds
		bolt.set_meta("age", age)
		var from: Vector3 = bolt.get_meta("from")
		bolt.position = from.lerp(bolt.get_meta("to"), minf(1.0, age / BOLT_SECONDS))
		if age >= BOLT_SECONDS:
			_bolts.erase(bolt)
			bolt.queue_free()
