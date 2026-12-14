extends RefCounted
## D01 continuing Tower state (Turris Deorum). Owned by the Tower save adapter.
## Floor identity = tower_seed + floor_index + shuffle_epoch -> layout_seed.
## All 10 floor identities exist from the start so a map fragment can never reveal
## geometry that a later roll would change without a shuffle.
##
## Shuffle (clean exit, death, abandon; Q04a): floors above checkpoint_floor get new
## layout seeds and lose reveal/clear progress; player returns to the checkpoint
## (home base when checkpoint_floor == 0); HP resets to full.
## Item loss depends on the end reason (END_RULES, D-052): death drops every item
## picked up during the current run and costs entry items durability; quit keeps all.
## Profile (cards/relics) lives in profile.json and is never touched by any end path.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const FLOOR_COUNT: int = 10
const BOSS_FLOOR: int = 10
const GENERATION_VERSION: int = 1
const HOME_ROOM: String = "home_base"
const TELEPORTER_ROOM: String = "teleporter"
const END_REASONS: PackedStringArray = ["quit", "death", "abandon"]
## Durability lost by every kept item on death, as a fraction of its max.
## Placeholder 50%: balance TBD (D-052).
const DEATH_DURABILITY_PENALTY_FRACTION: float = 0.5
## Josh-directed for death. Abandon = death and quit = keep all are proposed defaults.
const END_RULES: Dictionary = {
	"death": {"drop_run_pickups": true, "durability_penalty": true},
	"abandon": {"drop_run_pickups": true, "durability_penalty": true},
	"quit": {"drop_run_pickups": false, "durability_penalty": false},
}
const KEYS: Array = ["tower_seed", "commit", "generation_version", "shuffle_epoch", "checkpoint_floor", "boss_defeated", "location", "floors", "player", "inventory", "consumables"]

var tower_seed: String = "0"
## Incremented by the coordinator on every tower.json write (new run, checkpoint,
## clean end, restore). A recovery snapshot is current only if its tower_seed and
## commit equal tower.json's; anything older is stale and never offered.
var commit: int = 0
var generation_version: int = GENERATION_VERSION
var shuffle_epoch: int = 0
var checkpoint_floor: int = 0
var boss_defeated: bool = false
var location: Dictionary = {"floor_index": 0, "room_id": HOME_ROOM, "cell": [0, 0], "facing": 0}
var floors: Array[Dictionary] = []
var hp: int = 60
var max_hp: int = 60
var inventory: RefCounted = Inventory.new()
var consumables: RefCounted = Strip.new()


static func new_run(seed_text: String, starting_max_hp: int = 60) -> RefCounted:
	var state = load("res://scripts/state/tower_state.gd").new()
	state.tower_seed = seed_text
	state.max_hp = starting_max_hp
	state.hp = starting_max_hp
	for index: int in range(1, FLOOR_COUNT + 1):
		state.floors.append(_fresh_floor(seed_text, 0, index))
	return state


static func derive_layout_seed(seed_text: String, epoch: int, floor_index: int) -> String:
	return str(("%s|%d|%d" % [seed_text, epoch, floor_index]).hash())


static func _fresh_floor(seed_text: String, epoch: int, floor_index: int) -> Dictionary:
	return {"floor_index": floor_index, "layout_seed": derive_layout_seed(seed_text, epoch, floor_index), "revealed_rooms": [], "cleared_encounters": []}


## The current climb. Changes at every shuffle, so items picked up before the last
## clean end count as "entered with" items from then on.
func current_run_id() -> String:
	return "tower:%s:%d" % [tower_seed, shuffle_epoch]


func pick_up_item(instance_id: String, item_id: String, cell: Vector2i, size: Vector2i = Vector2i.ONE, max_durability: int = Inventory.DEFAULT_MAX_DURABILITY) -> bool:
	if consumables.instance_ids().has(instance_id):
		return false
	return inventory.place(instance_id, item_id, cell, size, current_run_id(), int(location["floor_index"]), max_durability)


func pick_up_consumable(slot: int, instance_id: String, item_id: String) -> bool:
	if inventory.has_instance(instance_id):
		return false
	return consumables.set_slot(slot, instance_id, item_id, current_run_id(), int(location["floor_index"]))


func floor_identity(floor_index: int) -> Dictionary:
	var entry: Dictionary = floors[floor_index - 1]
	return {"tower_seed": tower_seed, "floor_index": floor_index, "shuffle_epoch": shuffle_epoch, "layout_seed": entry["layout_seed"], "generation_version": generation_version}


func enter_room(floor_index: int, room_id: String, cell: Vector2i, facing: int) -> void:
	location = {"floor_index": floor_index, "room_id": room_id, "cell": [cell.x, cell.y], "facing": facing}
	if floor_index >= 1:
		var revealed: Array = floors[floor_index - 1]["revealed_rooms"]
		if not revealed.has(room_id):
			revealed.append(room_id)


func clear_encounter(floor_index: int, encounter_id: String) -> void:
	var cleared: Array = floors[floor_index - 1]["cleared_encounters"]
	if not cleared.has(encounter_id):
		cleared.append(encounter_id)


func defeat_boss() -> void:
	boss_defeated = true


## Post-boss teleporter: becomes the checkpoint. Floors at or below it never reshuffle.
func activate_teleporter() -> bool:
	if not boss_defeated:
		return false
	checkpoint_floor = BOSS_FLOOR
	location = {"floor_index": BOSS_FLOOR, "room_id": TELEPORTER_ROOM, "cell": [0, 0], "facing": 0}
	return true


func shuffle() -> void:
	shuffle_epoch += 1
	for index: int in range(checkpoint_floor + 1, FLOOR_COUNT + 1):
		floors[index - 1] = _fresh_floor(tower_seed, shuffle_epoch, index)
	if checkpoint_floor == 0:
		location = {"floor_index": 0, "room_id": HOME_ROOM, "cell": [0, 0], "facing": 0}
	else:
		location = {"floor_index": checkpoint_floor, "room_id": TELEPORTER_ROOM, "cell": [0, 0], "facing": 0}
	hp = max_hp


## Clean-exit / death / abandon path. Caller bumps commit and writes tower.json in
## one atomic write. That write is the commit point: every recovery snapshot taken
## before it no longer matches and is never offered.
func end_session(reason: String) -> bool:
	if not END_REASONS.has(reason):
		return false
	var rule: Dictionary = END_RULES[reason]
	if rule["drop_run_pickups"]:
		inventory.remove_pickups(current_run_id())
		consumables.remove_pickups(current_run_id())
	if rule["durability_penalty"]:
		inventory.apply_durability_penalty(DEATH_DURABILITY_PENALTY_FRACTION)
	shuffle()
	return true


## A recovery snapshot belongs to the current tower.json only if seed and commit match.
func matches_commit(other: RefCounted) -> bool:
	return other != null and other.tower_seed == tower_seed and other.commit == commit


func to_dict() -> Dictionary:
	return {
		"tower_seed": tower_seed,
		"commit": commit,
		"generation_version": generation_version,
		"shuffle_epoch": shuffle_epoch,
		"checkpoint_floor": checkpoint_floor,
		"boss_defeated": boss_defeated,
		"location": location.duplicate(true),
		"floors": floors.duplicate(true),
		"player": {"hp": hp, "max_hp": max_hp},
		"inventory": inventory.to_dict(),
		"consumables": consumables.to_dict(),
	}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, KEYS):
		errors.append("Tower state has missing or unexpected fields.")
		return errors
	if not Envelope.is_seed(value["tower_seed"]):
		errors.append("Tower seed must be a decimal string.")
	if Envelope.as_int(value["commit"], 0) == null:
		errors.append("Tower commit invalid.")
	if Envelope.as_int(value["generation_version"]) != GENERATION_VERSION:
		errors.append("Tower generation version is incompatible.")
	if Envelope.as_int(value["shuffle_epoch"], 0) == null:
		errors.append("Shuffle epoch invalid.")
	if Envelope.as_int(value["checkpoint_floor"], 0, FLOOR_COUNT) == null:
		errors.append("Checkpoint floor invalid.")
	if not (value["boss_defeated"] is bool):
		errors.append("Tower flags malformed.")
	errors.append_array(_validate_location(value["location"]))
	var floor_list: Variant = value["floors"]
	if not (floor_list is Array) or floor_list.size() != FLOOR_COUNT:
		errors.append("Tower must list exactly %d floors." % FLOOR_COUNT)
	else:
		for index: int in range(FLOOR_COUNT):
			var entry: Variant = floor_list[index]
			if not (entry is Dictionary) or not Envelope.has_exact_keys(entry, ["floor_index", "layout_seed", "revealed_rooms", "cleared_encounters"]) or Envelope.as_int(entry["floor_index"]) != index + 1 or not Envelope.is_seed(entry["layout_seed"]) or not Envelope.is_string_array(entry["revealed_rooms"]) or not Envelope.is_string_array(entry["cleared_encounters"]):
				errors.append("Floor %d identity malformed." % (index + 1))
	errors.append_array(validate_player(value["player"]))
	errors.append_array(Inventory.validate(value["inventory"]))
	errors.append_array(Strip.validate(value["consumables"]))
	errors.append_array(validate_unique_instances(value["inventory"], value["consumables"]))
	return errors


## Grid and strip are separate records but share one instance-id space.
static func validate_unique_instances(grid_value: Variant, strip_value: Variant) -> PackedStringArray:
	if not Inventory.validate(grid_value).is_empty() or not Strip.validate(strip_value).is_empty():
		return PackedStringArray()
	var ids: Dictionary = {}
	for placement: Dictionary in grid_value["grid"]:
		ids[placement["instance_id"]] = true
	for slot: Variant in strip_value["slots"]:
		if slot != null and ids.has(slot["instance_id"]):
			return PackedStringArray(["Item instance id used in both grid and consumable strip."])
	return PackedStringArray()


static func validate_player(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, ["hp", "max_hp"]):
		errors.append("Player state malformed.")
		return errors
	var maximum: Variant = Envelope.as_int(value["max_hp"], 1, 9999)
	if maximum == null or Envelope.as_int(value["hp"], 0, int(maximum)) == null:
		errors.append("Player HP out of range.")
	return errors


static func _validate_location(value: Variant) -> PackedStringArray:
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, ["floor_index", "room_id", "cell", "facing"]):
		return PackedStringArray(["Location malformed."])
	if Envelope.as_int(value["floor_index"], 0, FLOOR_COUNT) == null or not (value["room_id"] is String) or String(value["room_id"]).is_empty() or not Envelope.is_cell(value["cell"], 1024, 1024) or Envelope.as_int(value["facing"], 0, 3) == null:
		return PackedStringArray(["Location fields invalid."])
	return PackedStringArray()


static func from_dict(value: Variant) -> RefCounted:
	if not validate(value).is_empty():
		return null
	var state = load("res://scripts/state/tower_state.gd").new()
	state.tower_seed = value["tower_seed"]
	state.commit = int(value["commit"])
	state.generation_version = int(value["generation_version"])
	state.shuffle_epoch = int(value["shuffle_epoch"])
	state.checkpoint_floor = int(value["checkpoint_floor"])
	state.boss_defeated = value["boss_defeated"]
	var loc: Dictionary = value["location"]
	state.location = {"floor_index": int(loc["floor_index"]), "room_id": loc["room_id"], "cell": [int(loc["cell"][0]), int(loc["cell"][1])], "facing": int(loc["facing"])}
	for entry: Dictionary in value["floors"]:
		state.floors.append({"floor_index": int(entry["floor_index"]), "layout_seed": entry["layout_seed"], "revealed_rooms": entry["revealed_rooms"].duplicate(), "cleared_encounters": entry["cleared_encounters"].duplicate()})
	state.hp = int(value["player"]["hp"])
	state.max_hp = int(value["player"]["max_hp"])
	state.inventory = Inventory.from_dict(value["inventory"])
	state.consumables = Strip.from_dict(value["consumables"])
	return state
