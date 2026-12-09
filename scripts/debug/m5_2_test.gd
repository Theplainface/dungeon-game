@tool
extends EditorScript

var _failures: int = 0
var _checks: int = 0
var _changes: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _on_changed() -> void:
	_changes += 1


func _run() -> void:
	_failures = 0
	_checks = 0
	_changes = 0
	var grid: InventoryGrid = InventoryGrid.new()
	grid.changed.connect(_on_changed)
	var dot: InventoryItemData = InventoryItemData.new()
	var bar: InventoryItemData = InventoryItemData.new()
	bar.cells = [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]
	_check(grid.get_size() == Vector2i(6, 4), "default grid is 6 by 4")
	_check(grid.item_count() == 0, "grid starts empty")
	_check(grid.item_at(Vector2i.ZERO) == &"", "empty cell has no item")
	_check(not grid.can_place(null, Vector2i.ZERO), "null definition rejected")
	var invalid: InventoryItemData = InventoryItemData.new()
	invalid.cells = []
	_check(not grid.can_place(invalid, Vector2i.ZERO), "invalid shape rejected")
	_check(not grid.can_place(dot, Vector2i(-1, 0)), "left boundary enforced")
	_check(not grid.can_place(dot, Vector2i(0, -1)), "top boundary enforced")
	_check(not grid.can_place(dot, Vector2i(6, 0)), "right boundary enforced")
	_check(not grid.can_place(dot, Vector2i(0, 4)), "bottom boundary enforced")
	_check(grid.can_place(dot, Vector2i(5, 3)), "last cell fits")
	_check(not grid.add_item(&"", dot, Vector2i.ZERO), "empty instance id rejected")
	_check(grid.add_item(&"bar", bar, Vector2i.ZERO), "bar added")
	_check(_changes == 1, "successful add emits changed")
	_check(grid.item_at(Vector2i(2, 0)) == &"bar", "lookup finds non-origin occupied cell")
	_check(grid.occupied_cells(&"bar").size() == 3, "bar occupies three cells")
	_check(not grid.add_item(&"bar", dot, Vector2i(5, 3)), "duplicate instance id rejected")
	_check(not grid.add_item(&"overlap", dot, Vector2i(1, 0)), "overlapping add rejected")
	_check(grid.item_count() == 1, "failed adds leave count unchanged")
	_check(_changes == 1, "failed adds emit no change")
	_check(grid.add_item(&"copy_a", dot, Vector2i(4, 0)), "first shared-definition copy added")
	_check(grid.add_item(&"copy_b", dot, Vector2i(5, 0)), "second shared-definition copy added")
	_check(grid.move_item(&"bar", Vector2i(1, 0)), "move may overlap its previous cells")
	_check(grid.item_at(Vector2i.ZERO) == &"", "successful move releases old cell")
	var before: Dictionary = grid.get_placement(&"bar")
	var changes_before: int = _changes
	_check(not grid.move_item(&"bar", Vector2i(2, 0)), "move into another item rejected")
	_check(grid.get_placement(&"bar") == before, "collision preserves placement")
	_check(not grid.move_item(&"bar", Vector2i(5, 3), 1), "out-of-bounds rotated move rejected")
	_check(grid.get_placement(&"bar") == before, "failed rotated move preserves origin and rotation")
	_check(_changes == changes_before, "failed moves emit no change")
	_check(grid.rotate_item(&"bar"), "in-place rotation succeeds when clear")
	_check(grid.item_at(Vector2i(1, 2)) == &"bar", "rotated bar occupies vertical cells")
	_check(grid.move_item(&"bar", Vector2i(5, 1), 1), "vertical bar fits bottom-right edge")
	before = grid.get_placement(&"bar")
	_check(not grid.rotate_item(&"bar"), "in-place rotation across right edge rejected")
	_check(grid.get_placement(&"bar") == before, "failed rotation preserves placement")
	_check(grid.remove_item(&"copy_a"), "remove existing copy succeeds")
	_check(grid.has_item(&"copy_b"), "removing one copy preserves the other")
	_check(grid.item_at(Vector2i(4, 0)) == &"", "removal releases occupied cell")
	_check(not grid.remove_item(&"missing"), "missing removal rejected")
	_check(not grid.move_item(&"missing", Vector2i.ZERO), "missing move rejected")
	_check(not grid.rotate_item(&"missing"), "missing rotation rejected")
	_check(grid.get_placement(&"missing").is_empty(), "missing placement is empty")
	_check(grid.occupied_cells(&"missing").is_empty(), "missing occupied cells are empty")
	var snapshot: Dictionary = grid.get_placement(&"bar")
	snapshot["origin"] = Vector2i(99, 99)
	_check(grid.get_placement(&"bar") == before, "placement snapshot cannot move stored item")
	var cells: Array[Vector2i] = grid.occupied_cells(&"bar")
	cells.clear()
	_check(grid.occupied_cells(&"bar").size() == 3, "occupied cell array is independent")
	var ids: Array[StringName] = grid.item_ids()
	_check(ids == [&"bar", &"copy_b"], "ids sorted and removed id absent")
	ids.clear()
	_check(grid.item_count() == 2, "id list is independent")
	var tiny: InventoryGrid = InventoryGrid.new(Vector2i(1, 1))
	_check(tiny.get_size() == Vector2i(1, 1), "custom dimensions retained")
	_check(tiny.add_item(&"one", dot, Vector2i.ZERO), "custom grid accepts fitting item")
	_check(not tiny.add_item(&"two", dot, Vector2i.ZERO), "full grid rejects extra item")
	_check(tiny.item_count() == 1 and tiny.has_item(&"one"), "full-grid rejection preserves existing item")
	_check(not tiny.has_item(&"two"), "rejected item not inserted")
	var zero: InventoryGrid = InventoryGrid.new(Vector2i(0, 4))
	var negative: InventoryGrid = InventoryGrid.new(Vector2i(6, -1))
	_check(not zero.can_place(dot, Vector2i.ZERO), "zero-width grid rejects placement")
	_check(not negative.can_place(dot, Vector2i.ZERO), "negative-height grid rejects placement")
	var holes: InventoryGrid = InventoryGrid.new(Vector2i(2, 2))
	var elbow: InventoryItemData = InventoryItemData.new()
	elbow.cells = [Vector2i.ZERO, Vector2i(0, 1), Vector2i(1, 1)]
	_check(holes.add_item(&"elbow", elbow, Vector2i.ZERO), "L shape placed")
	_check(holes.add_item(&"hole", dot, Vector2i(1, 0)), "empty cell inside bounding box remains usable")
	var original_elbow: Dictionary = holes.get_placement(&"elbow")
	_check(not holes.rotate_item(&"elbow"), "rotation into occupied hole rejected")
	_check(holes.get_placement(&"elbow") == original_elbow, "rotation collision preserves L placement")
	_check(holes.remove_item(&"hole"), "hole blocker removed")
	_check(holes.rotate_item(&"elbow", -1), "negative rotation supported")
	_check(holes.get_placement(&"elbow")["turns"] == 3, "stored rotation normalized")
	print("M5.2 result: %d checks, %d failures" % [_checks, _failures])
