extends SceneTree

const Controller = preload("res://scripts/debug/crypt_route_debug.gd")
const Route = preload("res://scripts/crypt/crypt_route_session.gd")

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var ui: Control = Controller.new()
	_check(not ui.can_save_run() and ui.export_run_state().is_empty(), "unready controller refuses export")
	_check(not ui.restore_run_state({}), "unready restore refused")
	root.add_child(ui)
	_check(ui.can_save_run(), "ready controller can save")
	var route: RefCounted = Route.new()
	_check(route.start(-456), "fixture starts")
	for index: int in range(35):
		_check(route.select_room(index % 3) and route.complete_room(), "fixture history")
	var saved: Dictionary = route.export_run_state()
	_check(ui.validate_run_state(saved).is_empty(), "controller validates")
	_check(ui.restore_run_state(JSON.parse_string(JSON.stringify(saved))), "controller JSON restore")
	_check(ui.export_run_state() == saved, "controller exports restored state")
	var seed_input: LineEdit = ui.get("_seed_input") as LineEdit
	var status: Label = ui.get("_status") as Label
	var history: RichTextLabel = ui.get("_history") as RichTextLabel
	var complete: Button = ui.get("_complete") as Button
	var buttons: Array = ui.get("_buttons")
	_check(seed_input.text == "-456", "seed field synchronized")
	_check(status.text.contains("Completed 35") and status.text.contains("Choose a room"), "restored status")
	_check(history.text.contains("Room 6 ->") and not history.text.contains("Room 5 ->") and history.text.contains("Room 35 ->"), "latest thirty history rows")
	_check(complete.disabled, "unselected completion disabled")
	for index: int in range(3):
		_check(not buttons[index].disabled, "unselected choices enabled")
	_check(route.select_room(2), "fixture selection")
	_check(ui.restore_run_state(route.export_run_state()), "selected restore")
	_check(not complete.disabled and status.text.contains("Choice locked"), "selected completion and status")
	for index: int in range(3):
		_check(buttons[index].disabled, "restored choice locked")
	_check(buttons[2].text.contains("[selected]") and buttons[2].modulate == Color(0.5, 1.0, 0.6), "selection highlighted")
	var before: Dictionary = ui.export_run_state()
	seed_input.text = "pending edit"
	var status_before: String = status.text
	var history_before: String = history.text
	var invalid: Dictionary = before.duplicate(true)
	invalid["history"][-1]["room_type"] = "invalid"
	_check(not ui.validate_run_state(invalid).is_empty() and not ui.restore_run_state(invalid), "invalid controller restore rejected")
	_check(ui.export_run_state() == before and seed_input.text == "pending edit" and status.text == status_before and history.text == history_before, "invalid restore preserves route and UI")
	_check(not complete.disabled and buttons[2].disabled and buttons[2].text.contains("[selected]"), "invalid restore preserves controls")
	complete.pressed.emit()
	_check(route.complete_room() and ui.export_run_state() == route.export_run_state(), "completion button advances restored route")
	_check(complete.disabled and not buttons[0].disabled and history.text.contains("Room 36 ->"), "completion refreshes UI")
	ui.free()
	print("M9 Crypt controller save: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)
