extends SceneTree
## Isolated host integration checks. Never uses the real run slot.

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
var _returns: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_directory = "user://m9_host_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_path = _directory + "/slot.json"
	if FileAccess.file_exists(_directory) or DirAccess.dir_exists_absolute(_directory):
		push_error("Refusing an existing test directory.")
		quit(1)
		return
	if DirAccess.make_dir_absolute(_directory) != OK:
		push_error("Could not create isolated test directory.")
		quit(1)
		return
	for index: int in range(SCENES.size()):
		await _test_mode(index)
	await _test_errors()
	_clear_slot()
	_check(DirAccess.remove_absolute(_directory) == OK, "isolated directory cleanup")
	print("M9 mode host save: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _make_host(index: int) -> Host:
	var host: Host = Host.new()
	host.mode_scene = SCENES[index]
	host.mode_id = Envelope.MODE_IDS[index]
	host.save_path = _path
	host.return_requested.connect(_on_return)
	root.add_child(host)
	return host


func _on_return() -> void:
	_returns += 1


func _test_mode(index: int) -> void:
	_clear_slot()
	_returns = 0
	var host: Host = _make_host(index)
	await process_frame
	var label: String = Envelope.MODE_IDS[index]
	_check(host._can_save(), label + " ready to save")
	host._ask_return()
	_check(host._return_prompt.visible and not host._save_button.disabled, label + " return prompt offers save")
	_check(host._viewport.process_mode == Node.PROCESS_MODE_DISABLED and host._viewport.gui_disable_input, label + " session paused")
	_check(not FileAccess.file_exists(_path), label + " opening prompt does not autosave")
	host._return_prompt.hide()
	host._return_prompt.canceled.emit()
	_check(host._viewport.process_mode == Node.PROCESS_MODE_INHERIT and not host._viewport.gui_disable_input, label + " Resume unpauses")
	_check(_returns == 0 and not FileAccess.file_exists(_path), label + " Resume neither saves nor returns")
	var payload: Dictionary = host._controller.call("export_run_state")
	host._ask_return()
	host._return_prompt.custom_action.emit(&"save")
	var store: Store = Store.new(_path)
	var saved: Dictionary = store.read_slot()
	_check(saved["ok"], label + " save readable")
	if saved["ok"]:
		_check(saved["envelope"]["mode"] == label, label + " correct mode ID")
		_check(Store.json_values_equal(saved["envelope"]["payload"], payload), label + " payload round trip")
	_check(_returns == 1, label + " successful save returns once")
	host._confirm_return()
	_check(_returns == 1, label + " duplicate return suppressed")
	host.free()
	await process_frame
	_returns = 0
	host = _make_host(index)
	await process_frame
	var before: PackedByteArray = FileAccess.get_file_as_bytes(_path)
	host._ask_return()
	host._return_prompt.custom_action.emit(&"save")
	_check(host._overwrite_prompt.visible and not host._return_prompt.visible, label + " overwrite requires confirmation")
	_check(_returns == 0 and FileAccess.get_file_as_bytes(_path) == before, label + " overwrite prompt preserves disk")
	host._overwrite_prompt.hide()
	host._overwrite_prompt.canceled.emit()
	_check(host._return_prompt.visible and host._viewport.gui_disable_input, label + " overwrite cancel returns to paused prompt")
	_check(FileAccess.get_file_as_bytes(_path) == before, label + " overwrite cancel preserves disk")
	host._return_prompt.hide()
	host._return_prompt.canceled.emit()
	_check(_returns == 0 and FileAccess.get_file_as_bytes(_path) == before, label + " Resume preserves existing slot")
	host._ask_return()
	host._return_prompt.hide()
	host._return_prompt.confirmed.emit()
	_check(_returns == 1 and FileAccess.get_file_as_bytes(_path) == before, label + " Discard preserves existing slot")
	host.free()
	await process_frame
	var sentinel: Dictionary = Envelope.make_envelope("crypt", {"test_marker": "previous slot"})
	_check(store.write_slot(sentinel, true)["ok"], label + " distinct overwrite fixture")
	_returns = 0
	host = _make_host(index)
	await process_frame
	host._ask_return()
	host._return_prompt.custom_action.emit(&"save")
	host._overwrite_prompt.hide()
	host._overwrite_prompt.confirmed.emit()
	saved = store.read_slot()
	_check(_returns == 1 and saved["ok"], label + " confirmed overwrite succeeds")
	if saved["ok"]:
		_check(saved["envelope"]["mode"] == label and not saved["envelope"]["payload"].has("test_marker"), label + " confirmed overwrite replaces fixture")
	host.free()
	await process_frame


func _test_errors() -> void:
	_clear_slot()
	_returns = 0
	var host: Host = _make_host(0)
	await process_frame
	host.mode_id = "invalid"
	host._ask_return()
	_check(host._save_button.disabled, "unknown mode disables Save")
	host._save_and_return(false)
	_check(_returns == 0 and not FileAccess.file_exists(_path), "unknown mode cannot write")
	host.mode_id = "adventure"
	host._controller.set("background_preview", true)
	_check(not host._can_save(), "controller guard respected")
	host._save_and_return(false)
	_check(_returns == 0 and not FileAccess.file_exists(_path), "guard rechecked on save")
	host._controller.set("background_preview", false)
	var player: GridPlayer = host._controller.get_node("GridPlayer") as GridPlayer
	var previous_cell: Vector2i = player.cell
	player.cell = Vector2i(-1, -1)
	host._save_and_return(false)
	_check(_returns == 0 and not FileAccess.file_exists(_path), "invalid payload rejected before write")
	player.cell = previous_cell
	var fixture: Dictionary = Envelope.make_envelope("crypt", {"test_marker": "preserve"})
	var store: Store = Store.new(_path)
	_check(store.write_slot(fixture)["ok"], "error-path disk fixture")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(_path)
	var file: FileAccess = FileAccess.open(_path + ".tmp", FileAccess.WRITE)
	if file == null:
		_check(false, "create isolated stale staging fixture")
	else:
		file.store_string("stale")
		file.close()
		host._save_and_return(true)
		_check(_returns == 0 and host._return_prompt.visible, "write failure retains session and prompt")
		_check(host._viewport.gui_disable_input and host._viewport.process_mode == Node.PROCESS_MODE_DISABLED, "write failure remains paused")
		_check(host._return_prompt.dialog_text.begins_with("Save failed:"), "write failure shown")
		_check(FileAccess.get_file_as_bytes(_path) == before, "write failure preserves slot bytes")
		_check(FileAccess.get_file_as_string(_path + ".tmp") == "stale", "write failure preserves staging")
		host._return_prompt.hide()
		host._return_prompt.canceled.emit()
		_check(not host._viewport.gui_disable_input and _returns == 0, "Resume works after failed save")
	host.free()
	await process_frame


func _clear_slot() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		var path: String = _path + suffix
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(path) == OK, "remove isolated fixture " + suffix)


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
