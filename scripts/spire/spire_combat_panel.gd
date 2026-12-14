extends "res://scripts/debug/combat_debug.gd"

# Spire (Tower prototype) combat panel: the combat debug UI wired to the run's live session.
# Flee is allowed here (Tower) and forfeits the encounter's rewards. The run has no
# consumable strip yet, so Item reports "No consumables". Pause comes from the menu host
# disabling the gameplay viewport (see combat_debug.gd _notification).

signal combat_closed

var _continue_button: Button


# The controller supplies the existing session before adding this panel to the tree.
func configure(session: CombatSession) -> void:
	_session = session


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _session == null:
		push_error("Spire combat panel requires an active session.")
		return
	_debug_hotkeys = false
	_build_ui()
	var top_row: HBoxContainer = _seed_box.get_parent() as HBoxContainer
	var seed_label: Control = top_row.get_child(0) as Control
	seed_label.hide()
	_seed_box.hide()
	for control: Control in _debug_controls:
		control.hide()
	_continue_button = top_row.get_child(2) as Button
	_continue_button.text = "Continue"
	_mode = CombatWheelController.MODE_TOWER
	_attach_controller()
	_refresh()


func _refresh() -> void:
	super._refresh()
	if _continue_button != null:
		_continue_button.disabled = _controller == null or _controller.state != CombatWheelController.State.ENDED


func _on_new_fight_pressed() -> void:
	if _session != null and _session.outcome != &"" and _controller.state == CombatWheelController.State.ENDED:
		_continue_button.disabled = true
		combat_closed.emit()
