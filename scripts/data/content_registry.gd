@tool
class_name ContentRegistry
extends RefCounted

const FloorDefinition = preload("res://scripts/data/spire_floor_definition.gd")

const ROOT: String = "res://content"
const STAT_EFFECT_KINDS: Array[StringName] = [&"modify_stat", &"raise_cap"]

var _items: Dictionary = {}
var _stats: Dictionary = {}
var _tables: Dictionary = {}
var _floors: Dictionary = {}
var _load_errors: PackedStringArray = []


func load_all() -> void:
	_items.clear()
	_stats.clear()
	_tables.clear()
	_floors.clear()
	_load_errors.clear()
	_scan(ROOT)


func item_count() -> int:
	return _items.size()


func stat_count() -> int:
	return _stats.size()


func table_count() -> int:
	return _tables.size()


func item_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: StringName in _items.keys():
		ids.append(key)
	ids.sort()
	return ids


func table_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: StringName in _tables.keys():
		ids.append(key)
	ids.sort()
	return ids


func floor_count() -> int:
	return _floors.size()


func floor_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for key: StringName in _floors.keys():
		ids.append(key)
	ids.sort()
	return ids


func get_floor(id: StringName) -> FloorDefinition:
	return _floors.get(id) as FloorDefinition


func has_item(id: StringName) -> bool:
	return _items.has(id)


func get_item(id: StringName) -> ContentData:
	return _items.get(id) as ContentData


func get_stat(id: StringName) -> StatDefinition:
	return _stats.get(id) as StatDefinition


func get_table(id: StringName) -> DropTable:
	return _tables.get(id) as DropTable


func _has_curse(item: ContentData) -> bool:
	for ability: AbilityData in item.abilities:
		if ability != null and ability.effect != null and ability.effect.kind == &"add_curse":
			return true
	return false


func validate() -> PackedStringArray:
	var problems: PackedStringArray = _load_errors.duplicate()
	for item: ContentData in _items.values():
		for ability: AbilityData in item.abilities:
			if ability == null or ability.effect == null:
				continue
			var effect: EffectData = ability.effect
			if effect.kind in STAT_EFFECT_KINDS:
				if not _stats.has(effect.stat_id):
					problems.append("%s: unknown stat '%s' (%s)" % [item.id, effect.stat_id, effect.kind])
			elif effect.kind == &"add_curse":
				if not _items.has(effect.stat_id):
					problems.append("%s: unknown curse '%s'" % [item.id, effect.stat_id])
		if item is DeedData:
			var deed: DeedData = item
			if not _items.has(deed.unlocks_id):
				problems.append("%s: unlocks unknown card '%s'" % [deed.id, deed.unlocks_id])
	for floor_definition: FloorDefinition in _floors.values():
		for problem: String in floor_definition.validate():
			problems.append("floor %s: %s" % [floor_definition.id, problem])
		if not get_item(floor_definition.enemy_id) is EnemyData:
			problems.append("floor %s: unknown or non-enemy id '%s'" % [floor_definition.id, floor_definition.enemy_id])
		var loot_table: DropTable = get_table(floor_definition.loot_table_id)
		if loot_table == null:
			problems.append("floor %s: unknown loot table '%s'" % [floor_definition.id, floor_definition.loot_table_id])
		elif not is_finite(loot_table.total_weight()) or loot_table.total_weight() <= 0.0:
			problems.append("floor %s: loot table must have finite positive total weight" % floor_definition.id)
	for table: DropTable in _tables.values():
		if table.entries.is_empty():
			problems.append("table %s: has no entries" % table.id)
		for entry: DropEntry in table.entries:
			var entry_item: ContentData = get_item(entry.item_id)
			if entry_item == null:
				problems.append("table %s: unknown item '%s'" % [table.id, entry.item_id])
			elif table.requires_curse and not _has_curse(entry_item):
				problems.append("table %s: '%s' has no curse but table requires one" % [table.id, entry.item_id])
	return problems


func _scan(dir_path: String) -> void:
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		_load_errors.append("Cannot open folder %s" % dir_path)
		return
	for sub: String in dir.get_directories():
		_scan("%s/%s" % [dir_path, sub])
	for file: String in dir.get_files():
		if file.ends_with(".tres"):
			_register("%s/%s" % [dir_path, file])


func _register(path: String) -> void:
	var res: Resource = load(path)
	if res is FloorDefinition:
		var floor_definition: FloorDefinition = res
		if floor_definition.id == &"":
			_load_errors.append("Empty floor id in %s" % path)
		elif _floors.has(floor_definition.id):
			_load_errors.append("Duplicate floor id '%s' (%s)" % [floor_definition.id, path])
		_floors[floor_definition.id] = floor_definition
	elif res is StatDefinition:
		var stat: StatDefinition = res
		if _stats.has(stat.id):
			_load_errors.append("Duplicate stat id '%s' (%s)" % [stat.id, path])
		_stats[stat.id] = stat
	elif res is DropTable:
		var table: DropTable = res
		if table.id == &"":
			_load_errors.append("Empty table id in %s" % path)
		elif _tables.has(table.id):
			_load_errors.append("Duplicate table id '%s' (%s)" % [table.id, path])
		_tables[table.id] = table
	elif res is ContentData:
		var item: ContentData = res
		if item.id == &"":
			_load_errors.append("Empty id in %s" % path)
		elif _items.has(item.id):
			_load_errors.append("Duplicate id '%s' (%s)" % [item.id, path])
		_items[item.id] = item
	else:
		_load_errors.append("Unrecognised resource %s" % path)
