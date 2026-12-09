extends RefCounted

const FloorDefinition = preload("res://scripts/data/spire_floor_definition.gd")


static func generate(definition: FloorDefinition, run_seed: int) -> Dictionary:
	if definition == null or not definition.validate().is_empty():
		return {}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = run_seed
	var width: int = definition.room_columns * definition.region_size + 1
	var height: int = definition.room_rows * definition.region_size + 1
	var rows: PackedStringArray = []
	for y: int in range(height):
		rows.append("#".repeat(width))
	var rooms: Array[Rect2i] = []
	var centers: Array[Vector2i] = []
	# Alternating row direction connects adjacent regions without long jumps.
	for region_y: int in range(definition.room_rows):
		for step_x: int in range(definition.room_columns):
			var region_x: int = step_x if region_y % 2 == 0 else definition.room_columns - 1 - step_x
			var room_width: int = rng.randi_range(definition.minimum_room_size, definition.maximum_room_size)
			var room_height: int = rng.randi_range(definition.minimum_room_size, definition.maximum_room_size)
			var origin: Vector2i = Vector2i(
				region_x * definition.region_size + rng.randi_range(1, definition.region_size - room_width),
				region_y * definition.region_size + rng.randi_range(1, definition.region_size - room_height)
			)
			var room: Rect2i = Rect2i(origin, Vector2i(room_width, room_height))
			rooms.append(room)
			for y: int in range(room.position.y, room.end.y):
				for x: int in range(room.position.x, room.end.x):
					_write_cell(rows, Vector2i(x, y), ".")
			var center: Vector2i = origin + Vector2i(floori(float(room_width) / 2.0), floori(float(room_height) / 2.0))
			if not centers.is_empty():
				_connect(rows, centers[-1], center, rng.randi_range(0, 1) == 1)
			centers.append(center)
	var candidates: Array[int] = []
	for index: int in range(1, centers.size() - 1):
		candidates.append(index)
	for index: int in range(candidates.size() - 1, 0, -1):
		var other: int = rng.randi_range(0, index)
		var temporary: int = candidates[index]
		candidates[index] = candidates[other]
		candidates[other] = temporary
	var encounters: Array[Vector2i] = []
	for index: int in range(definition.encounter_count):
		encounters.append(centers[candidates[index]])
	_write_cell(rows, centers[0], "S")
	return {
		"floor_id": definition.id, "seed": run_seed, "rows": rows,
		"start": centers[0], "teleport": centers[-1],
		"encounters": encounters, "rooms": rooms,
	}


static func _connect(rows: PackedStringArray, start: Vector2i, end: Vector2i, horizontal_first: bool) -> void:
	var corner: Vector2i = Vector2i(end.x, start.y) if horizontal_first else Vector2i(start.x, end.y)
	_carve_line(rows, start, corner)
	_carve_line(rows, corner, end)


static func _carve_line(rows: PackedStringArray, start: Vector2i, end: Vector2i) -> void:
	var cursor: Vector2i = start
	var direction: Vector2i = Vector2i(signi(end.x - start.x), signi(end.y - start.y))
	_write_cell(rows, cursor, ".")
	while cursor != end:
		cursor += direction
		_write_cell(rows, cursor, ".")


static func _write_cell(rows: PackedStringArray, cell: Vector2i, symbol: String) -> void:
	var row: String = rows[cell.y]
	rows[cell.y] = row.left(cell.x) + symbol + row.substr(cell.x + 1)
