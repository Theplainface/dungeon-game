extends RefCounted

signal changed

var _rules: CryptRouteRules = null
var _seed: int = 0
var _route_key: String = "start"
var _choices: Array[StringName] = []
var _selected: int = -1
var _completed: int = 0
var _history: Array[Dictionary] = []


func start(run_seed: int, rules: CryptRouteRules = null) -> bool:
	var candidate: CryptRouteRules = CryptRouteRules.new()
	if rules != null:
		candidate = rules.duplicate(true) as CryptRouteRules
	if candidate == null or not candidate.validate().is_empty():
		return false
	var choices: Array[StringName] = candidate.generate_fork(run_seed)
	if choices.size() != CryptRouteRules.CHOICES_PER_FORK:
		return false
	_rules = candidate
	_seed = run_seed
	_route_key = "start"
	_choices = choices
	_selected = -1
	_completed = 0
	_history.clear()
	changed.emit()
	return true


func select_room(choice_index: int) -> bool:
	if _rules == null or _selected != -1:
		return false
	if choice_index < 0 or choice_index >= _choices.size():
		return false
	_selected = choice_index
	changed.emit()
	return true


func complete_room() -> bool:
	if _rules == null or _selected == -1:
		return false
	var next_key: String = "%s/%d" % [_route_key, _selected]
	var next_choices: Array[StringName] = _rules.generate_fork(_seed, next_key)
	if next_choices.size() != CryptRouteRules.CHOICES_PER_FORK:
		return false
	_history.append({"room_number": _completed + 1, "choice_index": _selected, "room_type": _choices[_selected]})
	_completed += 1
	_route_key = next_key
	_choices = next_choices
	_selected = -1
	changed.emit()
	return true


# Snapshots cannot mutate the active route or its history.
func get_snapshot() -> Dictionary:
	var segment: int = 0
	var room_in_segment: int = 0
	if _rules != null:
		segment = floori(float(_completed) / float(_rules.rooms_per_segment)) + 1
		room_in_segment = (_completed % _rules.rooms_per_segment) + 1
	return {
		"started": _rules != null,
		"seed": _seed,
		"choices": _choices.duplicate(),
		"selected_index": _selected,
		"completed_rooms": _completed,
		"segment": segment,
		"room_in_segment": room_in_segment,
		"history": _history.duplicate(true),
	}


const MAX_SAVED_ROOMS: int = 4096


func can_save_run() -> bool:
	return _rules != null and _rules.validate().is_empty() and _history.size() <= MAX_SAVED_ROOMS


func export_run_state() -> Dictionary:
	if not can_save_run():
		return {}
	var history: Array = []
	for entry: Dictionary in _history:
		history.append({"room_number": entry["room_number"], "choice_index": entry["choice_index"], "room_type": String(entry["room_type"])})
	return {"seed": str(_seed), "rules_signature": _save_rules_signature(_rules), "history": history, "selected_index": _selected}


func validate_run_state(value: Variant, rules: CryptRouteRules = null) -> PackedStringArray:
	if _validated_saved_route(value, rules) == null:
		return PackedStringArray(["Crypt saved route is invalid or incompatible with current rules or engine."])
	return PackedStringArray()


func restore_run_state(value: Variant, rules: CryptRouteRules = null) -> bool:
	var candidate: RefCounted = _validated_saved_route(value, rules)
	if candidate == null:
		return false
	_rules = candidate._rules
	_seed = candidate._seed
	_route_key = candidate._route_key
	_choices = candidate._choices.duplicate()
	_selected = candidate._selected
	_completed = candidate._completed
	_history.assign(candidate._history.duplicate(true))
	changed.emit()
	return true


func _validated_saved_route(value: Variant, rules: CryptRouteRules) -> RefCounted:
	if not (value is Dictionary):
		return null
	var data: Dictionary = value
	if data.size() != 4 or not data.has_all(["seed", "rules_signature", "history", "selected_index"]):
		return null
	if not (data["seed"] is String) or not (data["rules_signature"] is String) or not (data["history"] is Array):
		return null
	var seed_text: String = data["seed"]
	if not seed_text.is_valid_int() or str(seed_text.to_int()) != seed_text:
		return null
	var history: Array = data["history"]
	if history.size() > MAX_SAVED_ROOMS or not _saved_route_integer(data["selected_index"], -1, CryptRouteRules.CHOICES_PER_FORK - 1):
		return null
	var candidate: RefCounted = get_script().new()
	if not candidate.start(seed_text.to_int(), rules):
		return null
	if data["rules_signature"] != _save_rules_signature(candidate._rules):
		return null
	for index: int in range(history.size()):
		if not (history[index] is Dictionary):
			return null
		var entry: Dictionary = history[index]
		if entry.size() != 3 or not entry.has_all(["room_number", "choice_index", "room_type"]):
			return null
		if not _saved_route_integer(entry["room_number"], index + 1, index + 1) or not _saved_route_integer(entry["choice_index"], 0, CryptRouteRules.CHOICES_PER_FORK - 1) or not (entry["room_type"] is String):
			return null
		var choice: int = int(entry["choice_index"])
		var choices: Array = candidate._choices
		if String(choices[choice]) != entry["room_type"]:
			return null
		if not candidate.select_room(choice) or not candidate.complete_room():
			return null
	var selected: int = int(data["selected_index"])
	if selected != -1 and not candidate.select_room(selected):
		return null
	return candidate


static func _save_rules_signature(rules: CryptRouteRules) -> String:
	var types: Array = []
	var weights: Array = []
	for room_type: StringName in rules.room_types:
		types.append(String(room_type))
	for weight: float in rules.weights:
		weights.append(weight)
	var signature_data: Array = ["crypt-route-v1", Engine.get_version_info()["string"], CryptRouteRules.CHOICES_PER_FORK, rules.rooms_per_segment, types, weights]
	return JSON.stringify(signature_data, "", true, true).sha256_text()


static func _saved_route_integer(value: Variant, minimum: int, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = float(value)
	return is_finite(number) and number == floorf(number) and number >= minimum and number <= maximum
