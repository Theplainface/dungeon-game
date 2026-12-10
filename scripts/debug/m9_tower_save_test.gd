extends SceneTree

const Run = preload("res://scripts/spire/spire_run.gd")

var _checks: int = 0
var _failures: int = 0
var _registry: ContentRegistry = ContentRegistry.new()


func _initialize() -> void:
	_registry.load_all()
	_check(_registry.validate().is_empty(), "registry valid")
	var empty = Run.new()
	_check(not empty.can_save_run() and empty.export_run_state().is_empty(), "unstarted run refuses export")
	for seed_value: int in [0, 123, -1, 9223372036854775807, -9223372036854775807 - 1]:
		var seeded = Run.new()
		_check(seeded.start(_registry, seed_value), "seeded run starts")
		_round_trip(seeded, "fresh seed")
	var run = Run.new()
	_check(run.start(_registry, 123), "run starts")
	var initial: Dictionary = run.export_run_state()
	for root_value: Variant in [null, [], true, "save", {}]:
		_reject(run, root_value, "invalid root")
	for field: String in initial:
		var missing: Dictionary = initial.duplicate(true)
		missing.erase(field)
		_reject(run, missing, "missing field")
	var bad_values: Dictionary = {"seed": [null, 123, true, "", "01", "+1", "1.5", "9223372036854775808", "-9223372036854775809"], "floor_id": [null, true, "unknown"], "floor_number": [null, true, 0, 2, 1.5, NAN, INF], "position": [null, [], [1], [1, 2, 3], [true, 2], [1.5, 2], [NAN, 2], [-1, 2], [999, 2], [0, 0]], "player": [null, {}], "cleared": [null, {}, [[0, 0]]], "loot": [null, {}, ["unknown"]], "checkpoint_active": [null, 0, "true"], "defeated": [null, 0, true]}
	for field: String in bad_values:
		for bad: Variant in bad_values[field]:
			var invalid: Dictionary = initial.duplicate(true)
			invalid[field] = bad
			_reject(run, invalid, "invalid " + field)
	var extra: Dictionary = initial.duplicate(true)
	extra["extra"] = true
	_reject(run, extra, "unexpected field")
	var floor_data: Dictionary = run.get_floor_data()
	var encounter: Vector2i = floor_data["encounters"][0]
	_enter_encounter(run, encounter)
	_check(run.combat != null, "combat started")
	if run.combat == null:
		quit(1)
		return
	var combat_before: CombatSession = run.combat
	var player_before: CombatantState = run.player
	var position_before: Vector2i = run.position
	_check(not run.can_save_run() and run.export_run_state().is_empty(), "combat export refused")
	_check(not run.restore_run_state(_registry, initial), "combat restore refused")
	_check(run.combat == combat_before and run.player == player_before and run.position == position_before, "combat refusal unchanged")
	# Inject outcomes to isolate serialization from combat balance.
	run.combat.outcome = &"victory"
	_check(run.finish_combat() == &"victory", "finish victory")
	_check(run.cleared_cells().size() == 1 and run.loot_ids().size() == 1, "victory records progress")
	run.player.hp = 25.0
	run.player.get_stat_block(&"speed").set_cap_bonus(&"save_test", 3.0)
	_round_trip(run, "cleared encounter and player state")
	var progressed: Dictionary = run.export_run_state()
	var duplicate_clear: Dictionary = progressed.duplicate(true)
	duplicate_clear["cleared"].append(duplicate_clear["cleared"][0].duplicate())
	duplicate_clear["loot"].append(duplicate_clear["loot"][0])
	_reject(run, duplicate_clear, "duplicate cleared encounter")
	var wrong_loot: Dictionary = progressed.duplicate(true)
	wrong_loot["loot"][0] = "not_the_expected_drop"
	_reject(run, wrong_loot, "wrong deterministic loot")
	var no_clear: Dictionary = initial.duplicate(true)
	no_clear["position"] = [encounter.x, encounter.y]
	_reject(run, no_clear, "living player on uncleared encounter")
	var teleport: Vector2i = floor_data["teleport"]
	run.checkpoint_active = true
	_check(run.return_to_checkpoint() and run.position == teleport, "checkpoint return")
	_round_trip(run, "active checkpoint")
	var inactive_checkpoint: Dictionary = run.export_run_state()
	inactive_checkpoint["checkpoint_active"] = false
	_reject(run, inactive_checkpoint, "inactive checkpoint at teleport")
	var next_encounter: Vector2i = floor_data["encounters"][1]
	_enter_encounter(run, next_encounter)
	if run.combat == null:
		_check(false, "second combat starts")
		quit(1)
		return
	run.player.hp = 0.0
	run.combat.outcome = &"defeat"
	_check(run.finish_combat() == &"defeat", "finish defeat")
	_round_trip(run, "defeated run")
	_check(run.loot_ids().size() == 1, "defeat grants no extra loot")
	var false_defeat: Dictionary = run.export_run_state()
	false_defeat["defeated"] = false
	_reject(run, false_defeat, "zero HP without defeat")
	print("M9 Tower save: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _enter_encounter(run: RefCounted, cell: Vector2i) -> void:
	var data: Dictionary = run.get_floor_data()
	var rows: PackedStringArray = data["rows"]
	for offset: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not DungeonLayout.is_wall(rows, cell + offset):
			run.position = cell + offset
			_check(run.move_to(cell), "enter encounter through movement API")
			return
	_check(false, "encounter has walkable neighbor")


func _round_trip(run: RefCounted, label: String) -> void:
	var saved: Dictionary = run.export_run_state()
	var decoded: Variant = JSON.parse_string(JSON.stringify(saved))
	var restored = Run.new()
	_check(restored.validate_run_state(_registry, decoded).is_empty(), label + " validates")
	_check(restored.restore_run_state(_registry, decoded), label + " restores")
	_check(restored.export_run_state() == saved, label + " payload round trip")
	_check(restored.get_floor_data() == run.get_floor_data(), label + " regenerated floor")
	_check(restored.player != run.player, label + " independent player")
	decoded["player"]["hp"] = -1.0
	_check(restored.export_run_state() == saved, label + " input copy isolation")
	saved["position"][0] = -999
	_check(run.position.x != -999, label + " export copy isolation")


func _reject(run: RefCounted, invalid: Variant, label: String) -> void:
	var before: Dictionary = run.export_run_state()
	var player_before: CombatantState = run.player
	var floor_before: Dictionary = run.get_floor_data()
	_check(not run.validate_run_state(_registry, invalid).is_empty(), label + " validation")
	_check(not run.restore_run_state(_registry, invalid), label + " restore refused")
	_check(run.export_run_state() == before and run.player == player_before and run.get_floor_data() == floor_before, label + " atomic rejection")


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
