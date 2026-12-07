@tool
extends EditorScript

const OUT_DIR: String = "res://content/cards/gravewarden"


func _ability(effect_kind: StringName, amount: float, trigger_kind: StringName = &"") -> AbilityData:
	var ability: AbilityData = AbilityData.new()
	ability.effect = EffectData.new()
	ability.effect.kind = effect_kind
	ability.effect.amount = amount
	if trigger_kind != &"":
		ability.trigger = TriggerData.new()
		ability.trigger.kind = trigger_kind
	return ability


func _save_card(id: StringName, card_name: String, tag: CardData.ActionTag, abilities: Array) -> void:
	var card: CardData = CardData.new()
	card.id = id
	card.display_name = card_name
	card.action_tag = tag
	card.character_id = &"gravewarden"
	card.abilities.assign(abilities)
	var path: String = "%s/%s.tres" % [OUT_DIR, id]
	var err: Error = ResourceSaver.save(card, path)
	if err != OK:
		push_error("Failed to save %s (error %d)" % [path, err])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	_save_card(&"gw_strike", "Placeholder Strike", CardData.ActionTag.STRIKE, [_ability(&"damage", 6.0)])
	_save_card(&"gw_guard", "Placeholder Guard", CardData.ActionTag.GUARD, [_ability(&"block", 6.0)])
	_save_card(&"gw_requiem", "Placeholder Requiem", CardData.ActionTag.HAND, [_ability(&"heal", 4.0)])
	_save_card(&"gw_headstone", "Placeholder Headstone", CardData.ActionTag.GUARD, [_ability(&"block", 10.0)])
	_save_card(&"gw_grave_dirt", "Placeholder Grave Dirt", CardData.ActionTag.STRIKE, [_ability(&"damage", 4.0), _ability(&"disable_card", 1.0, &"on_hit")])
	_save_card(&"gw_exhume", "Placeholder Exhume", CardData.ActionTag.HAND, [_ability(&"draw", 1.0)])

	for id: String in ["gw_strike", "gw_guard", "gw_requiem", "gw_headstone", "gw_grave_dirt", "gw_exhume"]:
		var loaded: CardData = load("%s/%s.tres" % [OUT_DIR, id]) as CardData
		if loaded == null:
			push_error("Could not load %s" % id)
		else:
			print(loaded.describe())
