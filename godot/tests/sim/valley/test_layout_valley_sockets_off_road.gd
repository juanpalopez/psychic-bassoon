extends ValleySocketKit
## No socket cell of the layout valley is a road cell (#517): the stitcher marks the road bed after
## the regions placed their sockets, so a socket the band reaches in the stitched map is a defect.
## The seeds from 151 on are in `test_layout_valley_sockets_later_seeds.gd`.

const SWEEP_FIRST := 1
const SWEEP_LAST := 150


func test_no_socket_cell_is_a_road_cell_on_the_first_seeds() -> void:
	_check_off_road(SWEEP_FIRST, SWEEP_LAST)


## Every seed stitches at 40 by 24 (#480) with the six regions' own numbers of blocks, which do not
## grow with the board (#661: 18 to 20 together).
func test_every_seed_to_150_stitches_with_18_to_20_sockets() -> void:
	_check_socket_count(SWEEP_FIRST, SWEEP_LAST)
