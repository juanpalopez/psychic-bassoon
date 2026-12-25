## What a tower's model is made of: its triangle budget, the Thimble Mortar's shared paper balls,
## the parts a level adds, and the paper puff of a shot.
extends GutTest

const SCENE := preload("res://render/tower_view.tscn")
const TOWERS := preload("res://content/towers.gd")


func _tower(level: int, type: String) -> Tower:
	var tower := Tower.new()
	tower.id = 1
	tower.type = type
	tower.col = 3
	tower.row = 6
	tower.level = level
	return tower


func _view(level: int, type: String, look: TowerLook = null, footprint: int = 2) -> TowerView:
	var view := SCENE.instantiate() as TowerView
	add_child_autofree(view)
	view.setup(
		_tower(level, type), look if look != null else TowerLooks.for_type(type), 0.3, footprint
	)
	return view


func test_the_mortars_paper_balls_share_one_mesh() -> void:
	var model := _view(0, "thimbleMortar").get_node("Model")
	var first := StopMotion.part(model, "_BallA") as MeshInstance3D
	var second := StopMotion.part(model, "_BallB") as MeshInstance3D
	assert_eq(first.mesh, second.mesh)


func test_a_tower_model_keeps_to_its_triangle_budget() -> void:
	for id in TOWERS.TOWER_IDS:
		var triangles := 0
		for part in StopMotion.meshes(_view(0, id).get_node("Model")):
			triangles += part.mesh.get_faces().size() / 3
		assert_lte(triangles, 3000, id)


func test_every_part_is_told_the_towers_level() -> void:
	for level in 3:
		for part in StopMotion.meshes(_view(level, "thimbleMortar").get_node("Model")):
			assert_eq(part.get_instance_shader_parameter("tier"), level, part.name)


func test_the_puff_shows_for_three_poses_after_a_shot_and_folds_away() -> void:
	assert_eq(TowerView.puff_at(0.0), TowerView.PUFF[0])
	assert_eq(TowerView.puff_at(1.5 / TowerView.PUFF_FPS), TowerView.PUFF[1])
	assert_eq(TowerView.puff_at(3.0 / TowerView.PUFF_FPS), 0.0)
	assert_eq(TowerView.puff_at(INF), 0.0, "a tower that never shot has none")
	var view := _view(0, "thimbleMortar")
	var barrel := StopMotion.part(view, "_Barrel") as MeshInstance3D
	view.fire(view.global_position + Vector3(3, 0, 0))
	assert_eq(barrel.get_instance_shader_parameter("puff"), TowerView.PUFF[0])
	view.advance(0.2)
	assert_eq(barrel.get_instance_shader_parameter("puff"), 0.0)
