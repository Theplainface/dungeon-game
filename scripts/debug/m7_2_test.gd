@tool
extends EditorScript

const FloorDefinition = preload("res://scripts/data/spire_floor_definition.gd")
const Generator = preload("res://scripts/spire/spire_floor_generator.gd")
const Validator = preload("res://scripts/spire/spire_floor_validator.gd")

var _checks: int = 0
var _failures: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _fixture() -> Dictionary:
	return {
		"rows": PackedStringArray(["#######", "#S....#", "#.....#", "#.....#", "#######"]),
		"start": Vector2i(1, 1), "teleport": Vector2i(5, 3),
		"encounters": [Vector2i(2, 2)],
	}


func _run() -> void:
	_checks = 0
	_failures = 0
	var definition: FloorDefinition = FloorDefinition.new()
	definition.enemy_id = &"test_enemy"
	definition.loot_table_id = &"test_loot"
	var first: Dictionary = Generator.generate(definition, 123)
	_check(not first.is_empty(), "configured floor generated")
	if first.is_empty():
		return
	_check(Validator.validate(first).is_empty(), "generated map passes independent validation")
	_check(first == Generator.generate(definition, 123), "same seed reproduces complete floor data")
	_check(first["rows"].size() == 15 and first["rows"][0].length() == 22, "default map dimensions include enclosing border")
	_check(first["rooms"].size() == 6 and first["encounters"].size() == 3, "configured room and encounter counts honored")
	_check(first["floor_id"] == definition.id and first["seed"] == 123, "floor identity and seed retained")
	var all_valid: bool = true
	var varies: bool = false
	var room_bounds_valid: bool = true
	for seed_value: int in range(50):
		var generated: Dictionary = Generator.generate(definition, seed_value)
		all_valid = Validator.validate(generated).is_empty() and all_valid
		varies = generated["rows"] != first["rows"] or varies
		var rooms: Array = generated["rooms"]
		for index: int in range(rooms.size()):
			var room: Rect2i = rooms[index]
			room_bounds_valid = room.size.x >= 3 and room.size.x <= 5 and room.size.y >= 3 and room.size.y <= 5 and room_bounds_valid
			for other: int in range(index):
				room_bounds_valid = not room.intersects(rooms[other]) and room_bounds_valid
	_check(all_valid, "fifty seeded maps have closed boundaries and connected distinct markers")
	_check(varies, "sampled seeds vary geometry")
	_check(room_bounds_valid, "sampled rooms honor size bounds and do not overlap")
	_check(Generator.generate(null, 0).is_empty(), "null definition rejected")
	_check(Generator.generate(FloorDefinition.new(), 0).is_empty(), "unconfigured definition rejected")
	first["rows"][0] = "tampered"
	_check(Validator.validate(Generator.generate(definition, 123)).is_empty(), "returned map does not contaminate later generation")
	definition.room_columns = 1
	definition.room_rows = 3
	definition.region_size = 5
	definition.maximum_room_size = 3
	definition.encounter_count = 1
	_check(Validator.validate(Generator.generate(definition, -1)).is_empty(), "minimum configuration and negative seed generate valid map")
	definition.room_columns = 8
	definition.room_rows = 8
	definition.region_size = 16
	definition.maximum_room_size = 14
	definition.encounter_count = 62
	_check(Validator.validate(Generator.generate(definition, 456)).is_empty(), "maximum configuration generates valid map")
	_check(Validator.validate(_fixture()).is_empty(), "hand-built valid fixture accepted")
	_check(not Validator.validate({}).is_empty(), "missing map data rejected")
	var cases: Array[Dictionary] = [
		{"rows": PackedStringArray()},
		{"rows": PackedStringArray(["#######", "#S....#", "###"])},
		{"rows": PackedStringArray([".######", "#S....#", "#.....#", "#.....#", "#######"])},
		{"rows": PackedStringArray(["#######", "#S.X..#", "#.....#", "#.....#", "#######"])},
		{"rows": PackedStringArray(["#######", "#.....#", "#.....#", "#.....#", "#######"])},
		{"rows": PackedStringArray(["#######", "#SS...#", "#.....#", "#.....#", "#######"])},
		{"rows": PackedStringArray(["#######", "#S.#..#", "#######", "#.....#", "#######"])},
		{"start": Vector2i(2, 1)},
		{"teleport": Vector2i(1, 1)},
		{"teleport": Vector2i(99, 99)},
		{"encounters": []},
		{"encounters": [Vector2i(1, 1)]},
		{"encounters": [Vector2i(5, 3)]},
		{"encounters": [Vector2i(2, 2), Vector2i(2, 2)]},
		{"encounters": [Vector2i(-1, -1)]},
		{"encounters": ["invalid"]},
		{"encounters": "invalid"},
		{"start": "invalid"},
		{"rows": ["not packed"]},
	]
	for index: int in range(cases.size()):
		var broken: Dictionary = _fixture()
		broken.merge(cases[index], true)
		_check(not Validator.validate(broken).is_empty(), "malformed fixture %d rejected" % (index + 1))
	print("M7.2 result: %d checks, %d failures" % [_checks, _failures])
