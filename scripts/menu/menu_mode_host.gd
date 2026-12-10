extends Control
## Menu-owned prototype session. Standalone mode scenes remain unchanged.

signal return_requested

var mode_scene: PackedScene
var _viewport: SubViewport
var _return_prompt: ConfirmationDialog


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
	container.add_child(_viewport)
	if mode_scene == null:
		push_error("Menu mode host requires a scene.")
		return_requested.emit.call_deferred()
		return
	_viewport.add_child(mode_scene.instantiate())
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
	_return_prompt.dialog_text = "Discard this prototype session and return to the menu?\nProgress is not saved. Entering again starts a fresh session."
	_return_prompt.ok_button_text = "Discard and return"
	_return_prompt.cancel_button_text = "Resume"
	_return_prompt.exclusive = true
	_return_prompt.confirmed.connect(_confirm_return)
	_return_prompt.canceled.connect(_resume_mode)
	add_child(_return_prompt)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key: InputEventKey = event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_F10:
			get_viewport().set_input_as_handled()
			_ask_return()


func _ask_return() -> void:
	if _return_prompt.visible:
		return
	_viewport.process_mode = Node.PROCESS_MODE_DISABLED
	_viewport.gui_disable_input = true
	_return_prompt.popup_centered(Vector2i(540, 180))


func _resume_mode() -> void:
	_viewport.process_mode = Node.PROCESS_MODE_INHERIT
	_viewport.gui_disable_input = false


func _confirm_return() -> void:
	return_requested.emit()
