@tool
class_name InventoryItemData
extends ContentData

# Occupied cells in the unrotated item; coordinates must be unique and nonnegative.
@export var cells: Array[Vector2i] = [Vector2i.ZERO]


func is_shape_valid() -> bool:
	if cells.is_empty():
		return false
	var seen: Array[Vector2i] = []
	for cell: Vector2i in cells:
		if cell.x < 0 or cell.y < 0 or cell in seen:
			return false
		seen.append(cell)
	return true


# Clockwise quarter-turns, normalized to a top-left bounding-box origin.
# Returns a fresh array so callers cannot mutate the shared definition.
func rotated_cells(quarter_turns: int = 0) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not is_shape_valid():
		return result
	var turns: int = posmod(quarter_turns, 4)
	for cell: Vector2i in cells:
		var rotated: Vector2i = cell
		for turn: int in range(turns):
			rotated = Vector2i(-rotated.y, rotated.x)
		result.append(rotated)
	var minimum: Vector2i = result[0]
	for cell: Vector2i in result:
		minimum.x = mini(minimum.x, cell.x)
		minimum.y = mini(minimum.y, cell.y)
	for index: int in range(result.size()):
		result[index] -= minimum
	return result
