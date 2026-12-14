extends Node
## Read-only menu interaction checks; does not apply or save changed preferences.
const Menu = preload("res://scripts/menu/menu_preview.gd")
var _checks: int = 0
var _failures: int = 0

func _ready() -> void:
	_run.call_deferred()

func _check(value: bool, message: String) -> void:
	_checks += 1
	if not value:
		_failures += 1
		push_error(message)

func _run() -> void:
	var menu: Menu = Menu.new()
	add_child(menu)
	await get_tree().process_frame
	menu._activate_scroll_entry(0)
	_check(not menu._support_panel.visible, "closed scroll rejects activation")
	menu._set_scroll_opening(1.0)
	for index: int in [0, 3, 4]:
		menu._activate_scroll_entry(index)
		_check(menu._support_panel.visible, "support panel opens")
		_check(not menu._support_text.text.is_empty(), "panel has content")
		_check(menu._scroll_selection == index, "selection retained")
		menu._activate_scroll_entry(6)
		_check(not menu._exit_prompt.visible, "support modal blocks Exit")
		menu._enter_mode()
		_check(not is_instance_valid(menu._active_mode), "support modal blocks entry")
		menu._continue_saved_run()
		_check(not is_instance_valid(menu._active_mode) and not menu._load_error.visible, "support modal blocks Continue without disk access")
		menu._open_settings()
		_check(not menu._settings_panel.visible, "support modal blocks Settings")
		menu._support_panel.hide()
		await get_tree().process_frame
		await get_tree().process_frame
		_check(menu._labels[index].has_focus(), "closing restores entry focus")
	menu._activate_scroll_entry(6)
	_check(menu._exit_prompt.visible, "Exit confirmation opens")
	_check(menu._exit_prompt.get_cancel_button().has_focus(), "Exit defaults to Cancel")
	menu._enter_mode()
	_check(not is_instance_valid(menu._active_mode), "Exit modal blocks mode entry")
	menu._exit_prompt.hide()
	await get_tree().process_frame
	menu._scroll_selection = 0
	var key: InputEventKey = InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_UP
	menu._input(key)
	_check(menu._scroll_selection == 6, "Up wraps selection")
	key.keycode = KEY_DOWN
	menu._input(key)
	_check(menu._scroll_selection == 0, "Down wraps selection")
	menu._set_scroll_opening(0.5)
	menu._activate_scroll_entry(0)
	_check(not menu._support_panel.visible, "partial scroll rejects activation")
	menu._set_scroll_opening(1.0)
	menu._dragging = true
	menu._activate_scroll_entry(0)
	_check(not menu._support_panel.visible, "dragging rejects activation")
	menu._dragging = false
	for index: int in [0, 3, 4]:
		menu._scroll_selection = index
		key.keycode = KEY_ENTER
		menu._input(key)
		_check(menu._support_panel.visible, "Enter opens selected panel")
		var heading: String = menu._support_panel.title
		var selected_mode: int = menu._index
		key.keycode = KEY_RIGHT
		menu._input(key)
		_check(menu._index == selected_mode, "panel blocks rotation input")
		key.keycode = KEY_TAB
		menu._input(key)
		_check(menu._opening >= 0.999 and menu._support_panel.visible, "panel blocks background scroll toggle")
		menu._activate_scroll_entry((index + 1) % 7)
		_check(menu._support_panel.title == heading, "repeated activation does not replace modal")
		var escape: InputEventKey = InputEventKey.new()
		escape.pressed = true
		escape.keycode = KEY_ESCAPE
		escape.physical_keycode = KEY_ESCAPE
		_check(escape.is_action_pressed("ui_close_dialog", false, true), "Escape maps to dialog-close action")
		menu._support_panel.push_input(escape, true)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(not menu._support_panel.visible, "viewport Escape dismisses scripted panel")
		_check(menu._labels[index].has_focus(), "Escape restores selected entry focus")
		if menu._support_panel.visible:
			menu._support_panel.hide()
			await get_tree().process_frame
	_check(menu._scroll_help.get_combined_minimum_size().x <= Menu.WIDTH - 38.0, "help text fits paper width at design scale")
	menu._activate_scroll_entry(0)
	await get_tree().process_frame
	await get_tree().process_frame
	var bar: VScrollBar = menu._support_text.get_v_scroll_bar()
	_check(bar.max_value > bar.page, "Folio content exceeds page and is scrollable")
	bar.value = bar.max_value
	await get_tree().process_frame
	_check(bar.value > 0.0, "Folio can scroll downward")
	menu._support_panel.hide()
	await get_tree().process_frame
	menu._activate_scroll_entry(0)
	await get_tree().process_frame
	await get_tree().process_frame
	_check(bar.value <= 0.01, "reopened Folio starts at top")
	menu._support_panel.hide()
	_check(menu._read_glossary() == FileAccess.get_file_as_string("res://docs/GLOSSARY.md"), "Folio loader preserves complete source text")
	_check(not FileAccess.file_exists("res://__m9_missing_glossary_fixture__.md"), "missing glossary fixture is absent")
	_check(menu._read_glossary("res://__m9_missing_glossary_fixture__.md") == "Project glossary is unavailable in this build.", "missing glossary has readable fallback")
	await _test_panel_boundaries(menu)
	menu.free()
	print("M9 menu panels: %d checks, %d failures" % [_checks, _failures])
	get_tree().quit(0 if _failures == 0 else 1)


func _test_panel_boundaries(menu: Menu) -> void:
	var window: Window = menu.get_window()
	var original_size: Vector2i = window.size
	var sizes: Array[Vector2i] = [Vector2i(320, 240), Vector2i(640, 360), Vector2i(360, 640), Vector2i(1280, 720)]
	for index: int in [0, 3, 4]:
		menu._activate_scroll_entry(index)
		for requested: Vector2i in sizes:
			window.size = requested
			await get_tree().process_frame
			await get_tree().process_frame
			var panel: AcceptDialog = menu._support_panel
			_check(window.size == requested, "test window reaches requested size %s" % requested)
			_check(panel.visible, "panel stays open during resize")
			_check(panel.position.x >= 0 and panel.position.y >= 0, "panel origin stays in window")
			_check(panel.position.x + panel.size.x <= window.size.x and panel.position.y + panel.size.y <= window.size.y, "panel extent: entry=%d requested=%s root_size=%s root_position=%s panel_position=%s panel_size=%s panel_min=%s text_min=%s" % [index, requested, window.size, window.position, panel.position, panel.size, panel.min_size, menu._support_text.get_combined_minimum_size()])
			var parent_origin: Vector2i = Vector2i.ZERO if panel.is_embedded() else window.position
			var decorated: Rect2i = Rect2i(panel.get_position_with_decorations() - parent_origin, panel.get_size_with_decorations())
			_check(Rect2i(Vector2i.ZERO, window.size).encloses(decorated), "decorated panel stays inside parent: entry=%d requested=%s bounds=%s" % [index, requested, decorated])
			_check(menu._support_text.size.x > 0.0 and menu._support_text.size.y > 0.0, "panel text retains usable geometry")
		menu._support_text.grab_focus()
		var escape: InputEventKey = InputEventKey.new()
		escape.keycode = KEY_ESCAPE
		escape.physical_keycode = KEY_ESCAPE
		menu._support_panel.push_input(escape, true)
		await get_tree().process_frame
		_check(menu._support_panel.visible, "Escape release does not close panel")
		escape.pressed = true
		escape.echo = true
		menu._support_panel.push_input(escape, true)
		await get_tree().process_frame
		_check(menu._support_panel.visible, "repeated Escape does not close panel")
		escape.echo = false
		menu._support_panel.push_input(escape, true)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(not menu._support_panel.visible, "Escape closes panel from text focus")
		_check(menu._labels[index].has_focus(), "text-focus Escape restores originating entry")
		if menu._support_panel.visible:
			menu._support_panel.hide()
		menu._activate_scroll_entry(index)
		menu._support_panel.get_ok_button().pressed.emit()
		await get_tree().process_frame
		await get_tree().process_frame
		_check(not menu._support_panel.visible, "Close button signal dismisses panel")
		_check(menu._labels[index].has_focus(), "Close button restores originating entry")
	window.size = original_size
	await get_tree().process_frame
