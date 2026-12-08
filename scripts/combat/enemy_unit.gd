class_name EnemyUnit
extends RefCounted

# Runtime enemy: its CombatantState plus the action it has telegraphed.
# Action choice is a placeholder that cycles through the actions in order.
# Replace plan_next() once enemy decision-making is designed.

var data: EnemyData
var combatant: CombatantState
var next_action: EnemyAction = null

var _action_index: int = 0


func _init(p_data: EnemyData, registry: ContentRegistry) -> void:
	data = p_data
	combatant = CombatantState.new(p_data.id, p_data.display_name, CombatantState.Team.ENEMY, registry, p_data.base_stats)
	plan_next()


func plan_next() -> EnemyAction:
	if data.actions.is_empty():
		next_action = null
		return null
	next_action = data.actions[_action_index % data.actions.size()]
	_action_index += 1
	return next_action


func telegraph_text() -> String:
	if next_action == null:
		return ""
	return next_action.describe()


# Performs the telegraphed action, then plans the next one.
# Placeholder targeting: the first living opponent. Targeting rules come later.
func act(runner: EffectRunner, opponents: Array[CombatantState]) -> Array[EffectRunner.Result]:
	var results: Array[EffectRunner.Result] = []
	if not combatant.is_alive() or next_action == null:
		return results
	var targets: Array[CombatantState] = []
	if next_action.target == &"self":
		targets.append(combatant)
	else:
		for opponent: CombatantState in opponents:
			if opponent.is_alive():
				targets.append(opponent)
				break
	if next_action.effect != null:
		results = runner.apply(next_action.effect, combatant, targets)
	plan_next()
	return results
