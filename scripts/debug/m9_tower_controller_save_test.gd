extends SceneTree

const Controller = preload("res://scripts/spire/spire_controller.gd")
const Run = preload("res://scripts/spire/spire_run.gd")

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var controller: Node3D = Controller.new()
	root.add_child(controller)
	var has_api: bool = controller.has_method("can_save_run") and controller.has_method("export_run_state") and controller.has_method("restore_run_state")
	_check(has_api, "controller save API must exist; missing implementation is not a pass")
	if not has_api:
		controller.queue_free()
		await process_frame
		_finish()
		return
	var player: GridPlayer = controller._room.get_node("GridPlayer") as GridPlayer
	player.set_process(false)
	_check(controller.can_save_run(), "settled controller can save")
	var initial: Dictionary = controller.export_run_state()
	_check(initial.size() == 2 and initial.has_all(["run", "facing"]), "run plus facing payload")
	for facing: int in range(GridPlayer.FACING_COUNT):
		var payload: Dictionary = initial.duplicate(true)
		payload["facing"] = facing
		_check(controller.restore_run_state(JSON.parse_string(JSON.stringify(payload))), "JSON restore all facings")
		player = controller._room.get_node("GridPlayer") as GridPlayer
		player.set_process(false)
		_check(int(player.facing) == facing and player.cell == controller._run.position, "visible and logical state agree")
		_check(player.position.is_equal_approx(controller._room.cell_to_world(player.cell)), "restored world position")
		_check(player.basis.is_equal_approx(Basis(Vector3.UP, -facing * PI / 2.0)), "restored orientation")
		_check(controller.export_run_state() == payload, "controller payload round trip")
	for bad: Variant in [null, [], {}, {"run": initial["run"]}, {"run": {}, "facing": 0}, {"run": initial["run"], "facing": true}, {"run": initial["run"], "facing": -1}, {"run": initial["run"], "facing": 4}, {"run": initial["run"], "facing": NAN}, {"run": initial["run"], "facing": 0, "extra": 1}]:
		var before: Dictionary = controller.export_run_state()
		var room_before: Node3D = controller._room
		var state_before: RefCounted = controller._run
		var transform_before: Transform3D = player.transform
		var hud_before: String = controller._status.text
		_check(not controller.restore_run_state(bad), "invalid controller state refused")
		_check(controller.export_run_state() == before and controller._room == room_before and controller._run == state_before and player.transform == transform_before and controller._status.text == hud_before, "invalid restore leaves model view and HUD unchanged")
	player.turn(1)
	_check_refusal(controller, initial, "turn")
	await player.turned
	_check(controller.can_save_run(), "turn settled")
	var rows: PackedStringArray = controller._run.get_floor_data()["rows"]
	var moved: bool = false
	for offset: int in range(GridPlayer.FACING_COUNT):
		var heading: int = (int(player.facing) + offset) % GridPlayer.FACING_COUNT
		var directions: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
		if not DungeonLayout.is_wall(rows, player.cell + directions[heading]):
			player.try_step(offset)
			_check_refusal(controller, initial, "movement")
			await player.stepped
			moved = true
			break
	_check(moved and controller.can_save_run(), "movement settles and model synchronizes")
	var fixture = Run.new()
	_check(fixture.start(controller._registry, 456), "progress fixture starts")
	var encounter: Vector2i = fixture.get_floor_data()["encounters"][0]
	fixture.position = encounter
	fixture._begin_combat(encounter)
	fixture.combat.outcome = &"victory"
	fixture.finish_combat()
	fixture.player.hp = 25.0
	fixture.checkpoint_active = true
	fixture.return_to_checkpoint()
	var progressed: Dictionary = {"run": fixture.export_run_state(), "facing": 2}
	_check(controller.restore_run_state(progressed), "restore progressed checkpoint fixture")
	player = controller._room.get_node("GridPlayer") as GridPlayer
	player.set_process(false)
	_check(not controller._room._encounter_markers[encounter].visible, "cleared encounter marker hidden")
	_check(controller._room._teleport_marker.scale.is_equal_approx(Vector3(1.5, 1.0, 1.5)), "checkpoint visual restored")
	_check(controller.seed_value == 456 and controller._status.text.contains("456") and controller._status.text.contains("25.0"), "seed and HP HUD refreshed")
	_check(not controller._checkpoint_button.disabled and controller._hud.visible, "checkpoint controls and HUD restored")
	_check(controller._loot_label.text.contains(String(fixture.loot_ids()[0])), "loot HUD refreshed")
	controller._on_checkpoint_pressed()
	_check_refusal(controller, progressed, "checkpoint transition")
	await create_timer(0.4).timeout
	player.set_process(false)
	_check(controller.can_save_run() and player.cell == controller._run.position, "checkpoint transition settled")
	var combat_payload: Dictionary = controller.export_run_state()
	var next_encounter: Vector2i = fixture.get_floor_data()["encounters"][1]
	controller._run.position = next_encounter
	player.place(next_encounter, controller._room.cell_to_world(next_encounter), player.facing)
	controller._run._begin_combat(next_encounter)
	controller._open_combat()
	_check_refusal(controller, combat_payload, "combat")
	controller._run.player.hp = 0.0
	controller._run.combat.outcome = &"defeat"
	controller._on_combat_closed()
	var defeated_payload: Dictionary = controller.export_run_state()
	_check(controller.restore_run_state(defeated_payload), "defeated controller restores")
	player = controller._room.get_node("GridPlayer") as GridPlayer
	_check(not player.is_processing() and controller._checkpoint_button.disabled and not controller._restart_button.disabled and controller._hud.visible, "defeat exploration and controls restored")
	controller.queue_free()
	await process_frame
	_finish()


func _check_refusal(controller: Node3D, payload: Dictionary, label: String) -> void:
	var room_before: Node3D = controller._room
	var run_before: RefCounted = controller._run
	_check(not controller.can_save_run(), label + " not save ready")
	_check(controller.export_run_state().is_empty(), label + " export refused")
	_check(not controller.restore_run_state(payload), label + " restore refused")
	_check(controller._room == room_before and controller._run == run_before, label + " model and view retained")


func _finish() -> void:
	print("M9 Tower controller save: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
