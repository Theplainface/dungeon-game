extends RefCounted
## D01 save envelope shared by every persistent record except settings.cfg.
## Envelope: {"format", "schema", "kind", "revision", "payload"}.
## Payload validation belongs to each record class; this file checks the wrapper only.
## JSON numbers come back as floats, so use as_int() when reading integers.

const FORMAT_ID: String = "resolut-save"
const SCHEMA_VERSION: int = 1
const KINDS: PackedStringArray = ["profile", "tower", "tower_checkpoint", "tower_recovery", "crypt_run"]
const MAX_DEPTH: int = 24
const MAX_SAFE_INT: int = 9007199254740991


static func make(kind: String, revision: int, payload: Dictionary) -> Dictionary:
	return {
		"format": FORMAT_ID,
		"schema": SCHEMA_VERSION,
		"kind": kind,
		"revision": revision,
		"payload": payload.duplicate(true),
	}


## Returns {"ok": bool, "code": String, "error": String}.
## Codes: ok, not_envelope, wrong_format, unknown_kind, wrong_kind, newer_schema,
## older_schema, bad_revision, bad_payload.
static func check(value: Variant, expected_kind: String = "") -> Dictionary:
	if not (value is Dictionary):
		return _bad("not_envelope", "Save is not a JSON object.")
	var data: Dictionary = value
	if data.size() != 5 or not data.has_all(["format", "schema", "kind", "revision", "payload"]):
		return _bad("not_envelope", "Save has missing or unexpected envelope fields.")
	if not (data["format"] is String) or data["format"] != FORMAT_ID:
		return _bad("wrong_format", "Unrecognized save format.")
	var schema: Variant = as_int(data["schema"])
	if schema == null:
		return _bad("not_envelope", "Schema version must be an integer.")
	if int(schema) > SCHEMA_VERSION:
		return _bad("newer_schema", "Save was written by a newer version of the game (schema %d)." % int(schema))
	if int(schema) < SCHEMA_VERSION:
		# No migrations exist yet. D08 adds a migration table here (schema N -> N+1).
		return _bad("older_schema", "Save uses an older schema (%d) with no migration." % int(schema))
	if not (data["kind"] is String) or not KINDS.has(data["kind"]):
		return _bad("unknown_kind", "Unknown save kind.")
	if expected_kind != "" and data["kind"] != expected_kind:
		return _bad("wrong_kind", "Expected a %s save." % expected_kind)
	var revision: Variant = as_int(data["revision"])
	if revision == null or int(revision) < 1:
		return _bad("bad_revision", "Revision must be a positive integer.")
	if not (data["payload"] is Dictionary) or not is_json_value(data["payload"]):
		return _bad("bad_payload", "Payload is not a valid JSON object.")
	return {"ok": true, "code": "ok", "error": ""}


static func _bad(code: String, message: String) -> Dictionary:
	return {"ok": false, "code": code, "error": message}


## Integral JSON number -> int, otherwise null.
static func as_int(value: Variant, min_value: int = -MAX_SAFE_INT, max_value: int = MAX_SAFE_INT) -> Variant:
	var result: int
	if value is int:
		result = value
	elif value is float:
		if not is_finite(value) or value != floorf(value) or absf(value) > float(MAX_SAFE_INT):
			return null
		result = int(value)
	else:
		return null
	if result < min_value or result > max_value:
		return null
	return result


static func is_string_array(value: Variant, allow_empty_strings: bool = false) -> bool:
	if not (value is Array):
		return false
	for item: Variant in value:
		if not (item is String) or (not allow_empty_strings and String(item).is_empty()):
			return false
	return true


static func is_cell(value: Variant, width: int, height: int) -> bool:
	if not (value is Array) or value.size() != 2:
		return false
	return as_int(value[0], 0, width - 1) != null and as_int(value[1], 0, height - 1) != null


## Seeds are stored as decimal strings so 64-bit values survive JSON.
static func is_seed(value: Variant) -> bool:
	return value is String and String(value).is_valid_int()


static func has_exact_keys(data: Dictionary, keys: Array) -> bool:
	return data.size() == keys.size() and data.has_all(keys)


static func is_json_value(value: Variant, depth: int = 0) -> bool:
	if depth > MAX_DEPTH:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return true
		TYPE_INT:
			return value >= -MAX_SAFE_INT and value <= MAX_SAFE_INT
		TYPE_FLOAT:
			return is_finite(float(value))
		TYPE_ARRAY:
			for item: Variant in value:
				if not is_json_value(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			for key: Variant in value:
				if not (key is String) or not is_json_value(value[key], depth + 1):
					return false
			return true
		_:
			return false
