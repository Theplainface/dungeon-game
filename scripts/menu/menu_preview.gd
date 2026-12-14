extends Node3D
## Panoramic camera-turning study; viewing directions await visual calibration.

const MENU_BACKGROUND: Texture2D = preload("res://assets/menu/main_menu_panorama_01.png")
const ModeHost = preload("res://scripts/menu/menu_mode_host.gd")
const MODE_SCENES: Array[PackedScene] = [
	preload("res://scenes/adventure/adventure_introduction.tscn"),
	preload("res://scenes/spire/spire_prototype.tscn"),
	preload("res://scenes/debug/crypt_route_debug.tscn")
]
const RunStore = preload("res://scripts/menu/menu_run_save_store.gd")
var save_path: String = RunStore.DEFAULT_PATH
var _load_error: AcceptDialog
var _continue_button: Button
var _active_mode: ModeHost
var _mode_layer: CanvasLayer
const SettingsPanel = preload("res://scripts/menu/menu_settings_panel.gd")
var _settings: MenuSettings
var _settings_panel: SettingsPanel
const GOLD: Color = Color(0.85, 0.73, 0.46)
const INK: Color = Color(0.18, 0.13, 0.08)
const WIDTH: float = 690.0
@export_range(40.0, 110.0, 1.0) var panorama_fov: float = 70.0
@export var mode_headings_degrees: PackedFloat32Array = PackedFloat32Array([-64.5206527709961, 145.134994506836, 36.2613639831543])
var _camera: Camera3D
var _canvas: Control
var _paper: Control
var _handle: ColorRect
var _labels: Array[Label] = []
var _mode_label: Label
var _index: int = 0
var _step: int = 0
var _motion: Tween
var _dragging: bool = false
var _drag_offset: float = 0.0
var _opening: float = 0.0
var _entry_prompt: ConfirmationDialog
var _scroll_motion: Tween
var _scroll_selection: int = 0
var _exit_prompt: ConfirmationDialog
const SupportPanel = preload("res://scripts/menu/menu_support_panel.gd")
var _support_panel: AcceptDialog
var _support_text: RichTextLabel
var _scroll_help: Label


func _ready() -> void:
	var sky_material: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
	sky_material.panorama = MENU_BACKGROUND
	var sky: Sky = Sky.new()
	sky.sky_material = sky_material
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	var environment_node: WorldEnvironment = WorldEnvironment.new()
	environment_node.environment = environment
	add_child(environment_node)
	_camera = Camera3D.new()
	_camera.fov = panorama_fov
	add_child(_camera)
	_camera.current = true
	_camera.rotation.y = deg_to_rad(mode_headings_degrees[0])
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	_canvas = Control.new()
	layer.add_child(_canvas)
	_canvas.size = Vector2(1280.0, 720.0)
	_mode_label = _text(_canvas, "ADVENTURE / WORLD BACKDROP", Vector2(430.0, 580.0), 28, GOLD)
	_text(_canvas, "CALIBRATION / Right-click a landmark to center this mode", Vector2(430.0, 94.0), 17, Color.WHITE).hide()
	_text(_canvas, "Left/Right: turn | Tab or drag: scroll | Enter: select mode | Esc: close", Vector2(340.0, 658.0), 19, Color.WHITE)
	_text(_canvas, "One shared run slot | Save explicitly on return | No autosave", Vector2(440.0, 687.0), 15, Color.WHITE)
	_paper = Control.new()
	_paper.position = Vector2(20.0, 155.0)
	_paper.clip_contents = true
	_canvas.add_child(_paper)
	_rect(_paper, Vector2.ZERO, Vector2(WIDTH, 450.0), Color(0.84, 0.77, 0.60, 0.98))
	_text(_paper, "TRAVELER'S RECORD / working title", Vector2(38.0, 24.0), 24, INK)
	var entries: PackedStringArray = ["Wayfarer's Folio*", "Stats", "Inventory", "Quests", "Mods", "Settings", "Exit"]
	for i: int in range(entries.size()):
		var label: Label = _text(_paper, entries[i], Vector2(48.0, 82.0 + float(i) * 44.0), 25, INK)
		label.add_theme_constant_override("shadow_offset_x", 0)
		label.add_theme_constant_override("shadow_offset_y", 0)
		label.add_theme_constant_override("shadow_outline_size", 5)
		_labels.append(label)
	_scroll_help = _text(_paper, "* working title | Up/Down + Enter | Stats/Inventory unavailable", Vector2(38.0, 419.0), 15, INK)
	_handle = _rect(_canvas, Vector2(20.0, 143.0), Vector2(30.0, 474.0), Color(0.48, 0.33, 0.16))
	_rect(_handle, Vector2(8.0, 190.0), Vector2(14.0, 85.0), GOLD)
	_entry_prompt = ConfirmationDialog.new()
	_entry_prompt.title = "Enter mode?"
	_entry_prompt.ok_button_text = "New session"
	_entry_prompt.cancel_button_text = "Cancel"
	_entry_prompt.confirmed.connect(_enter_mode, CONNECT_DEFERRED)
	_entry_prompt.exclusive = true
	add_child(_entry_prompt)
	_support_panel = SupportPanel.new()
	_support_panel.title = "Record"
	_support_panel.ok_button_text = "Close"
	_support_panel.exclusive = true
	_support_text = RichTextLabel.new()
	_support_text.custom_minimum_size = Vector2(160.0, 100.0)
	_support_text.bbcode_enabled = false
	_support_text.scroll_active = true
	_support_text.focus_mode = Control.FOCUS_ALL
	_support_panel.add_child(_support_text)
	_support_panel.visibility_changed.connect(_restore_scroll_focus)
	add_child(_support_panel)
	_exit_prompt = ConfirmationDialog.new()
	_exit_prompt.title = "Exit game?"
	_exit_prompt.dialog_text = "Quit the game? Existing disk saves and settings will be kept."
	_exit_prompt.ok_button_text = "Exit game"
	_exit_prompt.cancel_button_text = "Cancel"
	_exit_prompt.exclusive = true
	_exit_prompt.confirmed.connect(_confirm_exit)
	add_child(_exit_prompt)
	_load_error = AcceptDialog.new()
	_load_error.title = "Could not continue saved run"
	_load_error.exclusive = true
	add_child(_load_error)
	_continue_button = Button.new()
	_continue_button.text = "Continue saved run (C)"
	_continue_button.position = Vector2(440.0, 615.0)
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.pressed.connect(_continue_saved_run)
	_canvas.add_child(_continue_button)
	for label: Label in _labels:
		label.focus_mode = Control.FOCUS_ALL
	_exit_prompt.visibility_changed.connect(_restore_scroll_focus)
	_settings = MenuSettings.load_saved()
	_settings_panel = SettingsPanel.new()
	_settings_panel.settings_applied.connect(_on_settings_applied)
	_settings_panel.visibility_changed.connect(_on_settings_visibility_changed)
	add_child(_settings_panel)
	_settings.apply_runtime()
	get_viewport().size_changed.connect(_fit)
	get_window().size_changed.connect(_resize_support_panel)
	_fit()
	_refresh_scroll()


func _input(event: InputEvent) -> void:
	if _support_panel.visible:
		return
	if _exit_prompt.visible:
		return
	if _load_error.visible:
		return
	if _settings_panel.visible:
		return
	if is_instance_valid(_active_mode):
		return
	if _scroll_motion != null and _scroll_motion.is_running():
		if event is InputEventKey:
			var scroll_key: InputEventKey = event as InputEventKey
			if scroll_key.pressed and not scroll_key.echo and scroll_key.keycode == KEY_ESCAPE:
				_scroll_motion.kill()
				_set_scroll_opening(0.0)
			get_viewport().set_input_as_handled()
		return
	if _entry_prompt.visible:
		if event is InputEventKey:
			var modal_key: InputEventKey = event as InputEventKey
			if modal_key.pressed and not modal_key.echo and modal_key.keycode == KEY_ESCAPE:
				_entry_prompt.hide()
				get_viewport().set_input_as_handled()
		return
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_ESCAPE:
			_dragging = false
			_opening = 0.0
			_refresh_scroll()
			get_viewport().set_input_as_handled()
			return
		if _opening >= 0.999 and not _dragging and not (_motion != null and _motion.is_running()):
			if key.keycode == KEY_UP or key.keycode == KEY_DOWN:
				_scroll_selection = posmod(_scroll_selection + (1 if key.keycode == KEY_DOWN else -1), _labels.size())
				get_viewport().set_input_as_handled()
				return
			if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
				_activate_scroll_entry(_scroll_selection)
				get_viewport().set_input_as_handled()
				return
		if key.keycode == KEY_S and _opening >= 0.999 and not _dragging and not (_motion != null and _motion.is_running()):
			_open_settings()
			get_viewport().set_input_as_handled()
			return
		if key.keycode == KEY_TAB:
			if _dragging or (_motion != null and _motion.is_running()):
				return
			var target_opening: float = 0.0 if _opening > 0.001 else 1.0
			if _settings.reduced_motion:
				_set_scroll_opening(target_opening)
				get_viewport().set_input_as_handled()
				return
			_scroll_motion = create_tween()
			_scroll_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_scroll_motion.tween_method(_set_scroll_opening, _opening, target_opening, 0.6)
			get_viewport().set_input_as_handled()
			return
		if _dragging or _opening > 0.001 or (_motion != null and _motion.is_running()):
			return
		if key.keycode == KEY_C:
			_continue_saved_run()
			get_viewport().set_input_as_handled()
		elif key.keycode == KEY_RIGHT:
			_rotate(1)
		elif key.keycode == KEY_LEFT:
			_rotate(-1)
		elif key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
			var names: PackedStringArray = ["Adventure", "Tower prototype", "Crypt route prototype"]
			_entry_prompt.dialog_text = "Enter %s?\n\nThis starts a fresh session and leaves the shared disk save unchanged. Use Save and return to save progress; there is no autosave." % names[_index]
			_entry_prompt.popup_centered(Vector2i(460, 180))
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_RIGHT and button.pressed and not _dragging and _opening <= 0.001:
			_center_landmark(button.position)
			return
		if button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed and _opening >= 0.999 and not _dragging:
				for i: int in range(_labels.size()):
					if _labels[i].get_rect().has_point(_paper.get_local_mouse_position()):
						_scroll_selection = i
						_activate_scroll_entry(i)
						get_viewport().set_input_as_handled()
						return
			if button.pressed and _handle.get_rect().has_point(_canvas.get_local_mouse_position()) and not (_motion != null and _motion.is_running()):
				_dragging = true
				_drag_offset = _canvas.get_local_mouse_position().x - _handle.position.x
			elif not button.pressed:
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		_opening = clampf((_canvas.get_local_mouse_position().x - _drag_offset - 20.0) / WIDTH, 0.0, 1.0)
		_refresh_scroll()


func _rotate(direction: int) -> void:
	if _motion != null and _motion.is_running():
		return
	_step += direction
	_index = posmod(_step, 3)
	_motion = create_tween()
	_motion.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var current: float = _camera.rotation.y
	var target: float = deg_to_rad(mode_headings_degrees[_index])
	if direction > 0:
		target = current - fposmod(current - target, TAU)
	else:
		target = current + fposmod(target - current, TAU)
	var target_pitch: float = deg_to_rad(5.0) if _index == 1 else 0.0
	if _settings.reduced_motion:
		_motion.kill()
		_camera.rotation.y = target
		_camera.rotation.x = target_pitch
	else:
		_motion.tween_property(_camera, "rotation:y", target, 0.65)
		_motion.parallel().tween_property(_camera, "rotation:x", target_pitch, 0.65)
	var names: PackedStringArray = ["ADVENTURE / WORLD BACKDROP", "TOWER / PANORAMA STUDY", "CRYPT / PANORAMA STUDY"]
	_mode_label.text = names[_index]


func _process(_delta: float) -> void:
	if _support_panel.visible or _exit_prompt.visible:
		return
	if _settings_panel.visible:
		return
	if is_instance_valid(_active_mode):
		return
	if _dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_dragging = false
	for label: Label in _labels:
		var local: Vector2 = _paper.get_local_mouse_position()
		var exposed: bool = local.x >= 0.0 and local.x <= _paper.size.x and local.y >= 0.0 and local.y <= _paper.size.y
		var hover: bool = exposed and label.visible_characters > 0 and label.get_rect().has_point(local)
		hover = hover or (_opening >= 0.999 and label == _labels[_scroll_selection])
		label.add_theme_color_override("font_color", Color(0.45, 0.25, 0.06) if hover else INK)
		label.add_theme_color_override("font_shadow_color", Color(1.0, 0.83, 0.40, 0.7) if hover else Color.TRANSPARENT)


func _refresh_scroll() -> void:
	_paper.size = Vector2(WIDTH * _opening, 450.0)
	_paper.visible = _opening > 0.0
	_handle.position.x = 20.0 + WIDTH * _opening
	for i: int in range(_labels.size()):
		var progress: float = clampf((_opening - 0.12 - float(i) * 0.075) / 0.25, 0.0, 1.0)
		_labels[i].visible_characters = int(float(_labels[i].text.length()) * progress)


func _fit() -> void:
	var available: Vector2 = get_viewport().get_visible_rect().size
	var factor: float = minf(available.x / 1280.0, available.y / 720.0)
	_canvas.scale = Vector2.ONE * factor
	_canvas.position = (available - Vector2(1280.0, 720.0) * factor) * 0.5


func _rect(parent: Node, at: Vector2, dimensions: Vector2, tint: Color) -> ColorRect:
	var rect: ColorRect = ColorRect.new()
	rect.position = at
	rect.size = dimensions
	rect.color = tint
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	return rect


func _text(parent: Node, value: String, at: Vector2, font_size: int, tint: Color) -> Label:
	var label: Label = Label.new()
	label.text = value
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label


func _center_landmark(screen_position: Vector2) -> void:
	if _motion != null and _motion.is_running():
		return
	var ray: Vector3 = _camera.project_ray_normal(screen_position)
	var heading: float = atan2(-ray.x, -ray.z)
	_camera.rotation.y = heading
	mode_headings_degrees[_index] = rad_to_deg(heading)
	print("Panorama mode headings (Adventure, Tower, Crypt): ", mode_headings_degrees)


func _set_scroll_opening(value: float) -> void:
	_opening = value
	_refresh_scroll()


func _enter_mode() -> void:
	if is_instance_valid(_active_mode) or _load_error.visible or _support_panel.visible or _exit_prompt.visible or _settings_panel.visible or _entry_prompt.visible:
		return
	_entry_prompt.hide()
	_dragging = false
	_set_scroll_opening(0.0)
	_canvas.hide()
	_mode_layer = CanvasLayer.new()
	_mode_layer.layer = 50
	add_child(_mode_layer)
	_active_mode = ModeHost.new()
	_active_mode.mode_scene = MODE_SCENES[_index]
	_active_mode.save_path = save_path
	_active_mode.mode_id = MenuRunSaveData.MODE_IDS[_index]
	_active_mode.return_requested.connect(_return_to_menu, CONNECT_DEFERRED)
	_active_mode.settings_requested.connect(_open_host_settings.bind(_active_mode))
	_mode_layer.add_child(_active_mode)


func _return_to_menu() -> void:
	if not is_instance_valid(_active_mode):
		return
	_mode_layer.hide()
	_mode_layer.queue_free()
	_active_mode = null
	_mode_layer = null
	_camera.current = true
	_canvas.show()


func _open_settings() -> void:
	if _support_panel.visible or _exit_prompt.visible:
		return
	if is_instance_valid(_active_mode) or _settings_panel.visible or _entry_prompt.visible or _load_error.visible:
		return
	if _opening < 0.999 or _dragging or (_scroll_motion != null and _scroll_motion.is_running()) or (_motion != null and _motion.is_running()):
		return
	_settings_panel.open_with(_settings)


func _open_host_settings(host: ModeHost) -> void:
	if not is_instance_valid(_active_mode) or host != _active_mode or not host._settings_open or _settings_panel.visible:
		return
	_settings_panel.open_with(_settings)


func _on_settings_applied(settings: MenuSettings) -> void:
	_settings = settings


func _on_settings_visibility_changed() -> void:
	if not _settings_panel.visible and is_instance_valid(_active_mode) and _active_mode._settings_open:
		_active_mode.finish_settings.call_deferred()
		return
	if not _settings_panel.visible and not is_instance_valid(_active_mode):
		_scroll_selection = 5
		_restore_scroll_focus()


func _continue_saved_run() -> void:
	if _support_panel.visible or _exit_prompt.visible:
		return
	if is_instance_valid(_active_mode) or _settings_panel.visible or _entry_prompt.visible or _load_error.visible:
		return
	if _dragging or _opening > 0.001 or (_motion != null and _motion.is_running()) or (_scroll_motion != null and _scroll_motion.is_running()):
		return
	var store: RunStore = RunStore.new(save_path)
	var read: Dictionary = store.read_slot()
	if not read["ok"]:
		_show_load_error(String(read["error"]))
		return
	var envelope: Dictionary = read["envelope"]
	var saved_index: int = MenuRunSaveData.MODE_IDS.find(String(envelope["mode"]))
	if saved_index < 0 or saved_index >= MODE_SCENES.size():
		_show_load_error("The saved mode has no available scene.")
		return
	var candidate_layer: CanvasLayer = CanvasLayer.new()
	candidate_layer.layer = 50
	candidate_layer.hide()
	add_child(candidate_layer)
	var candidate: ModeHost = ModeHost.new()
	candidate.mode_scene = MODE_SCENES[saved_index]
	candidate.mode_id = MenuRunSaveData.MODE_IDS[saved_index]
	candidate.save_path = save_path
	candidate.start_suspended = true
	candidate.settings_requested.connect(_open_host_settings.bind(candidate))
	candidate_layer.add_child(candidate)
	var restored: Dictionary = candidate.restore_saved_run(envelope)
	if not restored["ok"]:
		candidate_layer.free()
		_show_load_error(String(restored["error"]))
		return
	if not candidate.activate_loaded_run():
		candidate_layer.free()
		_show_load_error("The restored session could not be activated.")
		return
	# No await: restoration, activation and publication finish before gameplay ticks.
	candidate.return_requested.connect(_return_to_menu, CONNECT_DEFERRED)
	_mode_layer = candidate_layer
	_active_mode = candidate
	_dragging = false
	_set_scroll_opening(0.0)
	_canvas.hide()
	_mode_layer.show()


func _show_load_error(message: String) -> void:
	_camera.current = true
	_canvas.show()
	_load_error.dialog_text = message + "\n\nNo session was opened. The disk save was not changed. You can dismiss this message and start a new session."
	_load_error.popup_centered(Vector2i(640, 220))

func _activate_scroll_entry(index: int) -> void:
	if _support_panel.visible:
		return
	if is_instance_valid(_active_mode) or _settings_panel.visible or _entry_prompt.visible or _load_error.visible or _exit_prompt.visible:
		return
	if _opening < 0.999 or _dragging or (_scroll_motion != null and _scroll_motion.is_running()) or (_motion != null and _motion.is_running()):
		return
	if index < 0 or index >= _labels.size():
		return
	if _labels[index].visible_characters != _labels[index].text.length():
		return
	_scroll_selection = index
	if index == 0 or index == 3 or index == 4:
		_open_support_panel(index)
	elif index == 5:
		_open_settings()
	elif index == 6:
		_exit_prompt.popup_centered(Vector2i(460, 180))
		_exit_prompt.get_cancel_button().grab_focus()


func _confirm_exit() -> void:
	if not is_instance_valid(_active_mode):
		get_tree().quit()


func _open_support_panel(index: int) -> void:
	match index:
		0:
			_support_panel.title = "Wayfarer's Folio — working title"
			_support_text.text = "PROJECT GLOSSARY / DEMO REFERENCE\nThese are development terms, not finalized world lore.\n\n" + _read_glossary()
		3:
			_support_panel.title = "Quests"
			_support_text.text = "Quest tracking is not available in this demo.\n\nThis panel does not imply an active quest log or a quest system."
		4:
			_support_panel.title = "Mods"
			_support_text.text = "Player-installed modifications are not supported in this demo.\n\nNo mod folders are scanned and no third-party code is loaded or executed."
		_:
			return
	_support_panel.popup_centered(Vector2i(320, 240))
	_resize_support_panel()
	_support_text.scroll_to_line.call_deferred(0)
	_support_panel.get_ok_button().grab_focus()


func _restore_scroll_focus() -> void:
	if _support_panel.visible or _exit_prompt.visible or _settings_panel.visible or is_instance_valid(_active_mode) or _opening < 0.999:
		return
	_labels[_scroll_selection].grab_focus.call_deferred()


func _resize_support_panel() -> void:
	if not is_instance_valid(_support_panel) or not _support_panel.visible:
		return
	var parent_window: Window = get_window()
	var available: Vector2i = parent_window.size
	var decorations: Vector2i = _support_panel.get_size_with_decorations() - _support_panel.size
	var content_offset: Vector2i = _support_panel.position - _support_panel.get_position_with_decorations()
	var content_room: Vector2i = available - Vector2i(32, 32) - decorations
	_support_panel.size = Vector2i(mini(680, maxi(1, content_room.x)), mini(500, maxi(1, content_room.y)))
	var origin: Vector2i = Vector2i.ZERO if _support_panel.is_embedded() else parent_window.position
	_support_panel.position = origin + Vector2i((Vector2(available - _support_panel.get_size_with_decorations()) * 0.5).floor()) + content_offset


func _read_glossary(path: String = "res://docs/GLOSSARY.md") -> String:
	var unavailable: String = "Project glossary is unavailable in this build."
	if not FileAccess.file_exists(path):
		return unavailable
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return unavailable
	var content: String = file.get_as_text()
	if content.strip_edges().is_empty():
		return unavailable
	return content
