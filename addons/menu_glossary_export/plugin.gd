@tool
extends EditorPlugin

const ExportHook = preload("res://addons/menu_glossary_export/glossary_export.gd")
var _export_hook: EditorExportPlugin


func _enter_tree() -> void:
	_export_hook = ExportHook.new()
	add_export_plugin(_export_hook)


func _exit_tree() -> void:
	if _export_hook != null:
		remove_export_plugin(_export_hook)
		_export_hook = null
