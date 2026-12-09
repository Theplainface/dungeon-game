@tool
class_name InventoryGrid
extends RefCounted

signal changed

var _size: Vector2i
var _placements: Dictionary = {}


func _init(grid_size: Vector2i = Vector2i(6, 4)) -> void:
	_size = grid_size


func get_size() -> Vector2i:
	return _size


func item_count() -> int:
	return _placements.size()


func has_item(instance_id: StringName) -> bool:
	return _placements.has(instance_id)


func item_ids() -> Array[StringName]:
	var result: Array[StringName] = []
	for instance_id: StringName in _placements:
		result.append(instance_id)
	result.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return result


# Snapshot of placement state; the item definition remains a shared resource.
func get_placement(instance_id: StringName) -> Dictionary:
	if not has_item(instance_id):
		return {}
	var placement: Dictionary = _placements[instance_id]
	return placement.duplicate()


func occupied_cells(instance_id: StringName) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if not has_item(instance_id):
		return result
	var placement: Dictionary = _placements[instance_id]
	var data: InventoryItemData = placement["data"]
	var origin: Vector2i = placement["origin"]
	var turns: int = placement["turns"]
	for cell: Vector2i in data.rotated_cells(turns):
		result.append(origin + cell)
	return result


func item_at(cell: Vector2i) -> StringName:
	for instance_id: StringName in _placements:
		if cell in occupied_cells(instance_id):
			return instance_id
	return &""


# ignore_id permits a moving item to overlap its own previous cells.
func can_place(data: InventoryItemData, origin: Vector2i, turns: int = 0, ignore_id: StringName = &"") -> bool:
	if data == null or not data.is_shape_valid():
		return false
	if _size.x <= 0 or _size.y <= 0:
		return false
	for offset: Vector2i in data.rotated_cells(turns):
		var cell: Vector2i = origin + offset
		if cell.x < 0 or cell.y < 0 or cell.x >= _size.x or cell.y >= _size.y:
			return false
		var occupant: StringName = item_at(cell)
		if occupant != &"" and occupant != ignore_id:
			return false
	return true


func add_item(instance_id: StringName, data: InventoryItemData, origin: Vector2i, turns: int = 0) -> bool:
	if instance_id == &"" or has_item(instance_id):
		return false
	if not can_place(data, origin, turns):
		return false
	_placements[instance_id] = {"data": data, "origin": origin, "turns": posmod(turns, 4)}
	changed.emit()
	return true


# Commit only after validation; failed moves preserve the complete placement.
func move_item(instance_id: StringName, origin: Vector2i, turns: int = 0) -> bool:
	if not has_item(instance_id):
		return false
	var placement: Dictionary = _placements[instance_id]
	var data: InventoryItemData = placement["data"]
	if not can_place(data, origin, turns, instance_id):
		return false
	_placements[instance_id] = {"data": data, "origin": origin, "turns": posmod(turns, 4)}
	changed.emit()
	return true


func rotate_item(instance_id: StringName, quarter_turns: int = 1) -> bool:
	if not has_item(instance_id):
		return false
	var placement: Dictionary = _placements[instance_id]
	var origin: Vector2i = placement["origin"]
	var turns: int = placement["turns"]
	return move_item(instance_id, origin, turns + quarter_turns)


func remove_item(instance_id: StringName) -> bool:
	if not _placements.erase(instance_id):
		return false
	changed.emit()
	return true
