@tool
extends EditorScript

const ROOT: String = "res://content"


func _ability(trigger_kind: StringName, effect_kind: StringName, stat_id: StringName, amount: float, condition_kind: StringName = &"", uses_per_fight: int = 0) -> AbilityData:
	var ability: AbilityData = AbilityData.new()
	if trigger_kind != &"":
		ability.trigger = TriggerData.new()
		ability.trigger.kind = trigger_kind
		ability.trigger.uses_per_fight = uses_per_fight
	if condition_kind != &"":
		ability.condition = ConditionData.new()
		ability.condition.kind = condition_kind
	ability.effect = EffectData.new()
	ability.effect.kind = effect_kind
	ability.effect.stat_id = stat_id
	ability.effect.amount = amount
	return ability


func _save(folder: String, id: StringName, display: String, abilities: Array) -> String:
	var dir: String = "%s/%s" % [ROOT, folder]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var item: ContentData = ContentData.new()
	item.id = id
	item.display_name = display
	item.abilities.assign(abilities)
	var path: String = "%s/%s.tres" % [dir, id]
	var err: Error = ResourceSaver.save(item, path)
	if err != OK:
		push_error("Failed to save %s (error %d)" % [path, err])
	return path


func _run() -> void:
	var paths: PackedStringArray = []
	paths.append(_save("relics", &"relic_hex_test", "Placeholder Hex Relic", [
		_ability(&"on_enter_hex", &"modify_stat", &"luck", 5.0),
		_ability(&"always", &"add_curse", &"curse_frail", 0.0),
	]))
	paths.append(_save("relics", &"relic_circle_test", "Placeholder Circle Relic", [
		_ability(&"on_enter_circle", &"modify_stat", &"luck", 2.0),
	]))
	paths.append(_save("relics", &"relic_levelup_test", "Placeholder Level-Up Relic", [
		_ability(&"on_level_up", &"modify_stat", &"luck", 2.0),
	]))
	paths.append(_save("curses", &"curse_frail", "Placeholder Frail Curse", [
		_ability(&"always", &"modify_stat", &"max_hp", -5.0),
	]))
	paths.append(_save("fish", &"fish_test", "Placeholder Fish", [
		_ability(&"always", &"modify_stat", &"luck", 1.0),
		_ability(&"on_turn_start", &"draw", &"", 1.0, &"was_healed_last_turn", 1),
	]))
	paths.append(_save("runes", &"rune_test", "Placeholder Rune", [
		_ability(&"always", &"raise_cap", &"crit_rate", 0.15),
	]))

	for path: String in paths:
		var loaded: ContentData = load(path) as ContentData
		if loaded == null:
			push_error("Could not load %s" % path)
		else:
			print(loaded.describe())
