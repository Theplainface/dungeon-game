extends RefCounted

const MAX_MAP_AXIS: int = 129
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]


static func validate(floor_data: Dictionary) -> PackedStringArray:
	var problems: PackedStringArray = []
	if typeof(floor_data.get("rows")) != TYPE_PACKED_STRING_ARRAY:
		return PackedStringArray(["rows must be a PackedStringArray"])
	if typeof(floor_data.get("start")) != TYPE_VECTOR2I or typeof(floor_data.get("teleport")) != TYPE_VECTOR2I:
		return PackedStringArray(["start and teleport must be Vector2i cells"])
	if typeof(floor_data.get("encounters")) != TYPE_ARRAY:
		return PackedStringArray(["encounters must be an array"])
	var rows: PackedStringArray = floor_data["rows"]
	if rows.size() < 3 or rows.size() > MAX_MAP_AXIS:
		return PackedStringArray(["map height outside supported bounds"])
	var width: int = rows[0].length()
	if width < 3 or width > MAX_MAP_AXIS:
		return PackedStringArray(["map width outside supported bounds"])
	for row: String in rows:
		if row.length() != width:
			return PackedStringArray(["map rows must have equal width"])
	var starts: int = 0
	var walkable_count: int = 0
	var marked_start: Vector2i = Vector2i(-1, -1)
	for y: int in range(rows.size()):
		for x: int in range(width):
			var symbol: String = rows[y][x]
			if symbol not in ["#", ".", "S"]:
				problems.append("unknown map symbol")
			if (x == 0 or y == 0 or x == width - 1 or y == rows.size() - 1) and symbol != "#":
				problems.append("map boundary must be closed")
			if symbol == "S":
				starts += 1
				marked_start = Vector2i(x, y)
			if symbol in [".", "S"]:
				walkable_count += 1
	var start: Vector2i = floor_data["start"]
	if starts != 1 or marked_start != start:
		problems.append("exactly one start marker must match start metadata")
	if not problems.is_empty():
		return problems
	var visited: Dictionary[Vector2i, bool] = {start: true}
	var pending: Array[Vector2i] = [start]
	var cursor: int = 0
	while cursor < pending.size():
		var cell: Vector2i = pending[cursor]
		cursor += 1
		for direction: Vector2i in DIRECTIONS:
			var neighbor: Vector2i = cell + direction
			if _walkable(rows, neighbor) and not visited.has(neighbor):
				visited[neighbor] = true
				pending.append(neighbor)
	if visited.size() != walkable_count:
		problems.append("all walkable cells must connect to start")
	var teleport: Vector2i = floor_data["teleport"]
	if teleport == start or not visited.has(teleport):
		problems.append("teleport must be reachable and distinct from start")
	var occupied: Dictionary[Vector2i, bool] = {start: true}
	occupied[teleport] = true
	var encounters: Array = floor_data["encounters"]
	if encounters.is_empty():
		problems.append("at least one encounter is required")
	for value: Variant in encounters:
		if typeof(value) != TYPE_VECTOR2I:
			problems.append("encounter positions must be Vector2i cells")
			continue
		var cell: Vector2i = value
		if occupied.has(cell) or not visited.has(cell):
			problems.append("encounters must be distinct reachable cells excluding start and teleport")
		occupied[cell] = true
	return problems


static func _walkable(rows: PackedStringArray, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= rows.size() or cell.x < 0 or cell.x >= rows[0].length():
		return false
	return rows[cell.y][cell.x] in [".", "S"]
