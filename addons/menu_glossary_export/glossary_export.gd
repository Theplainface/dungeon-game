@tool
extends EditorExportPlugin
## Include the single glossary source without depending on preset text filters.

func _get_name() -> String:
	return "MenuGlossaryExport"


func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
	var source: String = "res://docs/GLOSSARY.md"
	var file: FileAccess = FileAccess.open(source, FileAccess.READ)
	if file == null:
		push_error("Menu glossary export: source cannot be opened: " + source)
		return
	var bytes: PackedByteArray = file.get_buffer(file.get_length())
	if bytes.get_string_from_utf8().strip_edges().is_empty():
		push_error("Menu glossary export: source is empty: " + source)
		return
	add_file(source, bytes, false)
