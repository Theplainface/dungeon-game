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


func _run() -> void:
	_checks = 0
	_failures = 0
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	_check(registry.validate().is_empty(), "registered content validates with floor resources")
	# 22 = 16 earlier items + 6 D03 equipment items.
	_check(registry.item_count() == 22, "floor resource does not change item count")
	_check(registry.stat_count() == 4 and registry.table_count() == 3, "stats unchanged and dedicated loot table added")
	_check(registry.floor_count() == 1, "one floor registered separately")
	_check(registry.floor_ids() == [&"spire_floor_1"], "floor ids list contains floor one")
	var ids: Array[StringName] = registry.floor_ids()
	ids.clear()
	_check(registry.floor_count() == 1, "floor id list independent")
	_check(registry.get_floor(&"missing") == null, "unknown floor lookup returns null")
	_check(not registry.has_item(&"spire_floor_1"), "floor is not a collectible item")
	var definition: FloorDefinition = registry.get_floor(&"spire_floor_1")
	_check(definition != null, "floor definition loaded with correct script")
	if definition == null:
		return
	_check(definition.validate().is_empty(), "saved floor settings valid")
	_check(registry.get_item(definition.enemy_id) is EnemyData, "floor enemy resolves to enemy content")
	_check(Validator.validate(Generator.generate(definition, 123)).is_empty(), "registered floor generates valid geometry")
	var table: DropTable = registry.get_table(definition.loot_table_id)
	_check(table != null, "floor loot table resolves")
	if table == null:
		return
	_check(table.entries.size() == 2 and is_equal_approx(table.total_weight(), 2.0), "placeholder loot weights loaded")
	var rng_a: RandomNumberGenerator = RandomNumberGenerator.new()
	var rng_b: RandomNumberGenerator = RandomNumberGenerator.new()
	rng_a.seed = 123
	rng_b.seed = 123
	var repeats: bool = true
	var valid_loot: bool = true
	for index: int in range(100):
		var item_id: StringName = table.roll(rng_a)
		repeats = table.roll(rng_b) == item_id and repeats
		valid_loot = registry.has_item(item_id) and valid_loot
	_check(repeats, "seeded floor loot sequence repeats")
	_check(valid_loot, "all sampled loot ids resolve")
	# Inject only private copies into this temporary registry; cached resources stay untouched.
	var copy: FloorDefinition = definition.duplicate(true) as FloorDefinition
	registry._floors[definition.id] = copy
	copy.enemy_id = &"missing_enemy"
	_check(not registry.validate().is_empty(), "unknown enemy reference rejected")
	copy.enemy_id = &"relic_circle_test"
	_check(not registry.validate().is_empty(), "non-enemy content reference rejected")
	copy.enemy_id = definition.enemy_id
	copy.loot_table_id = &"missing_table"
	_check(not registry.validate().is_empty(), "unknown loot table rejected")
	copy.loot_table_id = definition.loot_table_id
	copy.room_columns = 0
	_check(not registry.validate().is_empty(), "registry checks floor settings")
	registry.load_all()
	_check(registry.validate().is_empty() and registry.floor_count() == 1, "reload clears temporary floor state")
	_check(definition.validate().is_empty(), "cached saved definition remains unchanged")
	registry._register("res://content/floors/spire_floor_1.tres")
	_check(not registry.validate().is_empty(), "duplicate floor registration reported")
	registry.load_all()
	_check(registry.validate().is_empty(), "reload clears duplicate errors")
	print("M7.3 result: %d checks, %d failures" % [_checks, _failures])
