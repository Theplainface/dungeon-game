@tool
extends EditorScript


func _run() -> void:
	var card := ContentData.new()
	card.id = &"test_strike"
	card.effect = EffectData.new()
	card.effect.kind = &"damage"
	print(card.describe())

	var relic := ContentData.new()
	relic.id = &"test_relic"
	relic.trigger = TriggerData.new()
	relic.trigger.kind = &"on_level_up"
	relic.condition = ConditionData.new()
	relic.condition.kind = &"always"
	relic.effect = EffectData.new()
	relic.effect.kind = &"modify_stat"
	print(relic.describe())
