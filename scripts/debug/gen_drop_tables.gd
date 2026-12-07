@tool
extends EditorScript

const DIR: String = "res://content/drop_tables"


func _entry(item_id: StringName, weight: float) -> DropEntry:
	var entry: DropEntry = DropEntry.new()
	entry.item_id = item_id
	entry.weight = weight
	return entry


func _save(id: StringName, requires_curse: bool, entries: Array[DropEntry]) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var table: DropTable = DropTable.new()
	table.id = id
	table.requires_curse = requires_curse
	table.entries = entries
	var path: String = "%s/%s.tres" % [DIR, id]
	var err: Error = ResourceSaver.save(table, path)
	if err != OK:
		push_error("Failed to save %s (error %d)" % [path, err])
	else:
		print("Saved %s" % path)


func _run() -> void:
	_save(&"table_relic_hex", true, [_entry(&"relic_hex_test", 1.0)])
	_save(&"table_relic_circle", false, [
		_entry(&"relic_circle_test", 3.0),
		_entry(&"relic_levelup_test", 3.0),
	])
