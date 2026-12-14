extends RefCounted
## D01 inventory record: 8 columns x 9 rows. Placing an item in the grid equips it.
## Plus 3 consumable slots, each one cell, used once from the Item wheel action (Q06a).
## Item ids are checked against ContentRegistry by the mode adapter (D03), not here.
##
## Placement: {"instance_id", "item_id", "cell": [x, y], "size": [w, h],
##             "durability": null, "upgrade_level": null}
## Consumable slot: null or {"instance_id", "item_id"}.
## "durability" and "upgrade_level" are reserved hooks (Q22 / deferred workshop):
## schema 1 accepts only null, so nothing can depend on them yet.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const COLUMNS: int = 8
const ROWS: int = 9
const CONSUMABLE_SLOTS: int = 3
const PLACEMENT_KEYS: Array = ["instance_id", "item_id", "cell", "size", "durability", "upgrade_level"]

var placements: Array[Dictionary] = []
var consumables: Array = [null, null, null]


func place(instance_id: String, item_id: String, cell: Vector2i, size: Vector2i = Vector2i.ONE) -> bool:
	var candidate: Dictionary = {"instance_id": instance_id, "item_id": item_id, "cell": [cell.x, cell.y], "size": [size.x, size.y], "durability": null, "upgrade_level": null}
	var trial: Array = to_dict()["grid"]
	trial.append(candidate)
	if not _validate_grid(trial).is_empty():
		return false
	placements.append(candidate)
	return true


func set_consumable(slot: int, instance_id: String, item_id: String) -> bool:
	if slot < 0 or slot >= CONSUMABLE_SLOTS or consumables[slot] != null or instance_id.is_empty() or item_id.is_empty():
		return false
	if has_instance(instance_id):
		return false
	consumables[slot] = {"instance_id": instance_id, "item_id": item_id}
	return true


## Item wheel action: returns the consumed item id and empties the slot, or "".
func use_consumable(slot: int) -> String:
	if slot < 0 or slot >= CONSUMABLE_SLOTS or consumables[slot] == null:
		return ""
	var item_id: String = consumables[slot]["item_id"]
	consumables[slot] = null
	return item_id


func has_instance(instance_id: String) -> bool:
	for placement: Dictionary in placements:
		if placement["instance_id"] == instance_id:
			return true
	for slot: Variant in consumables:
		if slot != null and slot["instance_id"] == instance_id:
			return true
	return false


func equipped_item_ids() -> PackedStringArray:
	var result: PackedStringArray = []
	for placement: Dictionary in placements:
		result.append(placement["item_id"])
	return result


func to_dict() -> Dictionary:
	var grid: Array = []
	for placement: Dictionary in placements:
		grid.append(placement.duplicate(true))
	return {"columns": COLUMNS, "rows": ROWS, "grid": grid, "consumables": consumables.duplicate(true)}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, ["columns", "rows", "grid", "consumables"]):
		errors.append("Inventory has missing or unexpected fields.")
		return errors
	if Envelope.as_int(value["columns"]) != COLUMNS or Envelope.as_int(value["rows"]) != ROWS:
		errors.append("Inventory must be %d x %d." % [COLUMNS, ROWS])
	if not (value["grid"] is Array):
		errors.append("Inventory grid must be a list.")
	else:
		errors.append_array(_validate_grid(value["grid"]))
	var slots: Variant = value["consumables"]
	if not (slots is Array) or slots.size() != CONSUMABLE_SLOTS:
		errors.append("Inventory needs exactly %d consumable slots." % CONSUMABLE_SLOTS)
		return errors
	var ids: Dictionary = {}
	if value["grid"] is Array:
		for placement: Variant in value["grid"]:
			if placement is Dictionary and placement.get("instance_id") is String:
				ids[placement["instance_id"]] = true
	for slot: Variant in slots:
		if slot == null:
			continue
		if not (slot is Dictionary) or not Envelope.has_exact_keys(slot, ["instance_id", "item_id"]) or not (slot["instance_id"] is String) or not (slot["item_id"] is String) or String(slot["instance_id"]).is_empty() or String(slot["item_id"]).is_empty():
			errors.append("Consumable slot is malformed.")
		elif ids.has(slot["instance_id"]):
			errors.append("Duplicate item instance id.")
		else:
			ids[slot["instance_id"]] = true
	return errors


static func _validate_grid(grid: Array) -> PackedStringArray:
	var errors: PackedStringArray = []
	var occupied: Dictionary = {}
	var ids: Dictionary = {}
	for placement: Variant in grid:
		if not (placement is Dictionary) or not Envelope.has_exact_keys(placement, PLACEMENT_KEYS):
			errors.append("Grid placement has missing or unexpected fields.")
			continue
		if not (placement["instance_id"] is String) or not (placement["item_id"] is String) or String(placement["instance_id"]).is_empty() or String(placement["item_id"]).is_empty():
			errors.append("Grid placement ids must be non-empty strings.")
			continue
		if placement["durability"] != null or placement["upgrade_level"] != null:
			errors.append("Reserved hooks must be null in schema 1.")
		if ids.has(placement["instance_id"]):
			errors.append("Duplicate item instance id.")
		ids[placement["instance_id"]] = true
		if not Envelope.is_cell(placement["cell"], COLUMNS, ROWS) or not Envelope.is_cell(placement["size"], COLUMNS + 1, ROWS + 1):
			errors.append("Grid placement cell/size invalid.")
			continue
		var x: int = Envelope.as_int(placement["cell"][0])
		var y: int = Envelope.as_int(placement["cell"][1])
		var w: int = Envelope.as_int(placement["size"][0])
		var h: int = Envelope.as_int(placement["size"][1])
		if w < 1 or h < 1 or x + w > COLUMNS or y + h > ROWS:
			errors.append("Grid placement is outside the 8 x 9 grid.")
			continue
		for cx: int in range(x, x + w):
			for cy: int in range(y, y + h):
				var key: Vector2i = Vector2i(cx, cy)
				if occupied.has(key):
					errors.append("Grid placements overlap.")
				occupied[key] = true
	return errors


static func from_dict(value: Variant) -> RefCounted:
	if not validate(value).is_empty():
		return null
	var result = load("res://scripts/state/inventory_state.gd").new()
	for placement: Dictionary in value["grid"]:
		result.placements.append({
			"instance_id": placement["instance_id"], "item_id": placement["item_id"],
			"cell": [int(placement["cell"][0]), int(placement["cell"][1])],
			"size": [int(placement["size"][0]), int(placement["size"][1])],
			"durability": null, "upgrade_level": null,
		})
	for index: int in range(CONSUMABLE_SLOTS):
		var slot: Variant = value["consumables"][index]
		result.consumables[index] = null if slot == null else {"instance_id": slot["instance_id"], "item_id": slot["item_id"]}
	return result
