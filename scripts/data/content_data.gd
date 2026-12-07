@tool
class_name ContentData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var abilities: Array[AbilityData] = []


func describe() -> String:
	if abilities.is_empty():
		return "%s: no abilities" % id
	var lines: PackedStringArray = []
	for ability in abilities:
		lines.append(ability.describe())
	return "%s: %s" % [id, " | ".join(lines)]
