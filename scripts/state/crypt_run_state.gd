extends RefCounted
## D01 Crypt active-run snapshot. Saved at every room entry and on Save and quit;
## resuming restores this exact run. The run's card/relic collection is frozen at
## entry from the profile and never written back: Crypt grants nothing permanent.
## Death, abandon or victory mark the run "ended" (the file is kept, not deleted).

const Envelope = preload("res://scripts/state/state_envelope.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const Tower = preload("res://scripts/state/tower_state.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const FLOOR_COUNT: int = 10
const GENERATION_VERSION: int = 1
const STATUSES: PackedStringArray = ["active", "ended"]
const KEYS: Array = ["run_seed", "generation_version", "status", "floor_index", "room_id", "route", "entry_collection", "player", "inventory", "consumables"]

var run_seed: String = "0"
var generation_version: int = GENERATION_VERSION
var status: String = "active"
var floor_index: int = 1
var room_id: String = "entrance"
## One entry per fork choice: {"floor_index": int, "choice_index": int}.
var route: Array[Dictionary] = []
var entry_collection: Dictionary = {"cards": [], "relics": []}
var hp: int = 60
var max_hp: int = 60
var inventory: RefCounted = Inventory.new()
var consumables: RefCounted = Strip.new()


## Fresh run: inventory and consumable strip start empty (confirmed by Josh); only
## the profile's cards/relics carry in. Nothing from the Tower inventory comes along.
static func new_run(seed_text: String, profile: RefCounted, starting_max_hp: int = 60) -> RefCounted:
	var state = load("res://scripts/state/crypt_run_state.gd").new()
	state.run_seed = seed_text
	state.entry_collection = profile.collection_snapshot()
	state.max_hp = starting_max_hp
	state.hp = starting_max_hp
	return state


## Floor identity = run_seed + floor_index (+ route choices so far, which the D06
## generator folds in to pick the next fork).
func floor_identity() -> Dictionary:
	return {"run_seed": run_seed, "floor_index": floor_index, "generation_version": generation_version, "route_length": route.size()}


func current_run_id() -> String:
	return "crypt:%s" % run_seed


func pick_up_item(instance_id: String, item_id: String, cell: Vector2i, size: Vector2i = Vector2i.ONE) -> bool:
	if consumables.instance_ids().has(instance_id):
		return false
	return inventory.place(instance_id, item_id, cell, size, current_run_id(), floor_index)


func pick_up_consumable(slot: int, instance_id: String, item_id: String) -> bool:
	if inventory.has_instance(instance_id):
		return false
	return consumables.set_slot(slot, instance_id, item_id, current_run_id(), floor_index)


func choose_fork(choice_index: int) -> void:
	route.append({"floor_index": floor_index, "choice_index": choice_index})


func end_run() -> void:
	status = "ended"


func is_resumable() -> bool:
	return status == "active"


func to_dict() -> Dictionary:
	return {
		"run_seed": run_seed,
		"generation_version": generation_version,
		"status": status,
		"floor_index": floor_index,
		"room_id": room_id,
		"route": route.duplicate(true),
		"entry_collection": entry_collection.duplicate(true),
		"player": {"hp": hp, "max_hp": max_hp},
		"inventory": inventory.to_dict(),
		"consumables": consumables.to_dict(),
	}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, KEYS):
		errors.append("Crypt run has missing or unexpected fields.")
		return errors
	if not Envelope.is_seed(value["run_seed"]):
		errors.append("Crypt seed must be a decimal string.")
	if Envelope.as_int(value["generation_version"]) != GENERATION_VERSION:
		errors.append("Crypt generation version is incompatible.")
	if not (value["status"] is String) or not STATUSES.has(value["status"]):
		errors.append("Crypt run status invalid.")
	if Envelope.as_int(value["floor_index"], 1, FLOOR_COUNT) == null:
		errors.append("Crypt floor index out of range.")
	if not (value["room_id"] is String) or String(value["room_id"]).is_empty():
		errors.append("Crypt room id invalid.")
	if not (value["route"] is Array):
		errors.append("Crypt route must be a list.")
	else:
		for step: Variant in value["route"]:
			if not (step is Dictionary) or not Envelope.has_exact_keys(step, ["floor_index", "choice_index"]) or Envelope.as_int(step["floor_index"], 1, FLOOR_COUNT) == null or Envelope.as_int(step["choice_index"], 0, 15) == null:
				errors.append("Crypt route step malformed.")
				break
	var collection: Variant = value["entry_collection"]
	if not (collection is Dictionary) or not Envelope.has_exact_keys(collection, ["cards", "relics"]) or not Envelope.is_string_array(collection["cards"]) or not Envelope.is_string_array(collection["relics"]):
		errors.append("Crypt entry collection malformed.")
	errors.append_array(Tower.validate_player(value["player"]))
	errors.append_array(Inventory.validate(value["inventory"]))
	errors.append_array(Strip.validate(value["consumables"]))
	errors.append_array(Tower.validate_unique_instances(value["inventory"], value["consumables"]))
	return errors


static func from_dict(value: Variant) -> RefCounted:
	if not validate(value).is_empty():
		return null
	var state = load("res://scripts/state/crypt_run_state.gd").new()
	state.run_seed = value["run_seed"]
	state.generation_version = int(value["generation_version"])
	state.status = value["status"]
	state.floor_index = int(value["floor_index"])
	state.room_id = value["room_id"]
	for step: Dictionary in value["route"]:
		state.route.append({"floor_index": int(step["floor_index"]), "choice_index": int(step["choice_index"])})
	state.entry_collection = {"cards": value["entry_collection"]["cards"].duplicate(), "relics": value["entry_collection"]["relics"].duplicate()}
	state.hp = int(value["player"]["hp"])
	state.max_hp = int(value["player"]["max_hp"])
	state.inventory = Inventory.from_dict(value["inventory"])
	state.consumables = Strip.from_dict(value["consumables"])
	return state
