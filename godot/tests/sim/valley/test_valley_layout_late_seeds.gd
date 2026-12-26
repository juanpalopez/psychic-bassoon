extends ValleySweepKit
## The later half of `test_valley_layout.gd`'s sweeps of the seeds 1..3000 (#751).

const FIRST_SEED := 1501
const LAST_SEED := 3000


func test_every_later_seed_has_a_layout_that_passes_its_own_checks() -> void:
	_check_layouts(FIRST_SEED, LAST_SEED)


func test_the_stitched_stand_in_valley_passes_the_checks_for_every_later_seed() -> void:
	_check_stitches(FIRST_SEED, LAST_SEED)
