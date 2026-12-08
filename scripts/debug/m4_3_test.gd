@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _make(registry: ContentRegistry, id: StringName, hp: float, spd: float, team: CombatantState.Team = CombatantState.Team.PLAYER) -> CombatantState:
	return CombatantState.new(id, String(id).capitalize(), team, registry, {&"max_hp": hp, &"speed": spd})


func _fx(kind: StringName, amount: float, stat: StringName = &"") -> EffectData:
	var effect: EffectData = EffectData.new()
	effect.kind = kind
	effect.amount = amount
	effect.stat_id = stat
	return effect


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	var runner: EffectRunner = EffectRunner.new()

	var warden: CombatantState = _make(registry, &"warden", 60.0, 8.0)
	var ghoul: CombatantState = _make(registry, &"ghoul", 30.0, 5.0, CombatantState.Team.ENEMY)
	var on_ghoul: Array[CombatantState] = [ghoul]
	var on_warden: Array[CombatantState] = [warden]
	var on_both: Array[CombatantState] = [warden, ghoul]

	var results: Array[EffectRunner.Result] = runner.apply(_fx(&"damage", 10.0), warden, on_ghoul)
	_check("damage applies flat", results.size() == 1 and results[0].applied and is_equal_approx(results[0].amount, 10.0) and is_equal_approx(ghoul.hp, 20.0))

	runner.apply(_fx(&"block", 6.0), ghoul, on_ghoul)
	_check("block adds block", is_equal_approx(ghoul.block, 6.0))
	results = runner.apply(_fx(&"damage", 10.0), warden, on_ghoul)
	_check("damage goes through block first", is_equal_approx(results[0].amount, 4.0) and is_equal_approx(ghoul.hp, 16.0) and is_equal_approx(ghoul.block, 0.0))

	results = runner.apply(_fx(&"heal", 100.0), ghoul, on_ghoul)
	_check("heal reports actual amount and caps", is_equal_approx(results[0].amount, 14.0) and is_equal_approx(ghoul.hp, 30.0))

	results = runner.apply(_fx(&"damage", 5.0), warden, on_both)
	_check("multiple targets each get a result", results.size() == 2 and is_equal_approx(warden.hp, 55.0) and is_equal_approx(ghoul.hp, 25.0))

	results = runner.apply(_fx(&"modify_stat", 3.0, &"speed"), warden, on_warden)
	_check("modify_stat raises speed", results[0].applied and is_equal_approx(warden.speed(), 11.0))

	results = runner.apply(_fx(&"modify_stat", -20.0, &"max_hp"), warden, on_warden)
	_check("lower max_hp clamps current hp", is_equal_approx(warden.max_hp(), 40.0) and is_equal_approx(warden.hp, 40.0))

	results = runner.apply(_fx(&"modify_stat", 1.0, &"luck"), warden, on_warden)
	_check("unknown stat is not applied", not results[0].applied and results[0].note.contains("luck"))

	runner.apply(_fx(&"modify_stat", 15.0, &"speed"), warden, on_warden)
	_check("speed stays at its cap of 20", is_equal_approx(warden.speed(), 20.0))
	runner.apply(_fx(&"raise_cap", 5.0, &"speed"), warden, on_warden)
	_check("raise_cap lifts the cap to 25", is_equal_approx(warden.speed(), 25.0))
	runner.apply(_fx(&"raise_cap", 5.0, &"speed"), warden, on_warden)
	_check("same source overwrites instead of stacking", is_equal_approx(warden.speed(), 25.0))
	runner.apply(_fx(&"raise_cap", 5.0, &"speed"), warden, on_warden, &"relic_x")
	_check("different source stacks", is_equal_approx(warden.speed(), 26.0))

	results = runner.apply(_fx(&"draw", 2.0), warden, on_warden)
	_check("unhandled kind reports not applied", not results[0].applied and results[0].note.contains("not handled"))

	ghoul.take_damage(999.0)
	results = runner.apply(_fx(&"damage", 5.0), warden, on_ghoul)
	_check("dead target is not applied", not results[0].applied and results[0].note == "target is dead")

	print("M4.3 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
