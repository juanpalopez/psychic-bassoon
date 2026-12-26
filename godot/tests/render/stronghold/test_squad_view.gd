extends GutTest


func after_each() -> void:
	BoardSpace.reset()


func test_every_guard_is_drawn_where_it_is_and_goes_with_its_tent() -> void:
	var state := StrongholdKit.quiet_night()
	BoardSpace.use_map(state.map.cols, state.map.rows)
	var view: SquadView = add_child_autofree(SquadView.new())
	var bars: FoeBars = add_child_autofree(FoeBars.new())
	var tent := StrongholdKit.put(state, &"guardTent")
	Stronghold.tick(state)
	view.update(state, 1.0, bars)
	assert_eq(view._nodes.size(), 3)
	var guard := state.guards[0]
	var at := BoardSpace.point_to_world(guard.x, guard.y)
	assert_almost_eq(view._nodes[guard.id].position, at, Vector3.ONE * 0.001)
	assert_eq(SquadView.clip_for(guard), "idle")
	guard.cooldown = 0.5
	assert_eq(SquadView.clip_for(guard), "strike")
	StrongholdGuards.hurt(guard, 1e6)
	assert_eq(SquadView.clip_for(guard), "fall")
	StrongholdBuildings.remove(state, tent.id)
	Stronghold.tick(state)
	view.update(state, 1.0, bars)
	assert_eq(view._nodes.size(), 0)
