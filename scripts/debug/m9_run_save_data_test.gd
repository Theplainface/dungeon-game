extends SceneTree

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	for mode_id: String in MenuRunSaveData.MODE_IDS:
		var payload: Dictionary = {"seed": "9223372036854775807", "cell": [2, 3], "active": true}
		var envelope: Dictionary = MenuRunSaveData.make_envelope(mode_id, payload)
		_check(MenuRunSaveData.validate_envelope(envelope).is_empty(), mode_id + " valid envelope")
		var decoded: Variant = JSON.parse_string(JSON.stringify(envelope))
		_check(MenuRunSaveData.validate_envelope(decoded).is_empty(), mode_id + " JSON round trip")
		_check(decoded["payload"]["seed"] == payload["seed"], mode_id + " exact seed string")
		payload["cell"][0] = 99
		_check(envelope["payload"]["cell"][0] == 2, mode_id + " nested copy isolation")
	var valid: Dictionary = MenuRunSaveData.make_envelope("adventure", {})
	for invalid: Variant in [null, [], "save", 1, true]:
		_reject(invalid, "non-dictionary root")
	for field: String in ["format", "version", "mode", "payload"]:
		var missing: Dictionary = valid.duplicate(true)
		missing.erase(field)
		_reject(missing, "missing " + field)
	var extra: Dictionary = valid.duplicate(true)
	extra["unexpected"] = true
	_reject(extra, "extra envelope field")
	for version: Variant in [null, true, "1", 0, 2, 1.5, NAN, INF]:
		var candidate: Dictionary = valid.duplicate(true)
		candidate["version"] = version
		_reject(candidate, "invalid version")
	for mode_id: Variant in [null, 0, true, "unknown"]:
		var candidate: Dictionary = valid.duplicate(true)
		candidate["mode"] = mode_id
		_reject(candidate, "invalid mode")
	for payload: Variant in [null, [], "payload", {"value": NAN}, {"value": INF}, {"value": Vector2i.ONE}, {1: "bad key"}, {"seed": 9223372036854775807}]:
		var candidate: Dictionary = valid.duplicate(true)
		candidate["payload"] = payload
		_reject(candidate, "invalid payload")
	var nested: Dictionary = {}
	for index: int in range(MenuRunSaveData.MAX_DEPTH + 2):
		nested = {"child": nested}
	_check(MenuRunSaveData.make_envelope("adventure", nested).is_empty(), "excessive nesting")
	_check(MenuRunSaveData.make_envelope("unknown", {}).is_empty(), "constructor rejects unknown mode")
	_check(MenuRunSaveData.make_envelope("crypt", {"value": NAN}).is_empty(), "constructor rejects invalid payload")
	print("M9 run-save contract: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _reject(value: Variant, label: String) -> void:
	_check(not MenuRunSaveData.validate_envelope(value).is_empty(), label)


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
