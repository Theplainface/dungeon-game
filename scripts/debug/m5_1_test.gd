@tool
extends EditorScript

var _failures: int = 0
var _checks: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _same(actual: Array[Vector2i], expected: Array[Vector2i]) -> bool:
	if actual.size() != expected.size():
		return false
	for cell: Vector2i in expected:
		if actual.count(cell) != 1:
			return false
	return true


func _run() -> void:
	_failures = 0
	_checks = 0
	var item: InventoryItemData = InventoryItemData.new()
	_check(item.is_shape_valid(), "default single cell is valid")
	_check(_same(item.rotated_cells(1), [Vector2i.ZERO]), "single cell rotates in place")
	item.cells = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)]
	_check(item.is_shape_valid(), "three-cell rectangle is valid")
	_check(_same(item.rotated_cells(1), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)]), "rectangle rotates vertically")
	item.cells = [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 1)]
	var original: Array[Vector2i] = item.cells.duplicate()
	_check(item.is_shape_valid(), "L shape is valid")
	_check(_same(item.rotated_cells(1), [Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1)]), "L rotates clockwise and normalizes")
	_check(_same(item.rotated_cells(2), [Vector2i(1, 1), Vector2i(1, 0), Vector2i(0, 0)]), "L rotates 180 degrees")
	_check(_same(item.rotated_cells(3), [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 0)]), "L rotates 270 degrees")
	_check(_same(item.rotated_cells(4), original), "four turns return original shape")
	_check(_same(item.rotated_cells(-1), item.rotated_cells(3)), "negative turns wrap")
	_check(_same(item.rotated_cells(5), item.rotated_cells(1)), "large turn counts wrap")
	_check(item.cells == original, "rotation leaves definition unchanged")
	var copy: Array[Vector2i] = item.rotated_cells()
	copy[0] = Vector2i(99, 99)
	_check(item.cells == original, "returned array is independent")
	var spun: InventoryItemData = InventoryItemData.new()
	spun.cells = original.duplicate()
	for turn: int in range(4):
		spun.cells = spun.rotated_cells(1)
	_check(_same(spun.cells, original), "four successive rotations return original")
	item.cells = [Vector2i(2, 3), Vector2i(3, 3)]
	_check(_same(item.rotated_cells(), [Vector2i(0, 0), Vector2i(1, 0)]), "offset shape normalizes at zero turns")
	item.cells = []
	_check(not item.is_shape_valid(), "empty shape rejected")
	_check(item.rotated_cells(1).is_empty(), "empty shape rotates safely")
	item.cells = [Vector2i.ZERO, Vector2i.ZERO]
	_check(not item.is_shape_valid(), "duplicate cells rejected")
	_check(item.rotated_cells().is_empty(), "duplicate shape produces no cells")
	item.cells = [Vector2i(-1, 0)]
	_check(not item.is_shape_valid(), "negative x rejected")
	item.cells = [Vector2i(0, -1)]
	_check(not item.is_shape_valid(), "negative y rejected")
	_check(item.rotated_cells().is_empty(), "negative shape produces no cells")
	print("M5.1 result: %d checks, %d failures" % [_checks, _failures])
