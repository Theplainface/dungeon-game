@tool
class_name EnemyData
extends ContentData

# Enemy definition. tier is &"light" for now; other tiers will be named later.
# base_stats maps stat ids to starting values, for example max_hp and speed.

@export var tier: StringName = &"light"
@export var base_stats: Dictionary = {}
@export var actions: Array[EnemyAction] = []


func describe() -> String:
	var lines: PackedStringArray = []
	for action: EnemyAction in actions:
		lines.append(action.describe())
	return "%s [%s] stats=%s actions: %s" % [id, tier, base_stats, " | ".join(lines)]
