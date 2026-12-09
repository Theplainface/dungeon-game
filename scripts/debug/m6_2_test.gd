@tool
extends EditorScript

const RouteSession = preload("res://scripts/crypt/crypt_route_session.gd")

var _failures: int = 0
var _checks: int = 0
var _changes: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _on_changed() -> void:
	_changes += 1


func _run() -> void:
	_failures = 0
	_checks = 0
	_changes = 0
	var route: RouteSession = RouteSession.new()
	route.changed.connect(_on_changed)
	_check(not route.get_snapshot()["started"], "new session not started")
	_check(not route.select_room(0), "selection before start rejected")
	_check(not route.complete_room(), "completion before start rejected")
	_check(_changes == 0, "rejected actions emit no change")
	_check(route.start(123), "default run starts")
	_check(_changes == 1, "start emits one change")
	var initial: Dictionary = route.get_snapshot()
	_check(initial["segment"] == 1 and initial["room_in_segment"] == 1, "run starts at segment one room one")
	_check(initial["choices"].size() == 3, "initial fork has three choices")
	_check(not route.select_room(-1) and not route.select_room(3), "out-of-range choices rejected")
	_check(not route.complete_room(), "completion requires selection")
	_check(route.get_snapshot() == initial, "invalid actions preserve state")
	_check(_changes == 1, "invalid actions emit no change")
	_check(route.select_room(2), "third choice selectable")
	_check(_changes == 2, "selection emits one change")
	var selected: Dictionary = route.get_snapshot()
	_check(selected["selected_index"] == 2, "selected index retained")
	_check(not route.select_room(0) and not route.select_room(2), "selection locked including duplicate selection")
	_check(route.get_snapshot() == selected and _changes == 2, "locked attempts preserve state and signals")
	_check(route.complete_room(), "selected room completes")
	_check(_changes == 3, "completion emits one change")
	var after: Dictionary = route.get_snapshot()
	_check(after["completed_rooms"] == 1 and after["selected_index"] == -1, "completion counts room and clears selection")
	_check(after["history"][0]["room_type"] == initial["choices"][2], "history records chosen type")
	_check(after["history"][0]["choice_index"] == 2 and after["history"][0]["room_number"] == 1, "history records branch and room number")
	_check(not route.complete_room(), "duplicate completion rejected")
	var expected: Array[StringName] = CryptRouteRules.new().generate_fork(123, "start/2")
	_check(after["choices"] == expected, "next fork uses selected route key")
	after["choices"].clear()
	after["history"][0]["room_type"] = &"tampered"
	_check(route.get_snapshot()["choices"].size() == 3, "choice snapshot independent")
	_check(route.get_snapshot()["history"][0]["room_type"] != &"tampered", "nested history snapshot independent")
	var twin: RouteSession = RouteSession.new()
	_check(twin.start(123) and twin.select_room(2) and twin.complete_room(), "matching route replay succeeds")
	_check(twin.get_snapshot() == route.get_snapshot(), "same seed and actions reproduce state")
	var advanced: bool = true
	for index: int in range(9):
		advanced = route.select_room(index % 3) and advanced
		advanced = route.complete_room() and advanced
	_check(advanced, "nine further rooms complete")
	var boundary: Dictionary = route.get_snapshot()
	_check(boundary["completed_rooms"] == 10 and boundary["history"].size() == 10, "ten completed rooms retained")
	_check(boundary["segment"] == 2 and boundary["room_in_segment"] == 1, "tenth completion advances segment without ending run")
	_check(route.select_room(0) and route.complete_room(), "run continues in next segment")
	var bad: CryptRouteRules = CryptRouteRules.new()
	bad.rooms_per_segment = 0
	var before: Dictionary = route.get_snapshot()
	var changes_before: int = _changes
	_check(not route.start(999, bad), "invalid restart rejected")
	_check(route.get_snapshot() == before and _changes == changes_before, "invalid restart preserves active run and signals")
	var custom: CryptRouteRules = CryptRouteRules.new()
	custom.rooms_per_segment = 2
	custom.weights = [0.0, 0.0, 0.0, 1.0, 0.0]
	_check(route.start(456, custom), "custom rules start run")
	custom.rooms_per_segment = 0
	custom.weights.fill(0.0)
	_check(route.select_room(0) and route.complete_room() and route.select_room(1) and route.complete_room(), "active run insulated from external rule edits")
	_check(route.get_snapshot()["segment"] == 2, "custom segment length honored")
	_check(route.get_snapshot()["choices"] == [&"shop", &"shop", &"shop"], "private rule weights preserved")
	_check(route.start(123), "restart succeeds")
	_check(route.get_snapshot() == initial, "restart restores original state and clears history")
	print("M6.2 result: %d checks, %d failures" % [_checks, _failures])
