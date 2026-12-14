extends RefCounted

## D03 loadout: the player's 8 x 9 equipment grid plus the separate 3-slot consumable strip.
## It does not own data. It edits the D01 records it is given (TowerState.inventory /
## .consumables in the Tower, CryptRunState's in the Crypt), so mode boundaries stay where
## D01 put them: the Tower keeps its loadout across climbs; a Crypt run starts empty (D-050).
##
## Placement equips. Stats are recomputed from scratch from the grid every time they are
## read, so move/rotate/remove can never leave a stale bonus behind. Broken items
## (durability 0) stay equipped but give no bonus (D-052).
##
## Every edit returns {"ok", "reason", "message"}; on failure nothing changes.
## Shapes are rectangles (D-063): rotation swaps width and height.

const Inventory = preload("res://scripts/state/inventory_state.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Stats = preload("res://scripts/stats/derived_stats.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")

const REASONS: Dictionary = {
	&"unknown_item": "That item does not exist.",
	&"not_equipment": "Only equipment goes in the grid. Consumables go in the 3-slot strip.",
	&"not_consumable": "Only consumables go in the strip.",
	&"out_of_bounds": "It does not fit: part of it would be outside the 8 x 9 grid.",
	&"overlap": "That space is taken.",
	&"duplicate_id": "That item is already in your inventory.",
	&"not_found": "That item is not in your inventory.",
	&"aquarium_inert": "The Aquarium slot has no function in this demo.",
	&"bad_slot": "There is no such consumable slot.",
	&"slot_occupied": "That consumable slot is full.",
	&"slot_empty": "That consumable slot is empty.",
}

var registry: ContentRegistry
var inventory: RefCounted
var strip: RefCounted
var run_id: String = Inventory.STARTER_RUN_ID
var floor_index: int = 0


func setup(p_registry: ContentRegistry, p_inventory: RefCounted, p_strip: RefCounted, p_run_id: String = Inventory.STARTER_RUN_ID, p_floor_index: int = 0) -> void:
	registry = p_registry
	inventory = p_inventory
	strip = p_strip
	run_id = p_run_id
	floor_index = p_floor_index


# --- Grid edits -----------------------------------------------------------------------------

## Puts a new item in the grid (a pickup or the starter kit). origin_run_id defaults to the
## current run, which marks it as a pickup for the death rule.
func place_new(instance_id: String, item_id: String, cell: Vector2i, rotated: bool = false, origin_run_id: String = "") -> Dictionary:
	var data: EquipmentData = _equipment(item_id)
	var item_reason: StringName = _item_reason(item_id)
	if item_reason != &"":
		return _fail(item_reason)
	if inventory.has_instance(instance_id):
		return _fail(&"duplicate_id")
	var size: Vector2i = data.footprint(rotated)
	var fit: Dictionary = check_fit(size, cell)
	if not fit["ok"]:
		return fit
	var source_run: String = origin_run_id if origin_run_id != "" else run_id
	if not inventory.place(instance_id, item_id, cell, size, source_run, floor_index, data.max_durability):
		return _fail(&"overlap")
	return _ok()


## Moves an item, optionally rotating it. A failed move leaves it exactly where it was.
func move(instance_id: String, cell: Vector2i, rotated: bool) -> Dictionary:
	var placement: Dictionary = inventory.get_placement(instance_id)
	if placement.is_empty():
		return _fail(&"not_found")
	var data: EquipmentData = _equipment(placement["item_id"])
	if data == null:
		return _fail(&"unknown_item")
	var size: Vector2i = data.footprint(rotated)
	var fit: Dictionary = check_fit(size, cell, instance_id)
	if not fit["ok"]:
		return fit
	if not inventory.move(instance_id, cell, size):
		return _fail(&"overlap")
	return _ok()


## Rotates an item in place (same top-left cell).
func rotate(instance_id: String) -> Dictionary:
	var placement: Dictionary = inventory.get_placement(instance_id)
	if placement.is_empty():
		return _fail(&"not_found")
	return move(instance_id, _cell_of(placement), not is_rotated(instance_id))


## Unequips an item. The removed record (with durability and origin) is returned in "record".
func remove(instance_id: String) -> Dictionary:
	var record: Dictionary = inventory.remove(instance_id)
	if record.is_empty():
		return _fail(&"not_found")
	var result: Dictionary = _ok()
	result["record"] = record
	return result


## Re-equips a removed record at a new cell, keeping its durability and origin.
func place_record(record: Dictionary, cell: Vector2i, rotated: bool) -> Dictionary:
	var data: EquipmentData = _equipment(String(record.get("item_id", "")))
	if data == null:
		return _fail(&"unknown_item")
	if inventory.has_instance(record["instance_id"]):
		return _fail(&"duplicate_id")
	var size: Vector2i = data.footprint(rotated)
	var fit: Dictionary = check_fit(size, cell)
	if not fit["ok"]:
		return fit
	var copy: Dictionary = record.duplicate(true)
	copy["cell"] = [cell.x, cell.y]
	copy["size"] = [size.x, size.y]
	if not inventory.restore_record(copy):
		return _fail(&"overlap")
	return _ok()


## The Aquarium slot exists but accepts nothing (D00: no function in the demo).
func place_in_aquarium(_item_id: String) -> Dictionary:
	return _fail(&"aquarium_inert")


## Would a size-sized item fit with its top-left at cell? Reports the first blocking item.
func check_fit(size: Vector2i, cell: Vector2i, ignore_id: String = "") -> Dictionary:
	if cell.x < 0 or cell.y < 0 or cell.x + size.x > Inventory.COLUMNS or cell.y + size.y > Inventory.ROWS:
		return _fail(&"out_of_bounds")
	for x: int in range(cell.x, cell.x + size.x):
		for y: int in range(cell.y, cell.y + size.y):
			var occupant: String = item_at(Vector2i(x, y))
			if occupant != "" and occupant != ignore_id:
				var result: Dictionary = _fail(&"overlap")
				result["blocked_by"] = occupant
				result["message"] = "That space is taken by %s." % display_name_of(occupant)
				return result
	return _ok()


func item_at(cell: Vector2i) -> String:
	for placement: Dictionary in inventory.placements:
		var origin: Vector2i = _cell_of(placement)
		var size: Vector2i = _size_of(placement)
		if cell.x >= origin.x and cell.y >= origin.y and cell.x < origin.x + size.x and cell.y < origin.y + size.y:
			return placement["instance_id"]
	return ""


func is_rotated(instance_id: String) -> bool:
	var placement: Dictionary = inventory.get_placement(instance_id)
	if placement.is_empty():
		return false
	var data: EquipmentData = _equipment(placement["item_id"])
	return data != null and data.size.x != data.size.y and _size_of(placement) == data.footprint(true)


# --- Strip edits ----------------------------------------------------------------------------

func add_consumable(slot: int, instance_id: String, item_id: String, origin_run_id: String = "") -> Dictionary:
	if slot < 0 or slot >= Strip.SLOT_COUNT:
		return _fail(&"bad_slot")
	if not Catalog.has_item(item_id):
		return _fail(&"not_consumable" if _equipment(item_id) != null else &"unknown_item")
	if strip.slots[slot] != null:
		return _fail(&"slot_occupied")
	var source_run: String = origin_run_id if origin_run_id != "" else run_id
	if not strip.set_slot(slot, instance_id, item_id, source_run, floor_index):
		return _fail(&"duplicate_id")
	return _ok()


## Swaps two strip slots (either may be empty).
func move_consumable(from_slot: int, to_slot: int) -> Dictionary:
	if from_slot < 0 or from_slot >= Strip.SLOT_COUNT or to_slot < 0 or to_slot >= Strip.SLOT_COUNT:
		return _fail(&"bad_slot")
	if strip.slots[from_slot] == null:
		return _fail(&"slot_empty")
	var moving: Variant = strip.slots[from_slot]
	strip.slots[from_slot] = strip.slots[to_slot]
	strip.slots[to_slot] = moving
	return _ok()


# --- Stats ----------------------------------------------------------------------------------

## {endurance, agility, luck} -> {"base", "bonus", "total"}. Only items with durability > 0 count.
func attributes() -> Dictionary:
	var result: Dictionary = {}
	for attribute: StringName in Stats.ATTRIBUTES:
		result[attribute] = {"base": int(Stats.BASE_ATTRIBUTES[attribute]), "bonus": 0, "total": 0}
	for item_id: String in inventory.bonus_item_ids():
		var data: EquipmentData = _equipment(item_id)
		if data == null:
			continue
		for attribute: Variant in data.attribute_bonuses:
			var key: StringName = StringName(attribute)
			if result.has(key):
				result[key]["bonus"] += int(data.attribute_bonuses[attribute])
	for attribute: StringName in result:
		result[attribute]["total"] = result[attribute]["base"] + result[attribute]["bonus"]
	return result


func attribute_totals() -> Dictionary:
	var totals: Dictionary = {}
	var view: Dictionary = attributes()
	for attribute: StringName in view:
		totals[attribute] = view[attribute]["total"]
	return totals


func derived() -> Dictionary:
	return Stats.derive(attribute_totals())


## Display rows for the stats panel, formulas flagged as placeholders.
func stat_rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var view: Dictionary = attributes()
	for attribute: StringName in Stats.ATTRIBUTES:
		rows.append({"id": attribute, "name": Stats.ATTRIBUTE_NAMES[attribute], "kind": "attribute", "base": view[attribute]["base"], "bonus": view[attribute]["bonus"], "total": view[attribute]["total"]})
	var values: Dictionary = derived()
	for stat: StringName in Stats.DERIVED:
		var info: Dictionary = Stats.DERIVED_INFO[stat]
		rows.append({"id": stat, "name": info["name"], "kind": "derived", "total": values[stat], "formula": info["formula"], "placeholder": true, "in_combat": info["in_combat"]})
	return rows


## Narrow combat interface: a fresh CombatantState built only from derived stats.
func make_combatant() -> CombatantState:
	return Stats.make_player(registry, attribute_totals())


# --- Tooltips as data -----------------------------------------------------------------------

func tooltip(instance_id: String) -> Dictionary:
	var placement: Dictionary = inventory.get_placement(instance_id)
	if placement.is_empty():
		return {}
	var data: EquipmentData = _equipment(placement["item_id"])
	var broken: bool = int(placement["durability"]) <= 0
	var bonuses: Array[Dictionary] = []
	if data != null:
		for attribute: StringName in Stats.ATTRIBUTES:
			if data.attribute_bonuses.has(attribute):
				bonuses.append({"attribute": attribute, "name": Stats.ATTRIBUTE_NAMES[attribute], "amount": int(data.attribute_bonuses[attribute])})
	var origin_run: String = placement["origin"]["run_id"]
	return {
		"instance_id": instance_id,
		"item_id": placement["item_id"],
		"title": display_name_of(instance_id),
		"kind": "equipment",
		"description": data.description if data != null else "",
		"size": _size_of(placement),
		"rotated": is_rotated(instance_id),
		"bonuses": bonuses,
		"bonus_active": not broken,
		"durability": int(placement["durability"]),
		"max_durability": int(placement["max_durability"]),
		"status": "Broken: no bonus until repaired (repairs come after the demo)." if broken else "Equipped",
		"origin": "starter kit" if origin_run == Inventory.STARTER_RUN_ID else ("picked up this run" if origin_run == run_id else "brought in from an earlier run"),
		"placeholder": true,
	}


func strip_tooltip(slot: int) -> Dictionary:
	if slot < 0 or slot >= Strip.SLOT_COUNT or strip.slots[slot] == null:
		return {}
	var item_id: String = strip.slots[slot]["item_id"]
	var entry: Dictionary = Catalog.ENTRIES.get(item_id, {})
	return {
		"slot": slot,
		"item_id": item_id,
		"title": Catalog.display_name(item_id),
		"kind": "consumable",
		"effect": "%s %.0f" % [entry.get("kind", "?"), float(entry.get("amount", 0.0))] if not entry.is_empty() else "no combat effect",
		"use": "Use from the Item action in combat. It is gone after one use.",
		"placeholder": true,
	}


func aquarium_tooltip() -> Dictionary:
	return {"title": "Aquarium", "kind": "aquarium", "status": REASONS[&"aquarium_inert"], "placeholder": true}


func display_name_of(instance_id: String) -> String:
	var placement: Dictionary = inventory.get_placement(instance_id)
	if placement.is_empty():
		return instance_id
	var data: EquipmentData = _equipment(placement["item_id"])
	return data.display_name if data != null else String(placement["item_id"])


static func reason_message(reason: StringName) -> String:
	return REASONS.get(reason, "")


# --- Internals ------------------------------------------------------------------------------

func _equipment(item_id: String) -> EquipmentData:
	if registry == null or item_id == "":
		return null
	return registry.get_item(StringName(item_id)) as EquipmentData


func _item_reason(item_id: String) -> StringName:
	if _equipment(item_id) != null:
		return &""
	if Catalog.has_item(item_id):
		return &"not_equipment"
	return &"unknown_item"


func _cell_of(placement: Dictionary) -> Vector2i:
	return Vector2i(int(placement["cell"][0]), int(placement["cell"][1]))


func _size_of(placement: Dictionary) -> Vector2i:
	return Vector2i(int(placement["size"][0]), int(placement["size"][1]))


func _ok() -> Dictionary:
	return {"ok": true, "reason": &"", "message": ""}


func _fail(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason, "message": REASONS.get(reason, String(reason))}
