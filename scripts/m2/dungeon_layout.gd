class_name DungeonLayout
extends RefCounted
## Text layout of one dungeon floor. Rows run north to south, columns west to east.
## Keeping the map as data (not scene nodes) lets later floors be generated or loaded.

const WALL: String = "#"
const FLOOR: String = "."
const START: String = "S"

## 5x5 walkable room inside a one-cell wall ring. S marks the player start.
const TEST_ROOM: PackedStringArray = [
	"#######",
	"#.....#",
	"#.....#",
	"#..S..#",
	"#.....#",
	"#.....#",
	"#######",
]

## Two rooms joined by a one-cell doorway, with one pillar in the east room.
const TEST_FLOOR: PackedStringArray = [
	"###########",
	"#.....#...#",
	"#.....#...#",
	"#..S......#",
	"#.....#...#",
	"#.....#.#.#",
	"###########",
]


static func get_width(rows: PackedStringArray) -> int:
	return rows[0].length() if rows.size() > 0 else 0


static func get_height(rows: PackedStringArray) -> int:
	return rows.size()


## Cells outside the map count as walls so nothing can walk off the edge.
static func is_wall(rows: PackedStringArray, cell: Vector2i) -> bool:
	if cell.y < 0 or cell.y >= get_height(rows):
		return true
	if cell.x < 0 or cell.x >= get_width(rows):
		return true
	return rows[cell.y][cell.x] == WALL


## Returns the cell marked S, or (-1, -1) if the layout has no start.
static func find_start(rows: PackedStringArray) -> Vector2i:
	for y: int in range(get_height(rows)):
		var x: int = rows[y].find(START)
		if x != -1:
			return Vector2i(x, y)
	return Vector2i(-1, -1)
