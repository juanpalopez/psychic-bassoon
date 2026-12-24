## Where shots and beams end on a foe: half way up it as it is drawn, so a dart does not pass
## under a flyer or stop at a boss's feet.
extends GutTest

const FOES := preload("res://content/foes.gd")
const EACH := 6


func _drawn() -> Array:
	var view := FoesView.new()
	add_child_autofree(view)
	var game := Game.create(42, 16, 11)
	for type: String in FOES.FOE_IDS:
		for i in EACH:
			FoeSpawner.spawn(game, type, 1, 0)
	view.update(game, 0.0)
	return [view, game]


func test_the_hit_point_lies_inside_every_drawn_foe() -> void:
	var made := _drawn()
	var view: FoesView = made[0]
	var seen := {}
	for foe: Foe in (made[1] as GameState).foes:
		var index: int = seen.get(foe.type, 0)
		seen[foe.type] = index + 1
		var mesh := view.mesh_of(foe.type)
		assert_not_null(mesh, foe.type)
		var basis := Basis(Vector3.UP, view.drawn_yaw(foe.type, index))
		basis = basis.scaled(Vector3.ONE * view.drawn_scale(foe.type, index))
		var box := Transform3D(basis, view.drawn_position(foe.type, index)) * mesh.get_aabb()
		var hit := view.hit_at(foe.id)
		assert_true(box.has_point(hit), "%s %d: %s in %s" % [foe.type, foe.id, hit, box])
		assert_almost_eq(hit.y, box.get_center().y, 1e-4, foe.type)
	assert_eq(seen.size(), FOES.FOE_IDS.size(), "every type was looked at")


func test_a_foe_that_is_not_drawn_has_the_plain_body_point() -> void:
	var view: FoesView = _drawn()[0]
	assert_eq(view.hit_at(9999), Vector3.INF)
	var plain := ShotsView.body_point(2.5, 7.5, view.hit_at(9999))
	assert_eq(plain, ShotsView.body_point(2.5, 7.5))


func test_a_shot_ends_on_the_drawn_foe_and_a_blast_stays_on_the_sims_point() -> void:
	var drawn := Vector3(1.0, 2.0, 3.0)
	assert_eq(ShotsView.body_point(2.5, 7.5, drawn), drawn)
	var blast := ShotsView.body_point(2.5, 7.5, drawn, true)
	var plain := ShotsView.body_point(2.5, 7.5)
	assert_eq(blast, Vector3(plain.x, drawn.y, plain.z))


func test_a_foe_that_stops_being_drawn_loses_its_hit_point() -> void:
	var made := _drawn()
	var view: FoesView = made[0]
	var game: GameState = made[1]
	var gone: Foe = game.foes[0]
	assert_ne(view.hit_at(gone.id), Vector3.INF)
	game.foes.erase(gone)
	view.update(game, 0.0)
	assert_eq(view.hit_at(gone.id), Vector3.INF)
