@tool
extends EditorScript


func _run() -> void:
	var card: CardData = CardData.new()
	card.id = &"test_card"
	card.action_tag = CardData.ActionTag.GUARD
	card.character_id = &"gravewarden"
	var ability: AbilityData = AbilityData.new()
	ability.effect = EffectData.new()
	ability.effect.kind = &"block"
	card.abilities.append(ability)
	print(card.describe())
