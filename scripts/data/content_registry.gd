@tool
class_name ContentRegistry
extends RefCounted

const ROOT: String = "res://content"
const STAT_EFFECT_KINDS: Array[StringName] = [&"modify_stat", &"raise_cap"]

var _items: Dictionary = {}
var _stats: Dictionary = {}
var _load_errors: PackedStringArray = []


func load_all() -> void:
	_items.clear()
	_stats.clear()
	_load_errors.clear()
	_scan(ROOT)


func item_count() -> int:
	return _items.size()


func stat_count() -> int:
	return _stats.size()


func has_item(id: StringName) -> bool:
	return _items.has(id)


func get_item(id: StringName) -> ContentData:
	return _items.get(id) as ContentData


func get_stat(id: StringName) -> StatDefinition:
	return _stats.get(id) as StatDefinition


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
	if res is StatDefinition:
		var stat: StatDefinition = res
		if _stats.has(stat.id):
			_load_errors.append("Duplicate stat id '%s' (%s)" % [stat.id, path])
		_stats[stat.id] = stat
	elif res is ContentData:
		var item: ContentData = res
		if item.id == &"":
			_load_errors.append("Empty id in %s" % path)
		elif _items.has(item.id):
			_load_errors.append("Duplicate id '%s' (%s)" % [item.id, path])
		_items[item.id] = item
	else:
		_load_errors.append("Unrecognised resource %s" % path)
