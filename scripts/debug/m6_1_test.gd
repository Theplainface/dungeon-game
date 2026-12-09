@tool
extends EditorScript

var _failures: int = 0
var _checks: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _rejects(rules: CryptRouteRules, label: String) -> void:
	_check(not rules.validate().is_empty(), label + " detected")
	_check(rules.generate_fork(123).is_empty(), label + " generates no choices")


func _run() -> void:
	_failures = 0
	_checks = 0
	var rules: CryptRouteRules = CryptRouteRules.new()
	_check(rules.validate().is_empty(), "default rules valid")
	_check(rules.rooms_per_segment == 10, "default segment length is ten")
	var first: Array[StringName] = rules.generate_fork(123)
	_check(first.size() == 3, "fork has three choices")
	_check(first == rules.generate_fork(123), "same seed and route repeat")
	var valid_choices: bool = true
	var seed_varies: bool = false
	var route_varies: bool = false
	for index: int in range(100):
		var choices: Array[StringName] = rules.generate_fork(index)
		valid_choices = valid_choices and choices.size() == 3
		for kind: StringName in choices:
			valid_choices = valid_choices and kind in rules.room_types
		seed_varies = seed_varies or choices != first
		route_varies = route_varies or rules.generate_fork(123, "start/%d" % index) != first
	_check(valid_choices, "sampled forks contain three configured types")
	_check(seed_varies, "sampled seeds vary choices")
	_check(route_varies, "sampled route keys vary choices")
	first.clear()
	_check(rules.generate_fork(123).size() == 3, "returned array is independent")
	var only_shop: CryptRouteRules = CryptRouteRules.new()
	only_shop.weights = [0.0, 0.0, 0.0, 1.0, 0.0]
	_check(only_shop.validate().is_empty(), "zero weights allowed with positive total")
	var only_shops: bool = true
	for index: int in range(100):
		only_shops = only_shops and only_shop.generate_fork(index) == [&"shop", &"shop", &"shop"]
	_check(only_shops, "zero-weight rooms excluded and repeated types allowed")
	var custom: CryptRouteRules = CryptRouteRules.new()
	custom.room_types = [&"custom_room"]
	custom.weights = [2.0]
	_check(custom.generate_fork(-123, "") == [&"custom_room", &"custom_room", &"custom_room"], "custom type, negative seed and empty route supported")
	var bad: CryptRouteRules = CryptRouteRules.new()
	bad.room_types = []
	_rejects(bad, "empty types")
	bad = CryptRouteRules.new()
	bad.weights = [1.0]
	_rejects(bad, "mismatched arrays")
	bad = CryptRouteRules.new()
	bad.room_types[0] = &""
	_rejects(bad, "empty type name")
	bad = CryptRouteRules.new()
	bad.room_types[0] = bad.room_types[1]
	_rejects(bad, "duplicate types")
	bad = CryptRouteRules.new()
	bad.weights[0] = -1.0
	_rejects(bad, "negative weight")
	bad = CryptRouteRules.new()
	bad.weights.fill(0.0)
	_rejects(bad, "zero total weight")
	bad = CryptRouteRules.new()
	bad.weights[0] = NAN
	_rejects(bad, "NaN weight")
	bad = CryptRouteRules.new()
	bad.weights[0] = INF
	_rejects(bad, "infinite weight")
	bad = CryptRouteRules.new()
	bad.rooms_per_segment = 0
	_rejects(bad, "zero segment length")
	bad.rooms_per_segment = -1
	_rejects(bad, "negative segment length")
	_check(rules.validate().is_empty(), "separate instances preserve default rules")
	print("M6.1 result: %d checks, %d failures" % [_checks, _failures])
