## Where the grass lies in the shade of the things that rest on it: the road's curbs and the
## sockets' discs. One small grey picture of the board seen from above, white under a thing and
## fading to black `REACH` cells out from it, which `paper_ground.gdshader` darkens the grass by.
## Without it the road and the discs look afloat. It costs no triangle and no draw call.
class_name ContactShade
extends RefCounted

const LOOKS := preload("res://render/diorama/diorama_looks.gd")
## Pixels to a cell, how far the shade reaches and how far past the board it is drawn (cells).
const PIXELS := 10
const REACH := 0.5
const MARGIN := 12


## The picture for a diorama's field.
static func image(field: TerrainField) -> Image:
	var map := field.map
	var size := Vector2i(map.cols + 2 * MARGIN, map.rows + 2 * MARGIN) * PIXELS
	var shade := PackedByteArray()
	shade.resize(size.x * size.y)
	var half := map.road_width / 2.0
	for line in RoadBedBuilder.centrelines(field.routes):
		for k in line.size() - 1:
			_stamp(shade, size, line[k], line[k + 1], half)
	for anchor in map.sockets:
		var centre := Vector2(anchor) + Vector2.ONE * float(map.footprint) / 2.0
		_stamp(shade, size, centre, centre, Board.DISC_RADIUS * float(map.footprint) / 2.0)
	return Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, shade)


## Hands the picture for `field` to the ground's material.
static func apply(field: TerrainField) -> void:
	var ground := PaperLook.material("paper_ground")
	var corner := BoardSpace.point_to_world(-float(MARGIN), -float(MARGIN))
	var cells := Vector2(field.map.cols, field.map.rows) + Vector2.ONE * 2.0 * float(MARGIN)
	ground.set_shader_parameter("contact_map", ImageTexture.create_from_image(image(field)))
	ground.set_shader_parameter("contact_corner", Vector2(corner.x, corner.z))
	ground.set_shader_parameter("contact_size", cells)


## How dark the grass is `gap` cells out from a thing's edge: 1 under it, 0 from `REACH` on.
static func strength(gap: float) -> float:
	return clampf(1.0 - gap / REACH, 0.0, 1.0)


## Draws one thing `radius` round the line from `a` to `b` (sim cells), keeping the darkest.
static func _stamp(
	shade: PackedByteArray, size: Vector2i, a: Vector2, b: Vector2, radius: float
) -> void:
	var out := Vector2.ONE * (radius + REACH)
	var shift := Vector2.ONE * float(MARGIN)
	var low := Vector2i(((a.min(b) - out + shift) * PIXELS).floor()).clamp(Vector2i.ZERO, size)
	var high := Vector2i(((a.max(b) + out + shift) * PIXELS).ceil()).clamp(Vector2i.ZERO, size)
	for y in range(low.y, high.y):
		for x in range(low.x, high.x):
			var at := (Vector2(x, y) + Vector2(0.5, 0.5)) / PIXELS - shift
			var near := Geometry2D.get_closest_point_to_segment(at, a, b)
			var value := int(255.0 * strength(at.distance_to(near) - radius))
			var index := y * size.x + x
			if value > shade[index]:
				shade[index] = value
