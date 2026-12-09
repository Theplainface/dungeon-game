@tool
extends EditorScript

var _checks: int = 0
var _failures: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _run() -> void:
	_checks = 0
	_failures = 0
	var rows: PackedStringArray = AdventureIntroductionLayout.ROWS
	_check(rows.size() == 7, "seven map rows")
	var rectangular: bool = true
	var enclosed: bool = true
	var valid_tiles: bool = true
	var starts: int = 0
	var characters: int = 0
	for y: int in range(rows.size()):
		rectangular = rectangular and rows[y].length() == 9
		for x: int in range(rows[y].length()):
			var cell: Vector2i = Vector2i(x, y)
			var tile: String = AdventureIntroductionLayout.get_tile(cell)
			valid_tiles = valid_tiles and tile in ["#", "~", "F", ".", "S"]
			if tile == "S":
				starts += 1
			if tile == "F":
				characters += 1
			if x == 0 or y == 0 or x == rows[y].length() - 1 or y == rows.size() - 1:
				enclosed = enclosed and tile == "#" and AdventureIntroductionLayout.is_blocked(cell)
	_check(rectangular, "all rows nine cells wide")
	_check(enclosed, "boundary fully enclosed and blocked")
	_check(valid_tiles, "only known tile markers")
	_check(starts == 1, "exactly one start")
	_check(characters == 1, "exactly one fishing character")
	_check(AdventureIntroductionLayout.get_tile(AdventureIntroductionLayout.START_CELL) == "S", "start coordinate matches marker")
	_check(AdventureIntroductionLayout.get_tile(AdventureIntroductionLayout.CHARACTER_CELL) == "F", "character coordinate matches marker")
	_check(not AdventureIntroductionLayout.is_blocked(AdventureIntroductionLayout.START_CELL), "start walkable")
	_check(not AdventureIntroductionLayout.is_blocked(AdventureIntroductionLayout.APPROACH_CELL), "approach walkable")
	_check(AdventureIntroductionLayout.is_blocked(AdventureIntroductionLayout.CHARACTER_CELL), "character blocks walking")
	_check(AdventureIntroductionLayout.is_blocked(Vector2i(1, 1)), "water blocks walking")
	_check(AdventureIntroductionLayout.APPROACH_CELL.distance_squared_to(AdventureIntroductionLayout.CHARACTER_CELL) == 1, "approach adjacent to character")
	for cell: Vector2i in [Vector2i(-1, 3), Vector2i(9, 3), Vector2i(4, -1), Vector2i(4, 7)]:
		_check(AdventureIntroductionLayout.get_tile(cell) == "#" and AdventureIntroductionLayout.is_blocked(cell), "outside blocked: %s" % str(cell))
	var visited: Array[Vector2i] = [AdventureIntroductionLayout.START_CELL]
	var pending: Array[Vector2i] = [AdventureIntroductionLayout.START_CELL]
	var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	while not pending.is_empty():
		var current: Vector2i = pending.pop_front()
		for direction: Vector2i in directions:
			var neighbor: Vector2i = current + direction
			if not AdventureIntroductionLayout.is_blocked(neighbor) and not visited.has(neighbor):
				visited.append(neighbor)
				pending.append(neighbor)
	_check(visited.has(AdventureIntroductionLayout.APPROACH_CELL), "approach reachable from start")
	var connected: bool = true
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			var cell: Vector2i = Vector2i(x, y)
			if not AdventureIntroductionLayout.is_blocked(cell):
				connected = connected and visited.has(cell)
	_check(connected, "all walkable cells connected")
	_check(AdventureIntroductionLayout.cell_to_world(Vector2i.ZERO) == Vector3.ZERO, "origin maps to world origin")
	_check(AdventureIntroductionLayout.cell_to_world(AdventureIntroductionLayout.START_CELL) == Vector3(8.0, 0.0, 10.0), "start maps to expected world position")
	_check(AdventureIntroductionLayout.cell_to_world(AdventureIntroductionLayout.CHARACTER_CELL) == Vector3(8.0, 0.0, 4.0), "character maps to expected world position")
	print("M8.1 result: %d checks, %d failures" % [_checks, _failures])
