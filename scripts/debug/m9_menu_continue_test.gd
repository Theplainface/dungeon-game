extends SceneTree
## Isolated run-slot tests. Menu initialization reads/applies existing settings.

const Menu = preload("res://scripts/menu/menu_preview.gd")
const Host = preload("res://scripts/menu/menu_mode_host.gd")
const Store = preload("res://scripts/menu/menu_run_save_store.gd")
const Envelope = preload("res://scripts/menu/menu_run_save_data.gd")
var _directory: String
var _path: String
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_directory = "user://m9_menu_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_path = _directory + "/slot.json"
	if FileAccess.file_exists(_directory) or DirAccess.dir_exists_absolute(_directory):
		push_error("Refusing existing test directory.")
		quit(1)
		return
	if DirAccess.make_dir_absolute(_directory) != OK:
		push_error("Could not create isolated directory.")
		quit(1)
		return
	for index: int in range(3):
		await _test_mode(index)
	await _test_failures()
	_clear()
	_check(DirAccess.remove_absolute(_directory) == OK, "isolated directory cleanup")
	print("M9 menu Continue: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _menu() -> Menu:
	var menu: Menu = Menu.new()
	menu.save_path = _path
	root.add_child(menu)
	return menu


func _test_mode(index: int) -> void:
	_clear()
	var source: Host = Host.new()
	source.mode_scene = Menu.MODE_SCENES[index]
	source.mode_id = Envelope.MODE_IDS[index]
	source.save_path = _path
	root.add_child(source)
	await process_frame
	if index == 2:
		source._controller.call("_select", 0)
		source._controller.call("_finish_room")
	var payload: Dictionary = source._controller.call("export_run_state")
	if index < 2:
		payload["facing"] = 1
	var store: Store = Store.new(_path)
	_check(store.write_slot(Envelope.make_envelope(Envelope.MODE_IDS[index], payload))["ok"], "write isolated mode fixture")
	source.free()
	await process_frame
	var before: PackedByteArray = FileAccess.get_file_as_bytes(_path)
	var menu: Menu = _menu()
	await process_frame
	menu._index = (index + 1) % 3
	var selected: int = menu._index
	menu._continue_button.pressed.emit()
	_check(is_instance_valid(menu._active_mode), "Continue opens saved session")
	if is_instance_valid(menu._active_mode):
		var host: Host = menu._active_mode
		_check(host.mode_id == Envelope.MODE_IDS[index], "saved mode wins over panorama selection")
		_check(host.save_path == _path, "loaded host receives isolated path")
		var restored: Dictionary = host._controller.call("export_run_state")
		_check(Store.json_values_equal(restored, payload), "menu restores saved payload")
		_check(not host.start_suspended and not host._viewport.gui_disable_input, "loaded session activated")
		_check(not menu._canvas.visible and menu._mode_layer.visible, "menu hides and session layer shows")
		menu._continue_saved_run()
		_check(menu._active_mode == host, "repeated Continue does not replace active session")
		host._ask_return()
		host._return_prompt.hide()
		host._return_prompt.confirmed.emit()
		await process_frame
		await process_frame
		_check(not is_instance_valid(menu._active_mode) and menu._canvas.visible and menu._camera.current, "Discard returns to menu")
	_check(FileAccess.get_file_as_bytes(_path) == before, "Continue and Discard preserve disk bytes")
	menu._enter_mode()
	_check(is_instance_valid(menu._active_mode), "new session remains available")
	if is_instance_valid(menu._active_mode):
		_check(menu._active_mode.mode_id == Envelope.MODE_IDS[selected] and menu._active_mode.save_path == _path, "new session uses selected mode and isolated path")
	_check(FileAccess.get_file_as_bytes(_path) == before, "new session does not overwrite disk")
	menu.free()
	await process_frame


func _test_failures() -> void:
	_clear()
	await _expect_error("missing save")
	var texts: PackedStringArray = ["{broken", "{}", JSON.stringify({"format": Envelope.FORMAT_ID, "version": 999, "mode": "adventure", "payload": {}}), JSON.stringify({"format": Envelope.FORMAT_ID, "version": 1, "mode": "unknown", "payload": {}})]
	for text: String in texts:
		_write(_path, text)
		await _expect_error("invalid disk envelope")
	for mode_id: String in Envelope.MODE_IDS:
		_write(_path, JSON.stringify(Envelope.make_envelope(mode_id, {})))
		await _expect_error("invalid mode payload")
	_clear()
	_write(_path + ".bak", "preserve backup")
	await _expect_error("recovery required")
	_check(FileAccess.get_file_as_string(_path + ".bak") == "preserve backup", "backup preserved without recovery")


func _expect_error(label: String) -> void:
	var existed: bool = FileAccess.file_exists(_path)
	var before: PackedByteArray = FileAccess.get_file_as_bytes(_path) if existed else PackedByteArray()
	var menu: Menu = _menu()
	await process_frame
	var children: int = menu.get_child_count()
	menu._continue_button.pressed.emit()
	_check(menu._load_error.visible and not menu._load_error.dialog_text.is_empty(), label + " explained")
	_check(not is_instance_valid(menu._active_mode) and menu._mode_layer == null, label + " no active session")
	_check(menu._canvas.visible and menu._camera.current, label + " menu retained")
	_check(menu.get_child_count() == children, label + " no candidate layer leaked")
	_check(FileAccess.file_exists(_path) == existed, label + " slot existence unchanged")
	if existed:
		_check(FileAccess.get_file_as_bytes(_path) == before, label + " disk bytes preserved")
	menu._enter_mode()
	_check(not is_instance_valid(menu._active_mode), label + " error modal blocks new entry")
	menu._load_error.hide()
	menu._enter_mode()
	_check(is_instance_valid(menu._active_mode), label + " fresh entry works after dismissal")
	menu.free()
	await process_frame


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		_check(false, "open isolated fixture")
		return
	file.store_string(text)
	file.close()


func _clear() -> void:
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(_path + suffix):
			_check(DirAccess.remove_absolute(_path + suffix) == OK, "isolated fixture cleanup")


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
