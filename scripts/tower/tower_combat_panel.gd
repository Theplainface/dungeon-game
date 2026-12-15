extends "res://scripts/debug/combat_debug.gd"

## D05 Tower fight panel: the D02 combat UI on the run's live fight. Every input goes through
## TowerRun.combat_input so it is journaled for exact crash recovery (D-079).
## Flee works except against the boss. Placeholder look; D07 owns presentation.

signal combat_closed

var _run: RefCounted
var _continue_button: Button


func configure(run: RefCounted) -> void:
	_run = run
	_session = run.fight.session
	_controller = run.fight.controller
	_strip = run.tower.consumables


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _run == null or _session == null:
		push_error("Tower combat panel requires an active fight.")
		return
	_debug_hotkeys = false
	_build_ui()
	var top_row: HBoxContainer = _seed_box.get_parent() as HBoxContainer
	(top_row.get_child(0) as Control).hide()
	_seed_box.hide()
	for control: Control in _debug_controls:
		control.hide()
	_continue_button = top_row.get_child(2) as Button
	_continue_button.text = "Continue (Enter)"
	_mode = CombatWheelController.MODE_TOWER
	_controller.set_paused(not can_process())
	_refresh()


func _refresh() -> void:
	super._refresh()
	if _continue_button != null:
		_continue_button.disabled = _controller.state != CombatWheelController.State.ENDED


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event != null and key_event.pressed and not key_event.echo and (key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER):
		_on_new_fight_pressed()
		get_viewport().set_input_as_handled()
		return
	super._unhandled_key_input(event)


func _on_action(action: StringName) -> void:
	_report(_run.combat_input("select_action", String(action)))


func _on_card(index: int) -> void:
	_report(_run.combat_input("select_card", index))


func _on_cycle(index: int) -> void:
	_report(_run.combat_input("cycle_card", index))


func _on_item(slot: int) -> void:
	_report(_run.combat_input("select_item", slot))


func _on_target(index: int) -> void:
	_report(_run.combat_input("select_target", index))


func _on_discard(index: int) -> void:
	_report(_run.combat_input("discard_overflow", index))


func _on_back() -> void:
	_report(_run.combat_input("cancel"))


func _pick_option(index: int) -> void:
	match _controller.state:
		CombatWheelController.State.CHOOSE_ITEM:
			_on_item(index)
		CombatWheelController.State.CHOOSE_TARGET:
			_on_target(index)
		CombatWheelController.State.DISCARD_OVERFLOW:
			_on_discard(index)
		_:
			_on_card(index)


func _on_new_fight_pressed() -> void:
	if _controller.state == CombatWheelController.State.ENDED:
		_continue_button.disabled = true
		combat_closed.emit()
