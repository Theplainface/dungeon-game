class_name MenuRunSaveData
extends RefCounted
## Structural contract only. Each mode must also validate its own payload.
## Payloads use JSON-compatible values; encode 64-bit seeds as decimal strings.

const FORMAT_ID: String = "dungeon-game-run"
const FORMAT_VERSION: int = 1
const MODE_IDS: PackedStringArray = ["adventure", "tower", "crypt"]
const MAX_DEPTH: int = 24


static func make_envelope(mode_id: String, payload: Dictionary) -> Dictionary:
	var candidate: Dictionary = {
		"format": FORMAT_ID,
		"version": FORMAT_VERSION,
		"mode": mode_id,
		"payload": payload,
	}
	if not validate_envelope(candidate).is_empty():
		return {}
	return candidate.duplicate(true)


static func validate_envelope(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary):
		errors.append("Run save must be a dictionary.")
		return errors
	var data: Dictionary = value
	if data.size() != 4 or not data.has_all(["format", "version", "mode", "payload"]):
		errors.append("Run save has missing or unexpected envelope fields.")
	var format_id: Variant = data.get("format")
	if not (format_id is String) or format_id != FORMAT_ID:
		errors.append("Unrecognized run-save format.")
	var version: Variant = data.get("version")
	if not (version is int or version is float):
		errors.append("Run-save version must be numeric.")
	elif version != FORMAT_VERSION:
		errors.append("Unsupported run-save version.")
	var mode_id: Variant = data.get("mode")
	if not (mode_id is String):
		errors.append("Run-save mode must be a string.")
	elif not MODE_IDS.has(mode_id):
		errors.append("Unknown run-save mode.")
	var payload: Variant = data.get("payload")
	if not (payload is Dictionary):
		errors.append("Run-save payload must be a dictionary.")
	elif not _is_json_value(payload, 0):
		errors.append("Payload contains unsupported, non-finite, or excessively nested values.")
	return errors


static func _is_json_value(value: Variant, depth: int) -> bool:
	if depth > MAX_DEPTH:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return true
		TYPE_INT:
			return value >= -9007199254740991 and value <= 9007199254740991
		TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_ARRAY:
			for item: Variant in value:
				if not _is_json_value(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key: Variant in value:
				if not (key is String):
					return false
				if not _is_json_value(value[key], depth + 1):
					return false
			return true
		_:
			return false
