## The white disc the minimap tints for its dots.
extends GutTest


func test_the_disc_is_solid_in_the_middle_and_clear_at_the_corner() -> void:
	var image := Minimap.disc().get_image()
	var size := image.get_width()
	assert_eq(size, 64)
	assert_eq(image.get_pixel(size / 2, size / 2), Color.WHITE)
	assert_eq(image.get_pixel(0, 0).a, 0.0)


func test_the_disc_is_built_once() -> void:
	assert_same(Minimap.disc(), Minimap.disc())
