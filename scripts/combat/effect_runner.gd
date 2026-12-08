class_name EffectRunner
extends RefCounted

# Applies one EffectData to a list of targets. Damage is flat for now.
# multiplier scales damage, block and heal amounts only (for example the tile match bonus).
# Kinds that need systems not built yet (draw, disable_card, add_curse) are reported as not applied.

class Result:
	var kind: StringName = &""
	var target: CombatantState
	var applied: bool = false
	var amount: float = 0.0
	var note: String = ""


func apply(effect: EffectData, source: CombatantState, targets: Array[CombatantState], source_key: StringName = &"", multiplier: float = 1.0) -> Array[Result]:
	var results: Array[Result] = []
	for target: CombatantState in targets:
		results.append(_apply_one(effect, source, target, source_key, multiplier))
	return results


func _apply_one(effect: EffectData, _source: CombatantState, target: CombatantState, source_key: StringName, multiplier: float) -> Result:
	var result: Result = Result.new()
	result.kind = effect.kind
	result.target = target
	if not target.is_alive():
		result.note = "target is dead"
		return result

	var scaled: float = effect.amount * multiplier
	match effect.kind:
		&"damage":
			result.amount = target.take_damage(scaled)
			result.applied = true
		&"block":
			target.add_block(scaled)
			result.amount = maxf(scaled, 0.0)
			result.applied = true
		&"heal":
			result.amount = target.heal(scaled)
			result.applied = true
		&"modify_stat":
			var stat: StatBlock = target.get_stat_block(effect.stat_id)
			if stat == null:
				result.note = "target has no stat '%s'" % effect.stat_id
			else:
				stat.set_value(stat.get_value() + effect.amount)
				target.hp = minf(target.hp, target.max_hp())
				result.amount = effect.amount
				result.applied = true
		&"raise_cap":
			var cap_stat: StatBlock = target.get_stat_block(effect.stat_id)
			if cap_stat == null:
				result.note = "target has no stat '%s'" % effect.stat_id
			else:
				var key: StringName = source_key if source_key != &"" else StringName("%s:%s" % [effect.kind, effect.stat_id])
				cap_stat.set_cap_bonus(key, effect.amount)
				result.amount = effect.amount
				result.applied = true
		_:
			result.note = "effect kind '%s' is not handled yet" % effect.kind
	return result
