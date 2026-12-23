## Every walking unit is drawn 1.3 times its size (owner, 2026-12-23), whatever draws it.
extends GutTest


func test_units_are_drawn_a_third_bigger() -> void:
	assert_eq(UnitSize.DRAWN, 1.3)


func test_the_knight_is_drawn_at_that_size() -> void:
	var knight: KnightModel = add_child_autofree(KnightModel.new())
	assert_almost_eq((knight.get_child(0) as Node3D).scale.y, 1.3 * 1.3, 1e-5)


func test_a_guard_is_drawn_at_that_size() -> void:
	var view: GuardsView = add_child_autofree(GuardsView.new())
	view.update(GuardKit.game_with_tent())
	var fresh := ModelLoader.scene(GuardsView.MODEL).instantiate() as Node3D
	var drawn := view.get_child(0).get_node("Model") as Node3D
	assert_almost_eq(drawn.scale.y, fresh.scale.y * 1.3, 1e-5)
	fresh.free()


func test_a_goblin_is_drawn_at_that_size() -> void:
	var view: FoesView = add_child_autofree(FoesView.new())
	var game := Game.create(42, 16, 11)
	FoeSpawner.spawn(game, "scrapGoblin", 1, 0)
	view.update(game, 0.0)
	var tall := view.drawn_scale("scrapGoblin", 0) * view.mesh_of("scrapGoblin").get_aabb().size.y
	assert_almost_eq(tall, 0.8 * 1.3, 1e-5)
