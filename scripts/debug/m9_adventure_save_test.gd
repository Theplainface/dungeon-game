extends SceneTree

const Adventure = preload("res://scripts/adventure/adventure_introduction.gd")
const Layout = preload("res://scripts/adventure/adventure_introduction_layout.gd")

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var adventure = Adventure.new()
	root.add_child(adventure)
	var player: GridPlayer = adventure.get_node("GridPlayer") as GridPlayer
	player.set_process(false)
	_check(adventure.can_save_run(), "initial state settled")
	_check(adventure.export_run_state() == {"cell": [4, 5], "facing": 0}, "initial export")
	for facing: int in range(GridPlayer.FACING_COUNT):
		var payload: Dictionary = {"cell": [3, 4], "facing": facing}
		var decoded: Variant = JSON.parse_string(JSON.stringify(payload))
		_check(Adventure.validate_run_state(decoded).is_empty(), "JSON payload accepted")
		_check(adventure.restore_run_state(decoded), "valid restore")
		_check(player.cell == Vector2i(3, 4) and int(player.facing) == facing, "restored logical state")
		_check(player.position.is_equal_approx(Layout.cell_to_world(Vector2i(3, 4))), "restored world position")
		_check(player.basis.is_equal_approx(Basis(Vector3.UP, -facing * PI / 2.0)), "restored orientation")
		_check(adventure.export_run_state() == payload, "export after restore")
	var invalid_states: Array = [null, [], true, {}, {"cell": [3, 4]}, {"facing": 0}, {"cell": [3, 4], "facing": 0, "extra": true}]
	for coordinates: Variant in [null, "3,4", [], [3], [3, 4, 5], [true, 4], [3.5, 4], [NAN, 4], [INF, 4], [-1, 4], [99, 4], [3, -1], [3, 99], [0, 0], [1, 1], [4, 2]]:
		invalid_states.append({"cell": coordinates, "facing": 0})
	for facing: Variant in [null, true, "0", -1, 4, 0.5, NAN, INF]:
		invalid_states.append({"cell": [3, 4], "facing": facing})
	for invalid: Variant in invalid_states:
		var before: Dictionary = adventure.export_run_state()
		var transform_before: Transform3D = player.transform
		_check(not Adventure.validate_run_state(invalid).is_empty(), "invalid state rejected")
		_check(not adventure.restore_run_state(invalid), "invalid restore refused")
		_check(adventure.export_run_state() == before and player.transform == transform_before, "rejection leaves player unchanged")
	_check(adventure.restore_run_state({"cell": [4, 5], "facing": 0}), "reset before movement")
	player.try_step(GridPlayer.OFFSET_FORWARD)
	_check_busy(adventure, player, "movement")
	await player.stepped
	_check(adventure.can_save_run() and player.cell == Vector2i(4, 4), "movement settles")
	player.turn(1)
	_check_busy(adventure, player, "turn")
	await player.turned
	_check(adventure.can_save_run() and player.facing == GridPlayer.Facing.EAST, "turn settles")
	var preview = Adventure.new()
	preview.background_preview = true
	root.add_child(preview)
	_check(not preview.can_save_run(), "preview cannot save")
	_check(preview.export_run_state().is_empty(), "preview export empty")
	_check(not preview.restore_run_state({"cell": [4, 5], "facing": 0}), "preview cannot restore")
	preview.queue_free()
	adventure.queue_free()
	await process_frame
	print("M9 Adventure save: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check_busy(adventure: Node3D, player: GridPlayer, label: String) -> void:
	var before: Transform3D = player.transform
	var cell_before: Vector2i = player.cell
	var facing_before: GridPlayer.Facing = player.facing
	_check(player.is_busy(), label + " busy")
	_check(not adventure.can_save_run(), label + " cannot save")
	_check(adventure.export_run_state().is_empty(), label + " export refused")
	_check(not adventure.restore_run_state({"cell": [2, 3], "facing": 2}), label + " restore refused")
	_check(player.transform == before and player.cell == cell_before and player.facing == facing_before, label + " rejection unchanged")


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
