@tool
extends EditorScript

const OUT_DIR: String = "res://content/stats"


func _save_stat(id: StringName, display: String, cap: float) -> String:
	var stat: StatDefinition = StatDefinition.new()
	stat.id = id
	stat.display_name = display
	stat.base_cap = cap
	var path: String = "%s/%s.tres" % [OUT_DIR, id]
	var err: Error = ResourceSaver.save(stat, path)
	if err != OK:
		push_error("Failed to save %s (error %d)" % [path, err])
	return path


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var paths: PackedStringArray = []
	paths.append(_save_stat(&"crit_rate", "Crit Rate", 0.35))
	paths.append(_save_stat(&"luck", "Luck", 20.0))
	paths.append(_save_stat(&"max_hp", "Max HP", 200.0))
	paths.append(_save_stat(&"speed", "Speed", 20.0))

	for path: String in paths:
		var loaded: StatDefinition = load(path) as StatDefinition
		if loaded == null:
			push_error("Could not load %s" % path)
		else:
			print("%s cap=%s" % [loaded.id, loaded.base_cap])
