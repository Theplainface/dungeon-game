@tool
extends EditorScript

const OUT_DIR: String = "res://content/deeds"


func _save_deed(id: StringName, display: String, hint: String, hidden: bool, unlocks: StringName) -> String:
	var deed: DeedData = DeedData.new()
	deed.id = id
	deed.display_name = display
	deed.hint_text = hint
	deed.hidden = hidden
	deed.unlocks_id = unlocks
	var path: String = "%s/%s.tres" % [OUT_DIR, id]
	var err: Error = ResourceSaver.save(deed, path)
	if err != OK:
		push_error("Failed to save %s (error %d)" % [path, err])
	return path


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var paths: PackedStringArray = []
	paths.append(_save_deed(&"deed_block_ten", "Placeholder: Stone Wall", "Block ten attacks in a single fight.", false, &"gw_headstone"))
	paths.append(_save_deed(&"deed_flawless_fight", "Placeholder: Untouched", "Win a fight without taking damage.", false, &"gw_grave_dirt"))
	paths.append(_save_deed(&"deed_cycle_five", "Placeholder: Restless Dead", "", true, &"gw_exhume"))

	for path: String in paths:
		var loaded: DeedData = load(path) as DeedData
		if loaded == null:
			push_error("Could not load %s" % path)
		else:
			print(loaded.describe())
