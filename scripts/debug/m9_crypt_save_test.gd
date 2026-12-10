extends SceneTree

const Route = preload("res://scripts/crypt/crypt_route_session.gd")

var _checks: int = 0
var _failures: int = 0
var _signals: int = 0


func _initialize() -> void:
	var empty = Route.new()
	_check(not empty.can_save_run() and empty.export_run_state().is_empty(), "unstarted route refuses export")
	for seed_value: int in [0, 123, -1, 9223372036854775807, -9223372036854775807 - 1]:
		var seeded = Route.new()
		_check(seeded.start(seed_value), "seed starts")
		_round_trip(seeded)
	var route = Route.new()
	_check(route.start(123), "route starts")
	for index: int in range(12):
		_check(route.select_room(index % 3) and route.complete_room(), "complete room")
	_round_trip(route)
	for choice: int in range(CryptRouteRules.CHOICES_PER_FORK):
		var selected = Route.new()
		_check(selected.restore_run_state(route.export_run_state()), "restore before selection")
		_check(selected.select_room(choice), "select each room")
		_round_trip(selected)
	var saved: Dictionary = route.export_run_state()
	route.changed.connect(_on_changed)
	for invalid: Variant in [null, [], true, "route", {}]:
		_reject(route, invalid)
	for field: String in saved:
		var missing: Dictionary = saved.duplicate(true)
		missing.erase(field)
		_reject(route, missing)
	var bad_values: Dictionary = {"seed": [null, true, 123, "", "01", "+1", "1.5", "9223372036854775808", "-9223372036854775809"], "rules_signature": [null, 1, "wrong_signature"], "history": [null, {}, [null], [{}]], "selected_index": [null, true, "0", -2, 3, 0.5, NAN, INF]}
	for field: String in bad_values:
		for bad: Variant in bad_values[field]:
			var invalid: Dictionary = saved.duplicate(true)
			invalid[field] = bad
			_reject(route, invalid)
	for field: String in ["room_number", "choice_index", "room_type"]:
		var missing: Dictionary = saved.duplicate(true)
		missing["history"][0].erase(field)
		_reject(route, missing)
	var bad_entries: Dictionary = {"room_number": [true, 0, 2, 1.5, NAN], "choice_index": [true, -1, 3, 0.5, INF], "room_type": [null, true, "not_the_generated_type"]}
	for field: String in bad_entries:
		for bad: Variant in bad_entries[field]:
			var invalid: Dictionary = saved.duplicate(true)
			invalid["history"][0][field] = bad
			_reject(route, invalid)
	var late_error: Dictionary = saved.duplicate(true)
	late_error["history"][-1]["room_type"] = "wrong_after_valid_prefix"
	_reject(route, late_error)
	var extra: Dictionary = saved.duplicate(true)
	extra["extra"] = true
	_reject(route, extra)
	var extra_entry: Dictionary = saved.duplicate(true)
	extra_entry["history"][0]["extra"] = true
	_reject(route, extra_entry)
	var oversized: Dictionary = saved.duplicate(true)
	oversized["history"].resize(Route.MAX_SAVED_ROOMS + 1)
	_reject(route, oversized)
	var custom_rules: CryptRouteRules = CryptRouteRules.new()
	custom_rules.rooms_per_segment = 4
	custom_rules.weights[0] = 2.0
	var custom = Route.new()
	_check(custom.start(456, custom_rules), "custom rules start")
	_check(custom.select_room(2) and custom.complete_room(), "custom history")
	_round_trip(custom, custom_rules)
	_reject(route, custom.export_run_state())
	var changed_rules: CryptRouteRules = custom_rules.duplicate(true) as CryptRouteRules
	changed_rules.weights[0] += 0.1
	var before: Dictionary = custom.get_snapshot()
	_check(not custom.restore_run_state(custom.export_run_state(), changed_rules) and custom.get_snapshot() == before, "changed weights rejected atomically")
	var unstarted = Route.new()
	_check(not unstarted.restore_run_state({}) and not unstarted.get_snapshot()["started"], "invalid restore preserves unstarted state")
	print("M9 Crypt save: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _round_trip(route: RefCounted, rules: CryptRouteRules = null) -> void:
	var saved: Dictionary = route.export_run_state()
	var decoded: Variant = JSON.parse_string(JSON.stringify(saved))
	var restored = Route.new()
	restored.changed.connect(_on_changed)
	_signals = 0
	_check(restored.validate_run_state(decoded, rules).is_empty() and _signals == 0, "validation emits no live change")
	_check(restored.restore_run_state(decoded, rules) and _signals == 1, "restore emits one live change")
	_check(restored.export_run_state() == saved and restored.get_snapshot() == route.get_snapshot(), "exact route reconstructed")
	decoded["selected_index"] = 99
	if not decoded["history"].is_empty():
		decoded["history"][0]["room_type"] = "mutated"
	_check(restored.export_run_state() == saved, "restore copy isolation")
	var snapshot: Dictionary = restored.get_snapshot()
	var choice: int = snapshot["selected_index"]
	if choice != -1:
		_check(not restored.select_room((choice + 1) % 3), "restored selection locked")
	else:
		_check(restored.select_room(1) and route.select_room(1), "unselected fork remains selectable")
	_check(restored.complete_room() and route.complete_room(), "completion after restore")
	_check(restored.get_snapshot() == route.get_snapshot(), "future fork generation preserved")
	var export_copy: Dictionary = restored.export_run_state()
	export_copy["history"][0]["room_type"] = "changed_copy"
	_check(restored.get_snapshot() == route.get_snapshot(), "export copy isolation")


func _reject(route: RefCounted, invalid: Variant) -> void:
	var before: Dictionary = route.get_snapshot()
	_signals = 0
	_check(not route.validate_run_state(invalid).is_empty(), "invalid route validation")
	_check(not route.restore_run_state(invalid), "invalid route restore refused")
	_check(route.get_snapshot() == before and _signals == 0, "rejection atomic and silent")


func _on_changed() -> void:
	_signals += 1


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
