extends SceneTree
## Uses only a unique test directory, never the real save slot.

const Host = preload("res://scripts/menu/menu_mode_host.gd")
const Store = preload("res://scripts/menu/menu_run_save_store.gd")
const Envelope = preload("res://scripts/menu/menu_run_save_data.gd")
const SCENES: Array[PackedScene] = [
	preload("res://scenes/adventure/adventure_introduction.tscn"),
	preload("res://scenes/spire/spire_prototype.tscn"),
	preload("res://scenes/debug/crypt_route_debug.tscn")
]
var _directory: String
var _path: String
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_directory = "user://m9_restore_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_path = _directory + "/slot.json"
	if FileAccess.file_exists(_directory) or DirAccess.dir_exists_absolute(_directory):
		push_error("Refusing existing test directory.")
		quit(1)
		return
	if DirAccess.make_dir_absolute(_directory) != OK:
		push_error("Could not create isolated directory.")
		quit(1)
		return
	for index: int in range(SCENES.size()):
		await _test_mode(index)
	await _test_guards()
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(_path + suffix):
			_check(DirAccess.remove_absolute(_path + suffix) == OK, "isolated file cleanup")
	_check(DirAccess.remove_absolute(_directory) == OK, "isolated directory cleanup")
	print("M9 mode host restore: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _host(index: int, suspended: bool) -> Host:
	var host: Host = Host.new()
	host.mode_scene = SCENES[index]
	host.mode_id = Envelope.MODE_IDS[index]
	host.save_path = _path
	host.start_suspended = suspended
	root.add_child(host)
	return host


func _blocked(host: Host) -> bool:
	return host.start_suspended and host._viewport.gui_disable_input and host._viewport.process_mode == Node.PROCESS_MODE_DISABLED


func _test_mode(index: int) -> void:
	var source: Host = _host(index, false)
	await process_frame
	if index == 2:
		source._controller.call("_select", 0)
		source._controller.call("_finish_room")
	var payload: Dictionary = source._controller.call("export_run_state")
	if index < 2:
		payload["facing"] = 1
	var envelope: Dictionary = Envelope.make_envelope(Envelope.MODE_IDS[index], payload)
	var store: Store = Store.new(_path)
	_check(store.write_slot(envelope, true)["ok"], "write isolated mode fixture")
	source.free()
	await process_frame
	var disk_before: PackedByteArray = FileAccess.get_file_as_bytes(_path)
	var read: Dictionary = store.read_slot()
	_check(read["ok"], "read mode fixture")
	if not read["ok"]:
		return
	var host: Host = _host(index, true)
	await process_frame
	var before: Dictionary = host._controller.call("export_run_state")
	_check(not Store.json_values_equal(before, payload), "fixture differs from fresh mode")
	_check(_blocked(host), "candidate starts suspended")
	_check(not host.activate_loaded_run(), "activation before restoration rejected")
	host._resume_mode()
	host._ask_return()
	_check(_blocked(host) and not host._return_prompt.visible and not host._can_save(), "Resume return and Save cannot bypass suspension")
	var result: Dictionary = host.restore_saved_run(read["envelope"])
	_check(result["ok"], "restore mode: " + JSON.stringify(result))
	_check(_blocked(host), "successful restoration remains suspended")
	var restored: Dictionary = host._controller.call("export_run_state")
	_check(Store.json_values_equal(restored, payload), "restored payload matches disk")
	_check(not host.restore_saved_run(read["envelope"])["ok"], "duplicate restoration rejected")
	_check(host.activate_loaded_run(), "explicit activation succeeds")
	_check(not host.start_suspended and not host._viewport.gui_disable_input and host._viewport.process_mode == Node.PROCESS_MODE_INHERIT, "activation enables gameplay")
	_check(not host.activate_loaded_run(), "duplicate activation rejected")
	_check(not host.restore_saved_run(read["envelope"])["ok"], "active session cannot be replaced by restore")
	_check(FileAccess.get_file_as_bytes(_path) == disk_before, "loading does not rewrite or consume slot")
	host.free()
	await process_frame
	var invalid_values: Array = [null, {}, Envelope.make_envelope(Envelope.MODE_IDS[(index + 1) % 3], payload), Envelope.make_envelope(Envelope.MODE_IDS[index], {})]
	for invalid: Variant in invalid_values:
		host = _host(index, true)
		await process_frame
		before = host._controller.call("export_run_state")
		result = host.restore_saved_run(invalid)
		_check(not result["ok"] and not String(result["error"]).is_empty(), "invalid load returns error")
		restored = host._controller.call("export_run_state")
		_check(Store.json_values_equal(before, restored), "invalid load leaves candidate state unchanged")
		_check(not host.activate_loaded_run() and _blocked(host), "failed candidate cannot activate")
		host._resume_mode()
		_check(_blocked(host), "failed candidate cannot Resume")
		_check(FileAccess.get_file_as_bytes(_path) == disk_before, "failed load preserves disk bytes")
		host.free()
		await process_frame


func _test_guards() -> void:
	var host: Host = Host.new()
	host.start_suspended = true
	_check(not host.restore_saved_run({})["ok"] and not host.activate_loaded_run(), "unready host rejects restore and activation")
	host.free()
	host = _host(0, false)
	await process_frame
	var payload: Dictionary = host._controller.call("export_run_state")
	var envelope: Dictionary = Envelope.make_envelope("adventure", payload)
	_check(not host.restore_saved_run(envelope)["ok"], "ordinary fresh host rejects restoration")
	host.free()
	await process_frame
	host = _host(0, true)
	await process_frame
	host._controller.set("background_preview", true)
	var result: Dictionary = host.restore_saved_run(envelope)
	_check(not result["ok"] and not String(result["error"]).is_empty(), "controller restore refusal reported")
	_check(_blocked(host) and not host.activate_loaded_run(), "controller refusal cannot activate")
	host.free()
	await process_frame


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
