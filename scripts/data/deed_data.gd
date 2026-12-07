@tool
class_name DeedData
extends ContentData

@export var hidden: bool = false
@export var unlocks_id: StringName = &""
@export var hint_text: String = ""


func describe() -> String:
	var visibility: String = "hidden" if hidden else "visible"
	return "%s -> unlocks %s (%s)" % [id, unlocks_id, visibility]
