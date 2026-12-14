extends ConfirmationDialog
## Pending preferences stay separate until successfully saved and applied.

signal settings_applied(settings: MenuSettings)

var settings_path: String = MenuSettings.SETTINGS_PATH

var _pending: MenuSettings
var _volume: HSlider
var _volume_label: Label
var _muted: CheckBox
var _fullscreen: CheckBox
var _reduced_motion: CheckBox
var _error_label: Label


func _ready() -> void:
	title = "Settings"
	ok_button_text = "Apply"
	cancel_button_text = "Cancel"
	exclusive = true
	dialog_hide_on_ok = false
	min_size = Vector2i(460, 340)
	var layout: VBoxContainer = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	add_child(layout)
	_volume_label = Label.new()
	layout.add_child(_volume_label)
	_volume = HSlider.new()
	_volume.min_value = 0.0
	_volume.max_value = 100.0
	_volume.step = 1.0
	_volume.custom_minimum_size = Vector2(400.0, 30.0)
	_volume.focus_mode = Control.FOCUS_ALL
	_volume.value_changed.connect(_on_volume_changed)
	layout.add_child(_volume)
	_muted = _checkbox(layout, "Mute all audio")
	_fullscreen = _checkbox(layout, "Fullscreen (off = windowed)")
	_reduced_motion = _checkbox(layout, "Reduced menu motion")
	var note: Label = Label.new()
	note.text = "Changes take effect only after Apply.\nThese preferences do not save prototype progress."
	layout.add_child(note)
	_error_label = Label.new()
	_error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_error_label.custom_minimum_size = Vector2(400.0, 42.0)
	_error_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4))
	layout.add_child(_error_label)
	confirmed.connect(_apply_pending)
	canceled.connect(_discard_pending)
	visibility_changed.connect(_clear_hidden_pending)
	var controls: Array[Control] = [_volume, _muted, _fullscreen, _reduced_motion, get_ok_button(), get_cancel_button()]
	for index: int in range(controls.size()):
		controls[index].focus_next = controls[index].get_path_to(controls[(index + 1) % controls.size()])
		controls[index].focus_previous = controls[index].get_path_to(controls[posmod(index - 1, controls.size())])


func open_with(settings: MenuSettings) -> void:
	_pending = settings.copy()
	_volume.value = _pending.master_volume * 100.0
	_on_volume_changed(_volume.value)
	_muted.button_pressed = _pending.master_muted
	_fullscreen.button_pressed = _pending.fullscreen
	_reduced_motion.button_pressed = _pending.reduced_motion
	_error_label.text = ""
	popup_centered(Vector2i(480, 380))
	_volume.grab_focus.call_deferred()


func _checkbox(parent: VBoxContainer, caption: String) -> CheckBox:
	var checkbox: CheckBox = CheckBox.new()
	checkbox.text = caption
	parent.add_child(checkbox)
	return checkbox


func _on_volume_changed(value: float) -> void:
	_volume_label.text = "Master volume: %d%%" % int(value)


func _apply_pending() -> void:
	if _pending == null:
		return
	_pending.master_volume = _volume.value / 100.0
	_pending.master_muted = _muted.button_pressed
	_pending.fullscreen = _fullscreen.button_pressed
	_pending.reduced_motion = _reduced_motion.button_pressed
	var error: Error = _pending.save_to_disk(settings_path)
	if error != OK:
		_error_label.text = "Could not save settings: %s. Retry Apply or Cancel." % error_string(error)
		return
	_pending.apply_runtime()
	settings_applied.emit(_pending.copy())
	hide()


func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		canceled.emit()


func _discard_pending() -> void:
	_pending = null
	hide()


func _clear_hidden_pending() -> void:
	if not visible:
		_pending = null
