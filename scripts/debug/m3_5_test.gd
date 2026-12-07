@tool
extends EditorScript


func _roll_many(table: DropTable, seed_value: int, count: int, luck: float = 0.0) -> Array[StringName]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value
	var results: Array[StringName] = []
	for i: int in count:
		results.append(table.roll(rng, luck))
	return results


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	var problems: PackedStringArray = registry.validate()
	print("Loaded %d items, %d stats, %d tables" % [registry.item_count(), registry.stat_count(), registry.table_count()])
	print("Validation: %s" % ("OK" if problems.is_empty() else "\n".join(problems)))

	var circle: DropTable = registry.get_table(&"table_relic_circle")
	var hex: DropTable = registry.get_table(&"table_relic_hex")
	if circle == null or hex == null:
		push_error("Missing drop table")
		return

	var first: Array[StringName] = _roll_many(circle, 12345, 20)
	var second: Array[StringName] = _roll_many(circle, 12345, 20)
	print("Same seed repeatable: %s" % (first == second))

	var other: Array[StringName] = _roll_many(circle, 99999, 20)
	print("Different seed differs: %s" % (first != other))

	var counts: Dictionary = {}
	for id: StringName in _roll_many(circle, 777, 10000):
		counts[id] = int(counts.get(id, 0)) + 1
	print("Circle 10000 rolls (expect ~5000 each): %s" % str(counts))

	var all_cursed: bool = true
	for id: StringName in _roll_many(hex, 42, 200):
		var item: ContentData = registry.get_item(id)
		if item == null:
			all_cursed = false
			continue
		var has_curse: bool = false
		for ability: AbilityData in item.abilities:
			if ability.effect != null and ability.effect.kind == &"add_curse":
				has_curse = true
		if not has_curse:
			all_cursed = false
	print("Hex rolls always cursed: %s" % all_cursed)

	var lucky: Array[StringName] = _roll_many(circle, 12345, 20, 50.0)
	print("Luck hook inert for now: %s" % (first == lucky))
