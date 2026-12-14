extends RefCounted
## D01 inventory record: 8 columns x 9 rows. Placing an item in the grid equips it.
## Consumables are NOT here: they live in their own 3-slot record
## (consumable_strip_state.gd), shown as a HUD strip at the bottom-left (D-053).
## Item ids are checked against ContentRegistry by the mode adapter (D03), not here.
##
## Placement: {"instance_id", "item_id", "cell": [x, y], "size": [w, h],
##             "durability", "max_durability", "origin": {"run_id", "floor_index"},
##             "upgrade_level": null}
## origin.run_id is the Tower/Crypt run that picked the item up ("starter" for the
## starting kit). An item whose run_id equals the current run id is a pickup of
## this run; anything else entered the run with the player (D-052).
## durability is real data in schema 1 (D-052). 0 means broken: the item stays but
## its stat bonus is disabled (proposed). upgrade_level is a reserved null-only hook.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const COLUMNS: int = 8
const ROWS: int = 9
const DEFAULT_MAX_DURABILITY: int = 100
const MAX_DURABILITY_LIMIT: int = 100000
const STARTER_RUN_ID: String = "starter"
const PLACEMENT_KEYS: Array = ["instance_id", "item_id", "cell", "size", "durability", "max_durability", "origin", "upgrade_level"]

var placements: Array[Dictionary] = []


static func make_origin(run_id: String, floor_index: int) -> Dictionary:
	return {"run_id": run_id, "floor_index": floor_index}


func place(instance_id: String, item_id: String, cell: Vector2i, size: Vector2i = Vector2i.ONE, run_id: String = STARTER_RUN_ID, floor_index: int = 0, max_durability: int = DEFAULT_MAX_DURABILITY) -> bool:
	var candidate: Dictionary = {
		"instance_id": instance_id, "item_id": item_id, "cell": [cell.x, cell.y], "size": [size.x, size.y],
		"durability": max_durability, "max_durability": max_durability,
		"origin": make_origin(run_id, floor_index), "upgrade_level": null,
	}
	var trial: Array = to_dict()["grid"]
	trial.append(candidate)
	if not _validate_grid(trial).is_empty():
		return false
	placements.append(candidate)
	return true


## D03: moves (and optionally resizes, for rotation) an item. Validated like place();
## on failure nothing changes. Durability and origin are kept.
func move(instance_id: String, cell: Vector2i, size: Vector2i) -> bool:
	var index: int = _index_of(instance_id)
	if index < 0:
		return false
	var trial: Array = to_dict()["grid"]
	trial[index]["cell"] = [cell.x, cell.y]
	trial[index]["size"] = [size.x, size.y]
	if not _validate_grid(trial).is_empty():
		return false
	placements[index]["cell"] = [cell.x, cell.y]
	placements[index]["size"] = [size.x, size.y]
	return true


## D03: takes an item out of the grid (unequips it). Returns its record, or {} if missing.
func remove(instance_id: String) -> Dictionary:
	var index: int = _index_of(instance_id)
	if index < 0:
		return {}
	var record: Dictionary = placements[index]
	placements.remove_at(index)
	return record


## D03 debug/test hook only: there is no repair system in the demo (D00 Q08).
func set_durability(instance_id: String, value: int) -> bool:
	var index: int = _index_of(instance_id)
	if index < 0 or value < 0 or value > int(placements[index]["max_durability"]):
		return false
	placements[index]["durability"] = value
	return true


## D03: re-adds a removed record unchanged (keeps durability and origin). Validated like place().
func restore_record(record: Dictionary) -> bool:
	var trial: Array = to_dict()["grid"]
	trial.append(record.duplicate(true))
	if not _validate_grid(trial).is_empty():
		return false
	placements.append(record.duplicate(true))
	return true


func has_instance(instance_id: String) -> bool:
	return _index_of(instance_id) >= 0


func get_placement(instance_id: String) -> Dictionary:
	var index: int = _index_of(instance_id)
	return placements[index].duplicate(true) if index >= 0 else {}


func _index_of(instance_id: String) -> int:
	for index: int in range(placements.size()):
		if placements[index]["instance_id"] == instance_id:
			return index
	return -1


func instance_ids() -> PackedStringArray:
	var result: PackedStringArray = []
	for placement: Dictionary in placements:
		result.append(placement["instance_id"])
	return result


func equipped_item_ids() -> PackedStringArray:
	var result: PackedStringArray = []
	for placement: Dictionary in placements:
		result.append(placement["item_id"])
	return result


## Proposed 0-durability rule: broken items stay equipped but give no stat bonus.
func is_broken(instance_id: String) -> bool:
	var index: int = _index_of(instance_id)
	return index >= 0 and int(placements[index]["durability"]) <= 0


## Equipped items whose stat bonus currently applies (D03 reads this).
func bonus_item_ids() -> PackedStringArray:
	var result: PackedStringArray = []
	for placement: Dictionary in placements:
		if int(placement["durability"]) > 0:
			result.append(placement["item_id"])
	return result


## Death rule: removes every item picked up during run_id. Returns removed instance ids.
func remove_pickups(run_id: String) -> PackedStringArray:
	var removed: PackedStringArray = []
	var kept: Array[Dictionary] = []
	for placement: Dictionary in placements:
		if placement["origin"]["run_id"] == run_id:
			removed.append(placement["instance_id"])
		else:
			kept.append(placement)
	placements = kept
	return removed


## Death rule: every remaining item loses fraction * max_durability (rounded up), floor 0.
func apply_durability_penalty(fraction: float) -> void:
	for placement: Dictionary in placements:
		var loss: int = ceili(float(placement["max_durability"]) * clampf(fraction, 0.0, 1.0))
		placement["durability"] = maxi(0, int(placement["durability"]) - loss)


func to_dict() -> Dictionary:
	var grid: Array = []
	for placement: Dictionary in placements:
		grid.append(placement.duplicate(true))
	return {"columns": COLUMNS, "rows": ROWS, "grid": grid}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, ["columns", "rows", "grid"]):
		errors.append("Inventory has missing or unexpected fields.")
		return errors
	if Envelope.as_int(value["columns"]) != COLUMNS or Envelope.as_int(value["rows"]) != ROWS:
		errors.append("Inventory must be %d x %d." % [COLUMNS, ROWS])
	if not (value["grid"] is Array):
		errors.append("Inventory grid must be a list.")
	else:
		errors.append_array(_validate_grid(value["grid"]))
	return errors


static func is_origin(value: Variant) -> bool:
	return value is Dictionary and Envelope.has_exact_keys(value, ["run_id", "floor_index"]) and value["run_id"] is String and not String(value["run_id"]).is_empty() and Envelope.as_int(value["floor_index"], 0, 1000) != null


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
		if placement["upgrade_level"] != null:
			errors.append("upgrade_level is a reserved hook and must be null in schema 1.")
		var maximum: Variant = Envelope.as_int(placement["max_durability"], 1, MAX_DURABILITY_LIMIT)
		if maximum == null or Envelope.as_int(placement["durability"], 0, int(maximum)) == null:
			errors.append("Durability must be 0..max_durability.")
		if not is_origin(placement["origin"]):
			errors.append("Item origin malformed.")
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
			"durability": int(placement["durability"]), "max_durability": int(placement["max_durability"]),
			"origin": make_origin(placement["origin"]["run_id"], int(placement["origin"]["floor_index"])),
			"upgrade_level": null,
		})
	return result
