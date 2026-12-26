extends ValleySocketKit
## `test_layout_valley_sockets_off_road.gd` on the seeds after its own (#751).

const SWEEP_FIRST := 151
const SWEEP_LAST := 300
const LATE_FIRST := 3001
const LATE_LAST := 3050


func test_no_socket_cell_is_a_road_cell_on_seeds_151_to_300() -> void:
	_check_off_road(SWEEP_FIRST, SWEEP_LAST)


## Every seed stitches at 40 by 24 (#480) with the six regions' own numbers of blocks, which do not
## grow with the board (#661: 18 to 20 together).
func test_every_seed_from_151_to_300_stitches_with_18_to_20_sockets() -> void:
	_check_socket_count(SWEEP_FIRST, SWEEP_LAST)


func test_no_socket_cell_is_a_road_cell_on_later_seeds() -> void:
	_check_off_road(LATE_FIRST, LATE_LAST)
