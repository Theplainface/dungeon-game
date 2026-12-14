extends RefCounted
## D01 profile record: what the player permanently owns. Survives shuffles, deaths,
## new runs and Crypt runs. Cards and relics are granted only by Tower (D00).
## "reserved" holds null-only hooks for the deferred economy/upgrades/repairs.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const KEYS: Array = ["owned_cards", "owned_relics", "unlocks", "reserved"]
const UNLOCK_KEYS: Array = ["adventure"]
const RESERVED_KEYS: Array = ["economy", "upgrades", "repairs"]
const GRANTING_MODE: String = "tower"

var owned_cards: PackedStringArray = []
var owned_relics: PackedStringArray = []
var unlocks: Dictionary = {"adventure": false}


## Returns false (and changes nothing) unless the source mode is Tower.
func grant_card(card_id: String, source_mode: String) -> bool:
	if source_mode != GRANTING_MODE or card_id.is_empty():
		return false
	if not owned_cards.has(card_id):
		owned_cards.append(card_id)
	return true


func grant_relic(relic_id: String, source_mode: String) -> bool:
	if source_mode != GRANTING_MODE or relic_id.is_empty():
		return false
	if not owned_relics.has(relic_id):
		owned_relics.append(relic_id)
	return true


## Frozen copy handed to a new Crypt run at entry.
func collection_snapshot() -> Dictionary:
	return {"cards": Array(owned_cards), "relics": Array(owned_relics)}


func to_dict() -> Dictionary:
	return {
		"owned_cards": Array(owned_cards),
		"owned_relics": Array(owned_relics),
		"unlocks": unlocks.duplicate(),
		"reserved": {"economy": null, "upgrades": null, "repairs": null},
	}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, KEYS):
		errors.append("Profile has missing or unexpected fields.")
		return errors
	if not Envelope.is_string_array(value["owned_cards"]) or not Envelope.is_string_array(value["owned_relics"]):
		errors.append("Owned cards/relics must be lists of ids.")
	var unlock_data: Variant = value["unlocks"]
	if not (unlock_data is Dictionary) or not Envelope.has_exact_keys(unlock_data, UNLOCK_KEYS):
		errors.append("Profile unlocks malformed.")
	else:
		for key: String in UNLOCK_KEYS:
			if not (unlock_data[key] is bool):
				errors.append("Unlock flags must be booleans.")
	var reserved: Variant = value["reserved"]
	if not (reserved is Dictionary) or not Envelope.has_exact_keys(reserved, RESERVED_KEYS):
		errors.append("Profile reserved hooks malformed.")
	else:
		for key: String in RESERVED_KEYS:
			if reserved[key] != null:
				errors.append("Reserved hooks must be null in schema 1.")
	return errors


static func from_dict(value: Variant) -> RefCounted:
	if not validate(value).is_empty():
		return null
	var result = load("res://scripts/state/profile_state.gd").new()
	result.owned_cards = PackedStringArray(value["owned_cards"])
	result.owned_relics = PackedStringArray(value["owned_relics"])
	result.unlocks = {"adventure": bool(value["unlocks"]["adventure"])}
	return result
