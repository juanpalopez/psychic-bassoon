## The river's water: a flat sheet at `TerrainField.WATER_HEIGHT` over every gorge cell, run in
## under the banks so no gap shows at the foot of a cliff, with foam (vertex alpha) toward the
## banks. Chunked like the terraces. The water shader moves and colours it.
@tool
class_name WaterBuilder
extends DioramaBuilder

## How far the sheet runs in under a bank, in cells.
const UNDER_BANK := 0.45
## The foam starts this far from a cell's middle toward a bank and is full at the sheet's edge.
const FOAM_FROM := 0.32
## The pieces under the banks lie this much (or twice this) under the cell's own square.
const STRIP_DROP := 0.003

## The waterfall, from its lip down: how far out from the edge of the high water (cells) and how
## far down the drop (0 to 1) each fold of the sheet is, and how far it runs in under the banks.
const FALL_FOLDS: Array[Vector2] = [
	Vector2(-0.12, 0.0),
	Vector2(0.06, 0.03),
	Vector2(0.17, 0.2),
	Vector2(0.24, 0.6),
	Vector2(0.3, 1.05)
]

## How white the water is where it falls and lands (half of it is the vertex alpha at the edge).
const CHURN := 1.7

## The material the water wears (`Diorama` sets it).
var material: Material


func build(field: TerrainField) -> void:
	clear()
	var buckets := {}
	var fall := MeshBucket.new()
	for j in field.size.y:
		for i in field.size.x:
			var cell := field.origin + Vector2i(i, j)
			if not field.is_gorge(cell):
				continue
			var key := TerraceBuilder.chunk_of(cell, Vector2i(field.map.cols, field.map.rows))
			# the water out in the haze is little, so it is one surface (the board's cap)
			if key.x >= TerraceBuilder.FAR_KEY:
				key = Vector2i(TerraceBuilder.FAR_KEY, TerraceBuilder.FAR_KEY)
			if not buckets.has(key):
				buckets[key] = MeshBucket.new()
			_cell(field, cell, field.water_at(cell), buckets[key])
			if _falls(field, cell):
				_fall(field, cell, fall)
	var keys := buckets.keys()
	keys.sort()
	for key in keys:
		var chunk := "Water" + TerraceBuilder.chunk_name(key)
		add_mesh(chunk, buckets[key].to_mesh(), material, false)
	if not fall.is_empty():
		add_mesh("Waterfall", fall.to_mesh(), PaperLook.material("waterfall"), false)


## Whether the high water in `cell` pours into the cell on the map's side of it.
func _falls(field: TerrainField, cell: Vector2i) -> bool:
	var below := cell - field.fall_out
	return field.high_water.has(cell) and field.is_gorge(below) and not field.high_water.has(below)


## The falling sheet off one cell of high water; the vertex alpha is how far down it is.
func _fall(field: TerrainField, cell: Vector2i, bucket: MeshBucket) -> void:
	var ahead := -Vector2(field.fall_out)
	var side := Vector2(-ahead.y, ahead.x)
	var middle := field.cell_centre(cell)
	var edge := Vector2(middle.x, middle.z) + ahead * 0.5
	var from := -0.5
	var to := 0.5
	if not field.is_gorge(cell - field.fall_out + Vector2i(-side)):
		from -= UNDER_BANK
	if not field.is_gorge(cell - field.fall_out + Vector2i(side)):
		to += UNDER_BANK
	var top := field.water_at(cell)
	var drop := top - TerrainField.WATER_HEIGHT
	for k in FALL_FOLDS.size() - 1:
		var corners: Array[Vector3] = []
		for corner: Vector2 in [Vector2(from, 0), Vector2(to, 0), Vector2(to, 1), Vector2(from, 1)]:
			var fold := FALL_FOLDS[k + int(corner.y)]
			var at := edge + side * corner.x + ahead * fold.x
			corners.append(Vector3(at.x, top + 0.01 - drop * fold.y, at.y))
		var high := Color(1.0, 1.0, 1.0, minf(FALL_FOLDS[k].y, 1.0))
		var low := Color(1.0, 1.0, 1.0, minf(FALL_FOLDS[k + 1].y, 1.0))
		var normal := Vector3(ahead.x, 0.5, ahead.y).normalized()
		bucket.quad(corners[0], corners[1], corners[2], corners[3], normal, high, high, low, low)


## The sheet over one gorge cell: its square, plus a strip under each bank beside it and a
## corner piece where two banks meet over a bank corner.
func _cell(field: TerrainField, cell: Vector2i, y: float, bucket: MeshBucket) -> void:
	var at := field.cell_centre(cell)
	var bank := {}
	for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		bank[side] = not field.is_gorge(cell + side)
	# the foot of the waterfall, and its lip, churn white
	var churn := Vector2.ZERO
	for side: Vector2i in bank:
		if not bank[side] and field.water_at(cell + side) != field.water_at(cell):
			churn = Vector2(side)
	# the pieces as boxes of offsets from the cell's middle (x across, y in depth)
	var pieces: Array[Rect2] = [Rect2(-0.5, -0.5, 1.0, 1.0)]
	if bank[Vector2i.LEFT]:
		pieces.append(Rect2(-0.5 - UNDER_BANK, -0.5, UNDER_BANK, 1.0))
	if bank[Vector2i.RIGHT]:
		pieces.append(Rect2(0.5, -0.5, UNDER_BANK, 1.0))
	if bank[Vector2i.UP]:
		pieces.append(Rect2(-0.5, -0.5 - UNDER_BANK, 1.0, UNDER_BANK))
	if bank[Vector2i.DOWN]:
		pieces.append(Rect2(-0.5, 0.5, 1.0, UNDER_BANK))
	for corner in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(1, 1), Vector2i(-1, 1)]:
		var across := Vector2i(corner.x, 0)
		var deep := Vector2i(0, corner.y)
		# where two banks meet, under the corner of the land (the diagonal cell may be gorge too:
		# its own square lies higher than this piece, so the two never fight)
		if bank[across] and bank[deep]:
			var x := -0.5 - UNDER_BANK if corner.x < 0 else 0.5
			var z := -0.5 - UNDER_BANK if corner.y < 0 else 0.5
			pieces.append(Rect2(x, z, UNDER_BANK, UNDER_BANK))
	for k in pieces.size():
		var piece := pieces[k]
		# the pieces under the banks of two cells side-stepping the river can overlap: they lie a
		# hair under the cell's square, at a height by column so neighbours never share a plane
		var lift := 0.0 if k == 0 else -STRIP_DROP * float(1 + posmod(cell.x, 2))
		if k > 0 and piece.size.x < 1.0 and piece.size.y < 1.0:
			lift -= 2.0 * STRIP_DROP
		var points: Array[Vector2] = [
			piece.position,
			Vector2(piece.end.x, piece.position.y),
			piece.end,
			Vector2(piece.position.x, piece.end.y),
		]
		var corners: Array[Vector3] = []
		var colours: Array[Color] = []
		for point in points:
			corners.append(Vector3(at.x + point.x, y + lift, at.z + point.y))
			var foam := maxf(_foam(point, bank), point.dot(churn) * CHURN)
			colours.append(Color(1.0, 1.0, 1.0, foam))
		bucket.quad(
			corners[0],
			corners[1],
			corners[2],
			corners[3],
			Vector3.UP,
			colours[0],
			colours[1],
			colours[2],
			colours[3]
		)


## The foam at an offset from the cell's middle: rising toward each bank beside the cell.
func _foam(point: Vector2, bank: Dictionary) -> float:
	var foam := 0.0
	var reach := 0.5 + UNDER_BANK - FOAM_FROM
	if bank[Vector2i.LEFT]:
		foam = maxf(foam, (-point.x - FOAM_FROM) / reach)
	if bank[Vector2i.RIGHT]:
		foam = maxf(foam, (point.x - FOAM_FROM) / reach)
	if bank[Vector2i.UP]:
		foam = maxf(foam, (-point.y - FOAM_FROM) / reach)
	if bank[Vector2i.DOWN]:
		foam = maxf(foam, (point.y - FOAM_FROM) / reach)
	return clampf(foam, 0.0, 1.0)
