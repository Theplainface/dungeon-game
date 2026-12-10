extends SceneTree

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	var definition: StatDefinition = StatDefinition.new()
	definition.id = &"test"
	definition.base_cap = 10.0
	var stat: StatBlock = StatBlock.new(definition)
	stat.set_value(30.0)
	stat.set_cap_bonus(&"bonus", 5.0)
	stat.set_cap_multiplier(&"scale", 0.5)
	var saved: Dictionary = stat.export_run_state()
	var copy: StatBlock = StatBlock.new(definition)
	_check(copy.restore_run_state(JSON.parse_string(JSON.stringify(saved))), "stat JSON restore")
	_check(is_equal_approx(copy.get_cap(), 22.5) and is_equal_approx(copy.get_value(), 22.5), "cap formula restored")
	copy.remove_source(&"bonus")
	copy.remove_source(&"scale")
	copy.set_cap_bonus(&"reveal_raw", 30.0)
	_check(is_equal_approx(copy.get_value(), 30.0), "raw value survives cap and source removal")
	saved["bonuses"]["bonus"] = 999.0
	_check(is_equal_approx(stat.get_cap(), 22.5), "export copy isolation")
	var baseline: Dictionary = copy.export_run_state()
	for invalid: Variant in [null, [], {}, {"value": true, "bonuses": {}, "multipliers": {}}, {"value": NAN, "bonuses": {}, "multipliers": {}}, {"value": 1, "bonuses": {1: 2}, "multipliers": {}}, {"value": 1, "bonuses": {"x": INF}, "multipliers": {}}, {"value": 1, "bonuses": {"a": 1e308, "b": 1e308}, "multipliers": {}}, {"value": 1, "bonuses": {}, "multipliers": {}, "extra": 1}]:
		_check(not copy.restore_run_state(invalid), "invalid stat rejected")
		_check(copy.export_run_state() == baseline, "stat rejection atomic")
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	_check(registry.validate().is_empty(), "registry valid")
	var player: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, registry, {&"max_hp": 60.0, &"speed": 8.0})
	player.hp = 25.0
	player.block = 7.0
	player.get_stat_block(&"max_hp").set_cap_bonus(&"test", 10.0)
	var payload: Dictionary = player.export_run_state()
	_check(player.restore_run_state(JSON.parse_string(JSON.stringify(payload))), "player JSON restore")
	_check(player.hp == 25.0 and player.block == 7.0 and player.speed() == 8.0, "player state preserved")
	_check(player.id == &"warden" and player.team == CombatantState.Team.PLAYER and player.display_name == "Warden", "identity unchanged")
	var before: Dictionary = player.export_run_state()
	for field: String in ["hp", "block"]:
		for bad: Variant in [null, true, "1", -1, NAN, INF]:
			var invalid: Dictionary = before.duplicate(true)
			invalid[field] = bad
			_check(not player.restore_run_state(invalid), "invalid player number")
			_check(player.export_run_state() == before, "player rejection atomic")
	var variants: Array[Dictionary] = []
	var over_hp: Dictionary = before.duplicate(true)
	over_hp["hp"] = 1e6
	variants.append(over_hp)
	var missing: Dictionary = before.duplicate(true)
	missing["stats"].erase("speed")
	variants.append(missing)
	var unknown: Dictionary = before.duplicate(true)
	unknown["stats"]["unknown"] = unknown["stats"]["speed"]
	variants.append(unknown)
	var late_error: Dictionary = before.duplicate(true)
	late_error["stats"]["max_hp"]["value"] = 50.0
	late_error["stats"]["speed"]["value"] = NAN
	variants.append(late_error)
	for invalid: Dictionary in variants:
		_check(not player.restore_run_state(invalid), "invalid player structure or stats")
		_check(player.export_run_state() == before, "no partial stat restoration")
	_check(player.restore_run_state(before), "valid payload restore")
	before["stats"]["speed"]["value"] = 1.0
	_check(player.speed() == 8.0, "restore copy isolation")
	var dead: Dictionary = player.export_run_state()
	dead["hp"] = 0.0
	_check(player.restore_run_state(dead) and not player.is_alive(), "zero HP preserved for defeated run")
	print("M9 player state: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
