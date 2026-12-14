extends SceneTree
## Isolated pause/settings checks for fresh and continued sessions in all modes.
const Menu = preload("res://scripts/menu/menu_preview.gd")
const Store = preload("res://scripts/menu/menu_run_save_store.gd")
const Envelope = preload("res://scripts/menu/menu_run_save_data.gd")
var _directory: String
var _checks: int = 0
var _failures: int = 0

class TickProbe extends Node:
	var ticks: int = 0
	var inputs: int = 0
	func _process(_delta: float) -> void:
		ticks += 1
	func _input(_event: InputEvent) -> void:
		inputs += 1

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	_directory = "user://m9_pause_settings_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(_directory) or DirAccess.dir_exists_absolute(_directory):
		push_error("Refusing existing fixture directory")
		quit(1)
		return
	if DirAccess.make_dir_absolute(_directory) != OK:
		push_error("Cannot create isolated fixture directory")
		quit(1)
		return
	for index: int in range(3):
		await _exercise(index, false)
		await _exercise(index, true)
	for name: String in ["slot.json", "slot.json.tmp", "slot.json.bak", "settings.cfg"]:
		var path: String = _directory + "/" + name
		if FileAccess.file_exists(path):
			_check(DirAccess.remove_absolute(path) == OK, "fixture cleanup: " + name)
	_check(DirAccess.remove_absolute(_directory) == OK, "fixture directory cleanup")
	print("M9 pause settings: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)

func _bytes(path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(path) if FileAccess.file_exists(path) else PackedByteArray()

func _exercise(index: int, continued: bool) -> void:
	var slot: String = _directory + "/slot.json"
	for suffix: String in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(slot + suffix):
			_check(DirAccess.remove_absolute(slot + suffix) == OK, "reset isolated slot")
	var menu = Menu.new()
	menu.save_path = slot
	root.add_child(menu)
	menu._settings_panel.settings_path = _directory + "/settings.cfg"
	menu._settings.reduced_motion = true
	menu._index = index
	menu._enter_mode()
	await process_frame
	if continued:
		var payload: Dictionary = menu._active_mode._controller.call("export_run_state")
		var store: Store = Store.new(slot)
		_check(store.write_slot(Envelope.make_envelope(Envelope.MODE_IDS[index], payload))["ok"], "create isolated Continue fixture")
		menu._return_to_menu()
		await process_frame
		menu._continue_saved_run()
		await process_frame
	var host = menu._active_mode
	_check(is_instance_valid(host), "host exists")
	if not is_instance_valid(host):
		menu.free()
		return
	var probe: TickProbe = TickProbe.new()
	host._viewport.add_child(probe)
	await process_frame
	var slot_before: PackedByteArray = _bytes(slot)
	for action: String in ["cancel", "escape", "apply"]:
		var label: String = "%s/%s/%s" % [Envelope.MODE_IDS[index], "continued" if continued else "fresh", action]
		host._ask_return()
		_check(not host._settings_button.disabled, label + " Settings available")
		host._return_prompt.custom_action.emit(&"settings")
		await process_frame
		_check(menu._settings_panel.visible and host._settings_open and not host._return_prompt.visible, label + " Settings replaces pause dialog")
		var ticks: int = probe.ticks
		var inputs: int = probe.inputs
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_F8
		key.pressed = true
		host._viewport.push_input(key)
		key = key.duplicate() as InputEventKey
		key.pressed = false
		host._viewport.push_input(key)
		host._resume_mode()
		host._ask_return()
		host._save_and_return(false)
		host._confirm_return()
		await process_frame
		await process_frame
		_check(probe.ticks == ticks and not probe.can_process(), label + " gameplay processing blocked")
		_check(probe.inputs == inputs and host._viewport.gui_disable_input, label + " gameplay input blocked")
		_check(host._viewport.process_mode == Node.PROCESS_MODE_DISABLED and not host._leaving, label + " background actions cannot resume or leave")
		_check(not host._return_prompt.visible and menu._settings_panel.visible, label + " repeated pause request blocked")
		var settings_before: PackedByteArray = _bytes(menu._settings_panel.settings_path)
		menu._settings_panel._muted.button_pressed = not menu._settings.master_muted
		if action == "apply":
			menu._settings_panel.confirmed.emit()
		elif action == "escape":
			var escape: InputEventKey = InputEventKey.new()
			escape.keycode = KEY_ESCAPE
			escape.pressed = true
			menu._settings_panel._input(escape)
		else:
			menu._settings_panel.canceled.emit()
		_check(not host._return_prompt.visible and host._settings_open, label + " deferred handoff remains blocked")
		await process_frame
		_check(not menu._settings_panel.visible and not host._settings_open and host._return_prompt.visible, label + " returns to pause dialog")
		_check(host._viewport.process_mode == Node.PROCESS_MODE_DISABLED and host._viewport.gui_disable_input and probe.ticks == ticks, label + " remains paused after Settings")
		_check(host._return_prompt.get_cancel_button().has_focus(), label + " Resume receives focus")
		_check(_bytes(slot) == slot_before, label + " run slot unchanged")
		if action == "apply":
			_check(FileAccess.file_exists(menu._settings_panel.settings_path), label + " writes only isolated settings")
			_check(MenuSettings.load_saved(menu._settings_panel.settings_path).master_muted == menu._settings.master_muted, label + " applied preferences propagated")
		else:
			_check(_bytes(menu._settings_panel.settings_path) == settings_before, label + " unsaved preferences discarded")
		host._return_prompt.hide()
		host._return_prompt.canceled.emit()
		await process_frame
		await process_frame
		_check(host._viewport.process_mode == Node.PROCESS_MODE_INHERIT and not host._viewport.gui_disable_input and probe.ticks > ticks, label + " explicit Resume restores processing and input")
	await _failed_apply(menu, host, probe, slot_before)
	menu.free()
	await process_frame

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)

func _preferences(settings: MenuSettings) -> Array:
	return [settings.master_volume, settings.master_muted, settings.fullscreen, settings.reduced_motion]

func _runtime_preferences() -> Array:
	var bus: int = AudioServer.get_bus_index("Master")
	return [AudioServer.get_bus_volume_linear(bus), AudioServer.is_bus_mute(bus), DisplayServer.window_get_mode()]

func _failed_apply(menu, host, probe: TickProbe, slot_before: PackedByteArray) -> void:
	var settings_path: String = menu._settings_panel.settings_path
	for recovery: String in ["cancel", "retry"]:
		var before: Array = _preferences(menu._settings)
		var runtime_before: Array = _runtime_preferences()
		var bytes_before: PackedByteArray = _bytes(settings_path)
		var label: String = "failed Apply/%s/%s" % [host.mode_id, recovery]
		host._ask_return()
		host._return_prompt.custom_action.emit(&"settings")
		await process_frame
		menu._settings_panel.settings_path = _directory
		menu._settings_panel._volume.value = 31.0 if menu._settings_panel._volume.value != 31.0 else 62.0
		menu._settings_panel._muted.button_pressed = not menu._settings.master_muted
		menu._settings_panel._reduced_motion.button_pressed = not menu._settings.reduced_motion
		var ticks: int = probe.ticks
		var inputs: int = probe.inputs
		menu._settings_panel.confirmed.emit()
		_check(menu._settings_panel.visible and host._settings_open and not host._return_prompt.visible, label + " stays in Settings")
		_check(menu._settings_panel._error_label.text.begins_with("Could not save settings:"), label + " reports save error")
		_check(menu._settings_panel._pending != null, label + " retains pending edits")
		_check(_preferences(menu._settings) == before and _runtime_preferences() == runtime_before, label + " applied preferences unchanged")
		_check(_bytes(settings_path) == bytes_before, label + " existing fixture unchanged")
		host._resume_mode()
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_F10
		key.pressed = true
		host._input(key)
		key.keycode = KEY_F8
		host._viewport.push_input(key)
		key = key.duplicate() as InputEventKey
		key.pressed = false
		host._viewport.push_input(key)
		await process_frame
		await process_frame
		_check(host._viewport.process_mode == Node.PROCESS_MODE_DISABLED and host._viewport.gui_disable_input and probe.ticks == ticks and probe.inputs == inputs, label + " gameplay stays blocked")
		_check(menu._settings_panel.visible and not host._return_prompt.visible, label + " F10 cannot replace error dialog")
		menu._settings_panel.settings_path = settings_path
		if recovery == "retry":
			menu._settings_panel.confirmed.emit()
		else:
			menu._settings_panel.canceled.emit()
		_check(host._settings_open and not host._return_prompt.visible, label + " safe deferred handoff")
		await process_frame
		_check(not menu._settings_panel.visible and not host._settings_open and host._return_prompt.visible, label + " returns to pause dialog")
		_check(probe.ticks == ticks and host._viewport.gui_disable_input and host._viewport.process_mode == Node.PROCESS_MODE_DISABLED, label + " recovery does not resume")
		_check(host._return_prompt.get_cancel_button().has_focus(), label + " Resume focused")
		if recovery == "retry":
			_check(_preferences(MenuSettings.load_saved(settings_path)) == _preferences(menu._settings) and _preferences(menu._settings) != before, label + " retry saves and applies pending edits")
		else:
			_check(_bytes(settings_path) == bytes_before and _preferences(menu._settings) == before and _runtime_preferences() == runtime_before, label + " Cancel discards failed edits")
		_check(_bytes(menu.save_path) == slot_before, label + " run slot unchanged")
		host._return_prompt.hide()
		host._return_prompt.canceled.emit()
		await process_frame
		await process_frame
		_check(probe.ticks > ticks and host._viewport.process_mode == Node.PROCESS_MODE_INHERIT and not host._viewport.gui_disable_input, label + " explicit Resume works after recovery")
