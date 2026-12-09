class_name AdventureIntroductionLayout
extends RefCounted
## Demo introduction only: water and the fishing character block walking.

const ROWS: PackedStringArray = [
	"#########",
	"#~~~~~~~#",
	"#~~~F~~~#",
	"#.......#",
	"#.......#",
	"#...S...#",
	"#########",
]
const CELL_SIZE: float = 2.0
const START_CELL: Vector2i = Vector2i(4, 5)
const CHARACTER_CELL: Vector2i = Vector2i(4, 2)
const APPROACH_CELL: Vector2i = Vector2i(4, 3)


static func get_tile(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= ROWS.size():
		return "#"
	if cell.x < 0 or cell.x >= ROWS[cell.y].length():
		return "#"
	return ROWS[cell.y].substr(cell.x, 1)


static func is_blocked(cell: Vector2i) -> bool:
	var tile: String = get_tile(cell)
	return tile != "." and tile != "S"


static func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL_SIZE, 0.0, cell.y * CELL_SIZE)
