extends AcceptDialog
## Explicit viewport-input Escape handling, consistent with the Settings panel.
## Native window close behavior remains enabled; this does not emulate OS dispatch.

func _input(event: InputEvent) -> void:
	if not visible or not (event is InputEventKey):
		return
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		hide()
		canceled.emit()
