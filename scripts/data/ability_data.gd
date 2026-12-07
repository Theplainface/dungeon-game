@tool
class_name AbilityData
extends Resource

@export var trigger: TriggerData
@export var condition: ConditionData
@export var effect: EffectData


func describe() -> String:
	var trigger_text: String = String(trigger.kind) if trigger else "none"
	var condition_text: String = String(condition.kind) if condition else "none"
	var effect_text: String = String(effect.kind) if effect else "none"
	return "[trigger=%s, condition=%s, effect=%s]" % [trigger_text, condition_text, effect_text]
