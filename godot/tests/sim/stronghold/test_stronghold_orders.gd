extends GutTest


func test_letting_go_of_a_key_keeps_a_later_order() -> void:
	var state := StrongholdKit.quiet_night()
	var orc := StrongholdKit.foe_at(state, &"corrugatedOrc", 34.5, 30.5)
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.UP))
	StrongholdKit.do(state, StrongholdCommand.attack(orc.id))
	StrongholdKit.do(state, StrongholdCommand.steer(Vector2.ZERO))
	assert_eq(state.knight.target_id, orc.id)
