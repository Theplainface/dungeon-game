@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _make(registry: ContentRegistry, id: StringName, hp: float, spd: float, team: CombatantState.Team = CombatantState.Team.PLAYER) -> CombatantState:
	return CombatantState.new(id, String(id).capitalize(), team, registry, {&"max_hp": hp, &"speed": spd})


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()

	var warden: CombatantState = _make(registry, &"warden", 60.0, 8.0)
	_check("starts at full hp", is_equal_approx(warden.hp, 60.0))

	warden.add_block(10.0)
	var lost: float = warden.take_damage(15.0)
	_check("block soaks first, 5 hp lost", is_equal_approx(lost, 5.0))
	_check("hp 55 and block 0", is_equal_approx(warden.hp, 55.0) and is_equal_approx(warden.block, 0.0))

	warden.add_block(6.0)
	lost = warden.take_damage(4.0)
	_check("small hit fully blocked", is_equal_approx(lost, 0.0) and is_equal_approx(warden.block, 2.0) and is_equal_approx(warden.hp, 55.0))

	var healed: float = warden.heal(100.0)
	_check("heal capped at max hp", is_equal_approx(healed, 5.0) and is_equal_approx(warden.hp, 60.0))

	var ghoul: CombatantState = _make(registry, &"ghoul", 30.0, 5.0, CombatantState.Team.ENEMY)
	_check("teams are set", ghoul.team == CombatantState.Team.ENEMY and warden.team == CombatantState.Team.PLAYER)
	lost = ghoul.take_damage(999.0)
	_check("overkill clamps hp lost to 30", is_equal_approx(lost, 30.0) and is_equal_approx(ghoul.hp, 0.0))
	_check("ghoul is dead", not ghoul.is_alive())
	_check("dead unit cannot be healed", is_equal_approx(ghoul.heal(10.0), 0.0) and not ghoul.is_alive())

	var big: CombatantState = _make(registry, &"big", 500.0, 99.0)
	_check("max hp capped at 200", is_equal_approx(big.max_hp(), 200.0) and is_equal_approx(big.hp, 200.0))
	_check("speed capped at 20", is_equal_approx(big.speed(), 20.0))

	var party: Party = Party.new()
	var all_added: bool = true
	for i: int in 4:
		var added: bool = party.add_member(_make(registry, StringName("unit_%d" % i), 10.0, 5.0))
		all_added = all_added and added
	_check("four members fit", all_added and party.members.size() == 4)
	_check("fifth member rejected", not party.add_member(_make(registry, &"extra", 10.0, 5.0)))
	_check("party not defeated at start", not party.is_defeated())
	for member: CombatantState in party.members:
		member.take_damage(999.0)
	_check("party defeated when all down", party.is_defeated() and party.living_members().is_empty())

	print("M4.1 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
