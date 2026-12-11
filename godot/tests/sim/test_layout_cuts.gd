## The cut tree of a layout file (#569): the zones tile the board, a toy tree gives its rectangles,
## and today's valley tree gives the six rectangles `ValleyLayout._draw` wrote out by hand.
extends GutTest

const VALLEY := preload("res://content/valley/layouts/valley.gd")

const TOY := {
	"board": Vector2i(10, 8),
	"cuts":
	{
		"id": "a",
		"axis": "y",
		"at": 3,
		"jitter": 0,
		"low": "top",
		"high":
		{
			"id": "b",
			"axis": "x",
			"at": 4,
			"jitter": 1,
			"low": "bottom_left",
			"high": {"id": "c", "axis": "y", "at": 6, "jitter": 1, "low": "mid", "high": "foot"},
		},
	},
	"draw": ["b", "a", "c"],
	"zones": [{"name": "top"}, {"name": "bottom_left"}, {"name": "mid"}, {"name": "foot"}],
}


func _tiles(layout: Dictionary, rects: Array[Rect2i]) -> void:
	var board: Vector2i = layout["board"]
	var count := PackedInt32Array()
	count.resize(board.x * board.y)
	var area := 0
	for rect in rects:
		assert_true(rect.size.x > 0 and rect.size.y > 0, "no empty zone %s" % rect)
		area += rect.size.x * rect.size.y
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				count[y * board.x + x] += 1
	assert_eq(area, board.x * board.y, "the areas add up to the board")
	for cell in count:
		assert_eq(cell, 1, "every cell is in exactly one zone")


func test_a_toy_tree_gives_its_rectangles_without_jitter() -> void:
	var layout := TOY.duplicate(true)
	layout["cuts"]["high"]["jitter"] = 0
	layout["cuts"]["high"]["high"]["jitter"] = 0
	var rects := LayoutCuts.rects(layout, Rng.create(1))
	assert_eq(rects[0], Rect2i(0, 0, 10, 3))
	assert_eq(rects[1], Rect2i(0, 3, 4, 5))
	assert_eq(rects[2], Rect2i(4, 3, 6, 3))
	assert_eq(rects[3], Rect2i(4, 6, 6, 2))


func test_a_toy_tree_tiles_the_board_for_many_seeds() -> void:
	for seed in range(1, 40):
		_tiles(TOY, LayoutCuts.rects(TOY, Rng.create(seed)))


func test_jitters_are_drawn_in_the_layouts_order() -> void:
	var rng := Rng.create(5)
	var expected := {}
	for id in ["b", "a", "c"]:
		var jitter := 0 if id == "a" else 1
		expected[id] = ({"a": 3, "b": 4, "c": 6}[id] + rng.next_int(2 * jitter + 1) - jitter)
	assert_eq(LayoutCuts.places(TOY, Rng.create(5)), expected)


func test_the_valley_tree_tiles_the_board() -> void:
	var data: Dictionary = VALLEY.DATA
	assert_eq(data["board"], Vector2i(40, 24))
	for seed in range(1, 100):
		_tiles(data, LayoutCuts.rects(data, Rng.create(seed)))


func test_the_valley_tree_gives_the_hand_written_rectangles() -> void:
	var data: Dictionary = VALLEY.DATA
	for seed in [1, 2, 7, 42, 300, 3001, 3300]:
		var by_hand := Rng.create(seed)
		var left := _jitter(by_hand, 12)
		var right := _jitter(by_hand, 30)
		var ys := [_jitter(by_hand, 11), _jitter(by_hand, 11), _jitter(by_hand, 11)]
		var expected: Array[Rect2i] = [
			Rect2i(0, 0, left, ys[0]),
			Rect2i(0, ys[0], left, 24 - ys[0]),
			Rect2i(left, ys[1], right - left, 24 - ys[1]),
			Rect2i(left, 0, right - left, ys[1]),
			Rect2i(right, 0, 40 - right, ys[2]),
			Rect2i(right, ys[2], 40 - right, 24 - ys[2]),
		]
		var rng := Rng.create(seed)
		assert_eq(LayoutCuts.rects(data, rng), expected, "seed %d" % seed)
		assert_eq(rng.next_int(1000), by_hand.next_int(1000), "later draws are unchanged")


func _jitter(rng: Rng, base: int) -> int:
	return base + rng.next_int(3) - 1
