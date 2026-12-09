@tool
extends EditorScript

const SpireRun = preload("res://scripts/spire/spire_run.gd")
const DIRECTIONS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var _checks: int = 0
var _failures: int = 0


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _path(rows: PackedStringArray, start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var parents: Dictionary[Vector2i, Vector2i] = {start: start}
	var pending: Array[Vector2i] = [start]
	var cursor: int = 0
	while cursor < pending.size() and not parents.has(goal):
		var cell: Vector2i = pending[cursor]
		cursor += 1
		for direction: Vector2i in DIRECTIONS:
			var neighbor: Vector2i = cell + direction
			if not DungeonLayout.is_wall(rows, neighbor) and not parents.has(neighbor):
				parents[neighbor] = cell
				pending.append(neighbor)
	var result: Array[Vector2i] = []
	if not parents.has(goal):
		return result
	var path_cell: Vector2i = goal
	while path_cell != start:
		result.push_front(path_cell)
		path_cell = parents[path_cell]
	return result


func _reach_encounter(run: SpireRun) -> bool:
	var data: Dictionary = run.get_floor_data()
	for target: Vector2i in data["encounters"]:
		if target in run.cleared_cells():
			continue
		for cell: Vector2i in _path(data["rows"], run.position, target):
			if not run.move_to(cell):
				return false
			if run.combat != null:
				return true
	return false


func _win(run: SpireRun) -> bool:
	if run.combat == null:
		return false
	for action: int in range(100):
		if run.combat.outcome != &"":
			break
		run.combat.wheel_strike()
	return run.finish_combat() == &"victory"


func _run() -> void:
	_checks = 0
	_failures = 0
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	var run: SpireRun = SpireRun.new()
	_check(not run.move_to(Vector2i.ZERO), "movement before start rejected")
	_check(not run.return_to_checkpoint(), "inactive checkpoint rejected")
	_check(not run.start(null, 123), "null registry rejected")
	_check(run.start(registry, 123), "registered run starts")
	var original: Dictionary = run.get_floor_data()
	_check(run.position == original["start"] and is_equal_approx(run.player.hp, 60.0), "start position and initial hp set")
	_check(not run.move_to(run.position) and not run.move_to(Vector2i(-1, -1)), "stationary and distant moves rejected")
	_check(run.finish_combat() == &"", "no combat cannot finish")
	_check(_reach_encounter(run), "walking into encounter creates real combat")
	if run.combat == null:
		return
	_check(run.combat.wheel.tile_count() == 6, "Spire combat wheel enabled")
	_check(run.combat.party.members[0] == run.player, "combat uses persistent player instance")
	_check(not run.move_to(run.position + Vector2i.RIGHT), "exploration blocked during combat")
	_check(run.finish_combat() == &"", "unfinished combat cannot resolve")
	_check(_win(run), "real strike actions can win encounter")
	_check(run.cleared_cells().size() == 1 and run.loot_ids().size() == 1, "victory clears one encounter and awards one loot result")
	_check(registry.has_item(run.loot_ids()[0]), "loot result resolves to content")
	_check(run.player.hp < 60.0 and run.player.hp > 0.0, "damage retained after victory")
	_check(run.finish_combat() == &"" and run.loot_ids().size() == 1, "duplicate completion cannot award more loot")
	var damaged_hp: float = run.player.hp
	run.player.block = 99.0
	_check(_reach_encounter(run), "second encounter starts")
	_check(is_equal_approx(run.player.hp, damaged_hp), "hp carries into next fight")
	_check(is_zero_approx(run.player.block), "temporary block cleared at next fight")
	# Fixture-only healing permits traversal independent of combat balance.
	run.player.hp = run.player.max_hp()
	_check(_win(run), "second real combat resolves")
	var data: Dictionary = run.get_floor_data()
	var reached: bool = true
	for cell: Vector2i in _path(data["rows"], run.position, data["teleport"]):
		reached = run.move_to(cell) and reached
		if run.combat != null:
			run.player.hp = run.player.max_hp()
			reached = _win(run) and reached
	_check(reached and run.checkpoint_active, "walking to teleport activates checkpoint")
	var cleared_before: Array[Vector2i] = run.cleared_cells()
	var loot_before: Array[StringName] = run.loot_ids()
	_check(run.return_to_checkpoint(), "active checkpoint return succeeds")
	_check(run.position == data["teleport"] and run.get_floor_data() == original, "checkpoint retains original floor")
	_check(run.cleared_cells() == cleared_before and run.loot_ids() == loot_before, "checkpoint preserves cleared encounters and loot")
	var snapshot: Dictionary = run.get_floor_data()
	snapshot["rows"][0] = "tampered"
	_check(run.get_floor_data() == original, "floor snapshot independent")
	_check(not run.start(registry, 0, &"missing") and run.get_floor_data() == original, "invalid restart preserves floor")
	_check(run.start(registry, 123), "restart succeeds")
	_check(run.get_floor_data() == original and run.loot_ids().is_empty() and run.cleared_cells().is_empty() and not run.checkpoint_active, "restart reproduces geometry and resets progress")
	_check(_reach_encounter(run), "defeat fixture enters combat")
	run.player.hp = 0.0
	run.combat.wheel_guard()
	_check(run.finish_combat() == &"defeat" and run.defeated, "real combat outcome ends defeated run")
	_check(run.loot_ids().is_empty() and run.cleared_cells().is_empty(), "defeat awards no loot or clear")
	_check(not run.move_to(run.position + Vector2i.RIGHT) and not run.return_to_checkpoint(), "defeated run blocks exploration and checkpoint return")
	print("M7.4 result: %d checks, %d failures" % [_checks, _failures])
