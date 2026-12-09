extends "res://scripts/debug/combat_debug.gd"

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
	_build_ui()
	var top_row: HBoxContainer = _seed_box.get_parent() as HBoxContainer
	var seed_label: Control = top_row.get_child(0) as Control
	seed_label.hide()
	_seed_box.hide()
	_continue_button = top_row.get_child(2) as Button
	_continue_button.text = "Continue"
	_refresh()


func _refresh() -> void:
	super._refresh()
	if _continue_button != null:
		_continue_button.disabled = _session.outcome == &""


func _on_new_fight_pressed() -> void:
	if _session != null and _session.outcome != &"":
		_continue_button.disabled = true
		combat_closed.emit()
