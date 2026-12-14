@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	_check("registry finds the enemy", registry.has_item(&"enemy_light_test") and registry.item_count() == 22)  # 16 + 6 D03 equipment items
	_check("registry validation is clean", registry.validate().is_empty())

	var data: EnemyData = registry.get_item(&"enemy_light_test") as EnemyData
	_check("enemy loads as EnemyData", data != null and data.tier == &"light" and data.actions.size() == 2)

	var unit: EnemyUnit = EnemyUnit.new(data, registry)
	_check("combatant built from base stats", is_equal_approx(unit.combatant.max_hp(), 24.0) and is_equal_approx(unit.combatant.hp, 24.0) and is_equal_approx(unit.combatant.speed(), 6.0))
	_check("combatant is on the enemy team", unit.combatant.team == CombatantState.Team.ENEMY)
	_check("first action is telegraphed", unit.next_action != null and unit.next_action.id == &"claw" and unit.telegraph_text().contains("Claw"))

	var warden: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, registry, {&"max_hp": 60.0, &"speed": 8.0})
	var opponents: Array[CombatantState] = [warden]
	var runner: EffectRunner = EffectRunner.new()

	var results: Array[EffectRunner.Result] = unit.act(runner, opponents)
	_check("claw hits the opponent for 6", results.size() == 1 and results[0].applied and is_equal_approx(results[0].amount, 6.0) and is_equal_approx(warden.hp, 54.0))
	_check("next action is telegraphed after acting", unit.next_action.id == &"brace" and unit.telegraph_text().contains("Brace"))

	results = unit.act(runner, opponents)
	_check("brace targets self and adds 5 block", results.size() == 1 and results[0].target == unit.combatant and is_equal_approx(unit.combatant.block, 5.0))
	_check("actions cycle back to claw", unit.next_action.id == &"claw")

	warden.take_damage(999.0)
	results = unit.act(runner, opponents)
	_check("no living opponents gives no results", results.is_empty() and unit.next_action.id == &"brace")

	unit.combatant.take_damage(999.0)
	results = unit.act(runner, opponents)
	_check("dead enemy cannot act", results.is_empty() and unit.next_action.id == &"brace")

	print("M4.5 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
