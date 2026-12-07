@tool
extends EditorScript


func _make_ability(trigger_kind: StringName, condition_kind: StringName, effect_kind: StringName) -> AbilityData:
	var ability: AbilityData = AbilityData.new()
	if trigger_kind != &"":
		ability.trigger = TriggerData.new()
		ability.trigger.kind = trigger_kind
	if condition_kind != &"":
		ability.condition = ConditionData.new()
		ability.condition.kind = condition_kind
	if effect_kind != &"":
		ability.effect = EffectData.new()
		ability.effect.kind = effect_kind
	return ability


func _run() -> void:
	var card: ContentData = ContentData.new()
	card.id = &"test_strike"
	card.abilities.append(_make_ability(&"", &"", &"damage"))
	print(card.describe())

	var relic: ContentData = ContentData.new()
	relic.id = &"test_hex_relic"
	relic.abilities.append(_make_ability(&"on_enter_hex", &"", &"modify_stat"))
	relic.abilities.append(_make_ability(&"always", &"", &"curse"))
	print(relic.describe())

	var empty: ContentData = ContentData.new()
	empty.id = &"test_empty"
	print(empty.describe())
