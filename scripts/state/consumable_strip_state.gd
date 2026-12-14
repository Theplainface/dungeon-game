extends RefCounted
## D01 consumable strip: exactly 3 one-item slots, separate from the 8 x 9 inventory
## (Josh, D-053). Shown as a HUD strip at the bottom-left of the screen (D03 data,
## D07 presentation). A consumable is used from the Item wheel action and removed
## after one use (Q06a). Consumables have no durability.
##
## Slot: null or {"instance_id", "item_id", "origin": {"run_id", "floor_index"}}.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const SLOT_COUNT: int = 3
const HUD_ANCHOR: String = "bottom_left"

var slots: Array = [null, null, null]


func set_slot(slot: int, instance_id: String, item_id: String, run_id: String = Inventory.STARTER_RUN_ID, floor_index: int = 0) -> bool:
	if slot < 0 or slot >= SLOT_COUNT or slots[slot] != null or instance_id.is_empty() or item_id.is_empty() or run_id.is_empty():
		return false
	if instance_ids().has(instance_id):
		return false
	slots[slot] = {"instance_id": instance_id, "item_id": item_id, "origin": Inventory.make_origin(run_id, floor_index)}
	return true


## Item wheel action: returns the consumed item id and empties the slot, or "".
func use(slot: int) -> String:
	if slot < 0 or slot >= SLOT_COUNT or slots[slot] == null:
		return ""
	var item_id: String = slots[slot]["item_id"]
	slots[slot] = null
	return item_id


## Death rule: empties every slot filled during run_id. Returns removed instance ids.
func remove_pickups(run_id: String) -> PackedStringArray:
	var removed: PackedStringArray = []
	for index: int in range(SLOT_COUNT):
		if slots[index] != null and slots[index]["origin"]["run_id"] == run_id:
			removed.append(slots[index]["instance_id"])
			slots[index] = null
	return removed


func instance_ids() -> PackedStringArray:
	var result: PackedStringArray = []
	for slot: Variant in slots:
		if slot != null:
			result.append(slot["instance_id"])
	return result


func to_dict() -> Dictionary:
	return {"slots": slots.duplicate(true)}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, ["slots"]) or not (value["slots"] is Array) or value["slots"].size() != SLOT_COUNT:
		errors.append("Consumable strip needs exactly %d slots." % SLOT_COUNT)
		return errors
	var ids: Dictionary = {}
	for slot: Variant in value["slots"]:
		if slot == null:
			continue
		if not (slot is Dictionary) or not Envelope.has_exact_keys(slot, ["instance_id", "item_id", "origin"]) or not (slot["instance_id"] is String) or not (slot["item_id"] is String) or String(slot["instance_id"]).is_empty() or String(slot["item_id"]).is_empty() or not Inventory.is_origin(slot["origin"]):
			errors.append("Consumable slot is malformed.")
		elif ids.has(slot["instance_id"]):
			errors.append("Duplicate consumable instance id.")
		else:
			ids[slot["instance_id"]] = true
	return errors


static func from_dict(value: Variant) -> RefCounted:
	if not validate(value).is_empty():
		return null
	var result = load("res://scripts/state/consumable_strip_state.gd").new()
	for index: int in range(SLOT_COUNT):
		var slot: Variant = value["slots"][index]
		result.slots[index] = null if slot == null else {"instance_id": slot["instance_id"], "item_id": slot["item_id"], "origin": Inventory.make_origin(slot["origin"]["run_id"], int(slot["origin"]["floor_index"]))}
	return result
