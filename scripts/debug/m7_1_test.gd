@tool
extends EditorScript

const FloorDefinition = preload("res://scripts/data/spire_floor_definition.gd")

var _checks: int = 0
var _failures: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _configured() -> FloorDefinition:
	var definition: FloorDefinition = FloorDefinition.new()
	# These are validation fixtures, not claims that registry content exists.
	definition.enemy_id = &"test_enemy"
	definition.loot_table_id = &"test_loot"
	return definition


func _run() -> void:
	_checks = 0
	_failures = 0
	_check(not FloorDefinition.new().validate().is_empty(), "unconfigured content ids rejected")
	var definition: FloorDefinition = _configured()
	_check(definition.validate().is_empty(), "configured defaults valid")
	_check(definition.room_columns * definition.room_rows == 6, "prototype defaults to six rooms")
	_check(definition.encounter_count == 3, "prototype defaults to three encounters")
	var invalid_cases: Array[Dictionary] = [
		{"field": &"id", "value": &""},
		{"field": &"floor_number", "value": 0},
		{"field": &"room_columns", "value": 0},
		{"field": &"room_columns", "value": 9},
		{"field": &"room_rows", "value": 0},
		{"field": &"room_rows", "value": 9},
		{"field": &"region_size", "value": 4},
		{"field": &"region_size", "value": 17},
		{"field": &"minimum_room_size", "value": 2},
		{"field": &"minimum_room_size", "value": 6},
		{"field": &"maximum_room_size", "value": 2},
		{"field": &"maximum_room_size", "value": 6},
		{"field": &"encounter_count", "value": 0},
		{"field": &"encounter_count", "value": 5},
		{"field": &"enemy_id", "value": &""},
		{"field": &"loot_table_id", "value": &""},
	]
	for invalid: Dictionary in invalid_cases:
		var bad: FloorDefinition = _configured()
		bad.set(invalid["field"], invalid["value"])
		_check(not bad.validate().is_empty(), "reject %s = %s" % [invalid["field"], invalid["value"]])
	definition = _configured()
	definition.room_columns = 1
	definition.room_rows = 2
	definition.encounter_count = 1
	_check(not definition.validate().is_empty(), "fewer than three rooms rejected")
	definition.room_rows = 3
	definition.region_size = 5
	definition.minimum_room_size = 3
	definition.maximum_room_size = 3
	_check(definition.validate().is_empty(), "minimum three-room configuration valid")
	definition = _configured()
	definition.room_columns = 8
	definition.room_rows = 8
	definition.region_size = 16
	definition.maximum_room_size = 14
	definition.encounter_count = 62
	_check(definition.validate().is_empty(), "maximum bounded configuration valid")
	_check(_configured().validate().is_empty(), "independent instances retain defaults")
	print("M7.1 result: %d checks, %d failures" % [_checks, _failures])
