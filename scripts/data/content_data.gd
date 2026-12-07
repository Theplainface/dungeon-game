class_name ContentData
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
@export var effect: EffectData
@export var condition: ConditionData
@export var trigger: TriggerData


func describe() -> String:
	var parts: PackedStringArray = []
	parts.append("trigger=%s" % (String(trigger.kind) if trigger else "none"))
	parts.append("condition=%s" % (String(condition.kind) if condition else "none"))
	parts.append("effect=%s" % (String(effect.kind) if effect else "none"))
	return "%s [%s]" % [id, ", ".join(parts)]
