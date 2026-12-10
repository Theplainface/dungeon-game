extends Control

const RouteSession = preload("res://scripts/crypt/crypt_route_session.gd")

var _session: RouteSession = RouteSession.new()
var _seed_input: LineEdit
var _status: Label
var _graph: Control
var _complete: Button
var _history: RichTextLabel
var _buttons: Array[Button] = []


func _ready() -> void:
	var margin: MarginContainer = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge: String in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 20)
	var column: VBoxContainer = VBoxContainer.new()
	margin.add_child(column)
	var title: Label = Label.new()
	title.text = "THE CRYPT - ROUTE PROTOTYPE"
	column.add_child(title)
	var note: Label = Label.new()
	note.text = "Room gameplay is simulated. Floor structure will be revisited after the demo."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	var toolbar: HBoxContainer = HBoxContainer.new()
	column.add_child(toolbar)
	_seed_input = LineEdit.new()
	_seed_input.text = "123"
	_seed_input.placeholder_text = "Integer seed"
	_seed_input.custom_minimum_size.x = 180.0
	toolbar.add_child(_seed_input)
	var restart: Button = Button.new()
	restart.text = "Generate / Reset run"
	restart.pressed.connect(_restart)
	toolbar.add_child(restart)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_status)
	_graph = Control.new()
	_graph.custom_minimum_size.y = 180.0
	column.add_child(_graph)
	_graph.draw.connect(_draw_connections)
	_graph.resized.connect(_layout_choices)
	for index: int in range(3):
		var button: Button = Button.new()
		button.pressed.connect(_select.bind(index))
		_graph.add_child(button)
		_buttons.append(button)
	_complete = Button.new()
	_complete.text = "Complete room (debug simulation)"
	_complete.pressed.connect(_finish_room)
	column.add_child(_complete)
	_history = RichTextLabel.new()
	_history.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history.custom_minimum_size.y = 120.0
	column.add_child(_history)
	_session.changed.connect(_refresh)
	_restart()


func _restart() -> void:
	var text: String = _seed_input.text.strip_edges()
	if not text.is_valid_int():
		_status.text = "Invalid seed: enter a signed 64-bit integer. Existing route preserved."
		return
	if not _session.start(text.to_int()):
		_status.text = "Could not start route: invalid generation rules."


func _select(index: int) -> void:
	_session.select_room(index)


func _finish_room() -> void:
	_session.complete_room()


func _layout_choices() -> void:
	var slot: float = _graph.size.x / 3.0
	for index: int in range(_buttons.size()):
		_buttons[index].position = Vector2(slot * float(index) + 4.0, 100.0)
		_buttons[index].size = Vector2(maxf(1.0, slot - 8.0), 56.0)
	_graph.queue_redraw()


func _refresh() -> void:
	var state: Dictionary = _session.get_snapshot()
	var selected: int = state["selected_index"]
	_status.text = "Seed %d | Segment %d, room %d | Completed %d | %s" % [state["seed"], state["segment"], state["room_in_segment"], state["completed_rooms"], "Choose a room" if selected == -1 else "Choice locked - complete the room"]
	var choices: Array = state["choices"]
	for index: int in range(_buttons.size()):
		_buttons[index].text = "%d: %s%s" % [index + 1, String(choices[index]).capitalize(), " [selected]" if selected == index else ""]
		_buttons[index].disabled = selected != -1
		_buttons[index].modulate = Color(0.5, 1.0, 0.6) if selected == index else Color.WHITE
	_complete.disabled = selected == -1
	var history: Array = state["history"]
	var lines: PackedStringArray = ["Visited route (latest 30 completed rooms):"]
	if history.is_empty():
		lines.append("Start - no rooms completed.")
	for index: int in range(maxi(0, history.size() - 30), history.size()):
		var entry: Dictionary = history[index]
		lines.append("Room %d -> choice %d: %s [completed]" % [entry["room_number"], int(entry["choice_index"]) + 1, String(entry["room_type"]).capitalize()])
	_history.text = "\n".join(lines)
	_layout_choices()


func _draw_connections() -> void:
	var selected: int = _session.get_snapshot()["selected_index"]
	var origin: Vector2 = Vector2(_graph.size.x * 0.5, 20.0)
	_graph.draw_circle(origin, 9.0, Color(0.5, 0.75, 1.0))
	for index: int in range(_buttons.size()):
		var endpoint: Vector2 = _buttons[index].position + Vector2(_buttons[index].size.x * 0.5, 0.0)
		var color: Color = Color(0.5, 1.0, 0.6) if selected == index else Color(0.5, 0.5, 0.55)
		_graph.draw_line(origin, endpoint, color, 3.0, true)


func can_save_run() -> bool:
	return is_node_ready() and _session.can_save_run()


func export_run_state() -> Dictionary:
	return _session.export_run_state() if can_save_run() else {}


func validate_run_state(value: Variant) -> PackedStringArray:
	return _session.validate_run_state(value)


func restore_run_state(value: Variant) -> bool:
	if not is_node_ready() or not _session.restore_run_state(value):
		return false
	_seed_input.text = str(_session.get_snapshot()["seed"])
	return true
