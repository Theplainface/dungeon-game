extends Control
## Menu-owned prototype session. Standalone mode scenes remain unchanged.

signal return_requested
signal settings_requested

const Store = preload("res://scripts/menu/menu_run_save_store.gd")
const Envelope = preload("res://scripts/menu/menu_run_save_data.gd")

var mode_scene: PackedScene
var mode_id: String = ""
var save_path: String = Store.DEFAULT_PATH
var start_suspended: bool = false
var _restore_complete: bool = false
var _controller: Node
var _viewport: SubViewport
var _return_prompt: ConfirmationDialog
var _overwrite_prompt: ConfirmationDialog
var _warning_prompt: AcceptDialog
var _save_button: Button
var _leaving: bool = false
var _settings_open: bool = false
var _settings_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var container: SubViewportContainer = SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(maxi(1, int(size.x)), maxi(1, int(size.y)))
	_viewport.own_world_3d = true
	_viewport.world_2d = World2D.new()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if start_suspended:
		_viewport.process_mode = Node.PROCESS_MODE_DISABLED
		_viewport.gui_disable_input = true
	container.add_child(_viewport)
	if mode_scene == null:
		push_error("Menu mode host requires a scene.")
		return_requested.emit.call_deferred()
		return
	_controller = mode_scene.instantiate()
	_viewport.add_child(_controller)
	var overlay: CanvasLayer = CanvasLayer.new()
	overlay.layer = 100
	add_child(overlay)
	var controls: Control = Control.new()
	controls.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(controls)
	var back: Button = Button.new()
	back.text = "Return to menu (F10)"
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -240.0
	back.offset_right = -12.0
	back.offset_top = 12.0
	back.offset_bottom = 48.0
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(_ask_return)
	controls.add_child(back)
	_return_prompt = ConfirmationDialog.new()
	_return_prompt.title = "Return to menu?"
	_return_prompt.ok_button_text = "Discard and return"
	_return_prompt.cancel_button_text = "Resume"
	_return_prompt.exclusive = true
	_return_prompt.confirmed.connect(_confirm_return)
	_return_prompt.canceled.connect(_resume_mode)
	_save_button = _return_prompt.add_button("Save and return", false, "save")
	_settings_button = _return_prompt.add_button("Settings", false, "settings")
	_return_prompt.custom_action.connect(_on_return_action)
	add_child(_return_prompt)
	_overwrite_prompt = ConfirmationDialog.new()
	_overwrite_prompt.title = "Replace saved run?"
	_overwrite_prompt.dialog_text = "Replace the shared local run slot with this session?\nThe previous saved run will be replaced, even if it belongs to another mode."
	_overwrite_prompt.ok_button_text = "Overwrite and return"
	_overwrite_prompt.cancel_button_text = "Back"
	_overwrite_prompt.exclusive = true
	_overwrite_prompt.confirmed.connect(_save_and_return.bind(true))
	_overwrite_prompt.canceled.connect(_back_to_return)
	add_child(_overwrite_prompt)
	_warning_prompt = AcceptDialog.new()
	_warning_prompt.title = "Run saved with warning"
	_warning_prompt.ok_button_text = "Return to menu"
	_warning_prompt.exclusive = true
	_warning_prompt.confirmed.connect(_confirm_return)
	_warning_prompt.canceled.connect(_confirm_return)
	add_child(_warning_prompt)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_F10:
			get_viewport().set_input_as_handled()
			_ask_return()


func _can_save() -> bool:
	if start_suspended or _leaving or not Envelope.MODE_IDS.has(mode_id) or not is_instance_valid(_controller):
		return false
	for method: String in ["can_save_run", "export_run_state", "validate_run_state", "restore_run_state"]:
		if not _controller.has_method(method):
			return false
	return bool(_controller.call("can_save_run"))


func _ask_return() -> void:
	if start_suspended or _leaving or _settings_open or _return_prompt.visible or _overwrite_prompt.visible or _warning_prompt.visible:
		return
	_viewport.process_mode = Node.PROCESS_MODE_DISABLED
	_viewport.gui_disable_input = true
	_back_to_return()


func _back_to_return() -> void:
	_settings_button.disabled = not settings_requested.has_connections()
	_save_button.disabled = not _can_save()
	_return_prompt.dialog_text = "Save this session to the shared local slot, or discard it and leave the disk save unchanged.\nResume keeps the current session in memory."
	if _save_button.disabled:
		_return_prompt.dialog_text += "\nSaving is unavailable: the mode must support saving and be at a settled, non-combat point. Resume to finish movement or transitions."
	_return_prompt.popup_centered(Vector2i(640, 220))
	_return_prompt.get_cancel_button().grab_focus.call_deferred()


func _resume_mode() -> void:
	if start_suspended or _leaving or _settings_open:
		return
	_viewport.process_mode = Node.PROCESS_MODE_INHERIT
	_viewport.gui_disable_input = false


func _on_return_action(action: StringName) -> void:
	if _settings_open:
		return
	if action == &"save":
		_save_and_return(false)
	elif action == &"settings":
		_open_pause_settings()


func _open_pause_settings() -> void:
	if start_suspended or _leaving or _settings_open or not _return_prompt.visible or not settings_requested.has_connections():
		return
	_settings_open = true
	_viewport.process_mode = Node.PROCESS_MODE_DISABLED
	_viewport.gui_disable_input = true
	_return_prompt.hide()
	settings_requested.emit()


func finish_settings() -> void:
	if not _settings_open or _leaving:
		return
	_settings_open = false
	_viewport.process_mode = Node.PROCESS_MODE_DISABLED
	_viewport.gui_disable_input = true
	_back_to_return()


func _save_and_return(allow_overwrite: bool) -> void:
	if _settings_open:
		return
	if not _can_save():
		_show_save_error("Saving is unavailable. Resume and reach a settled, non-combat point.")
		return
	var payload_value: Variant = _controller.call("export_run_state")
	if not (payload_value is Dictionary):
		_show_save_error("The mode did not export a valid state dictionary.")
		return
	var payload: Dictionary = payload_value
	var errors: PackedStringArray = _controller.call("validate_run_state", payload)
	if not errors.is_empty():
		_show_save_error("; ".join(errors))
		return
	var envelope: Dictionary = Envelope.make_envelope(mode_id, payload)
	if envelope.is_empty():
		_show_save_error("The exported state does not satisfy the run-save envelope contract.")
		return
	var store: Store = Store.new(save_path)
	if store.slot_exists() and not allow_overwrite:
		_return_prompt.hide()
		_overwrite_prompt.popup_centered(Vector2i(580, 180))
		return
	var result: Dictionary = store.write_slot(envelope, allow_overwrite)
	if not result["ok"]:
		if result["code"] == "overwrite_required":
			_return_prompt.hide()
			_overwrite_prompt.popup_centered(Vector2i(580, 180))
		else:
			_show_save_error(String(result["error"]))
		return
	_return_prompt.hide()
	_overwrite_prompt.hide()
	var warning: String = result["warning"]
	if not warning.is_empty():
		_warning_prompt.dialog_text = warning
		_warning_prompt.popup_centered(Vector2i(640, 200))
		return
	_confirm_return()


func _show_save_error(message: String) -> void:
	_overwrite_prompt.hide()
	_back_to_return()
	_return_prompt.dialog_text = "Save failed: " + message + "\n\nThe current session is still paused. Resume to keep playing, or discard to return without another save attempt."


func _confirm_return() -> void:
	if _leaving or _settings_open:
		return
	_leaving = true
	return_requested.emit()


## Only for a newly initialized, suspended candidate. Caller frees it on failure.
## Successful restoration remains suspended until explicit activation.
func restore_saved_run(value: Variant) -> Dictionary:
	if not is_node_ready() or not start_suspended or _leaving or _restore_complete:
		return {"ok": false, "error": "Restoration requires a ready, unused suspended host."}
	var errors: PackedStringArray = Envelope.validate_envelope(value)
	if not errors.is_empty():
		return {"ok": false, "error": "; ".join(errors)}
	var envelope: Dictionary = value
	if envelope["mode"] != mode_id:
		return {"ok": false, "error": "Saved mode does not match the candidate host."}
	if not is_instance_valid(_controller) or not _controller.is_node_ready():
		return {"ok": false, "error": "Mode controller is not ready."}
	for method: String in ["can_save_run", "export_run_state", "validate_run_state", "restore_run_state"]:
		if not _controller.has_method(method):
			return {"ok": false, "error": "Mode controller lacks the run-save API."}
	var payload: Dictionary = envelope["payload"].duplicate(true)
	var payload_errors: PackedStringArray = _controller.call("validate_run_state", payload)
	if not payload_errors.is_empty():
		return {"ok": false, "error": "; ".join(payload_errors)}
	if not bool(_controller.call("restore_run_state", payload)):
		return {"ok": false, "error": "Mode controller could not restore the saved run."}
	_restore_complete = true
	return {"ok": true, "error": ""}


func activate_loaded_run() -> bool:
	if not is_node_ready() or not start_suspended or not _restore_complete or _leaving:
		return false
	start_suspended = false
	_viewport.process_mode = Node.PROCESS_MODE_INHERIT
	_viewport.gui_disable_input = false
	return true