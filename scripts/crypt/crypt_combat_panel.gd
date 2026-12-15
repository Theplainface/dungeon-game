extends "res://scripts/debug/combat_debug.gd"

## D06 Crypt combat panel: the D02 combat debug UI wired to a gauntlet fight.
## The gauntlet run owns the session and the controller (Crypt mode, so Flee shows
## "You cannot flee in the Crypt."). Item uses the run's consumable strip.
## "Continue" is enabled when the fight ends and emits combat_closed.

signal combat_closed

var _continue_button: Button
var _injected_controller: CombatWheelController


func configure(session: CombatSession, controller: CombatWheelController) -> void:
	_session = session
	_injected_controller = controller
	_strip = controller.strip


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _session == null or _injected_controller == null:
		push_error("Crypt combat panel requires the run's session and controller.")
		return
	_debug_hotkeys = false
	_build_ui()
	var top_row: HBoxContainer = _seed_box.get_parent() as HBoxContainer
	(top_row.get_child(0) as Control).hide()
	_seed_box.hide()
	for control: Control in _debug_controls:
		control.hide()
	_continue_button = top_row.get_child(2) as Button
	_continue_button.text = "Continue"
	_mode = CombatWheelController.MODE_CRYPT
	_attach_controller()
	_refresh()


func _attach_controller() -> void:
	_controller = _injected_controller
	_controller.set_paused(not can_process())
	_anim_elapsed = 0.0


## Debug: let the auto-player finish this fight (same buttons a player could press).
func auto_finish() -> void:
	if _controller == null:
		return
	preload("res://scripts/crypt/crypt_autopilot.gd").play_combat(_controller)
	_refresh()


func _refresh() -> void:
	super._refresh()
	if _continue_button != null:
		_continue_button.disabled = _controller == null or _controller.state != CombatWheelController.State.ENDED


func _on_new_fight_pressed() -> void:
	if _session != null and _session.outcome != &"" and _controller.state == CombatWheelController.State.ENDED:
		_continue_button.disabled = true
		combat_closed.emit()
