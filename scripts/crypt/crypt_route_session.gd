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
