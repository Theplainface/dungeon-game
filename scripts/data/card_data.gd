@tool
class_name CardData
extends ContentData

enum ActionTag { NONE, STRIKE, GUARD, ITEM, HAND }

@export var action_tag: ActionTag = ActionTag.NONE
@export var character_id: StringName = &""


func describe() -> String:
	var tag_name: String = ActionTag.keys()[action_tag]
	return "%s (%s, %s)" % [super.describe(), tag_name, character_id]
