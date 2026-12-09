extends Control

const CELL: int = 64
const GRID_ORIGIN: Vector2 = Vector2(32, 128)

var _grid: InventoryGrid
var _drag_id: StringName = &""
var _drag_data: InventoryItemData
var _drag_turns: int = 0
var _grab_offset: Vector2i = Vector2i.ZERO
var _next_id: int = 1
var _status: Label


func _ready() -> void:
	var instructions: Label = Label.new()
	instructions.position = Vector2(32, 16)
	instructions.text = "M5 Inventory — drag items with left mouse.\nR: rotate while dragging (anchor snaps to cursor). Escape: cancel."
	add_child(instructions)
	var reset_button: Button = Button.new()
	reset_button.position = Vector2(32, 76)
	reset_button.text = "Reset"
	reset_button.pressed.connect(_reset)
	add_child(reset_button)
	var add_button: Button = Button.new()
	add_button.position = Vector2(132, 76)
	add_button.text = "Add 1-cell item"
	add_button.pressed.connect(_add_dot)
	add_child(add_button)
	_status = Label.new()
	_status.position = Vector2(32, 408)
	add_child(_status)
	_reset()


func _make_item(item_id: StringName, title: String, shape: Array[Vector2i]) -> InventoryItemData:
	var data: InventoryItemData = InventoryItemData.new()
	data.id = item_id
	data.display_name = title
	data.cells = shape
	return data


func _reset() -> void:
	_cancel_drag()
	_grid = InventoryGrid.new()
	_grid.changed.connect(queue_redraw)
	_next_id = 1
	_grid.add_item(&"bar", _make_item(&"debug_bar", "Bar", [Vector2i.ZERO, Vector2i(1, 0), Vector2i(2, 0)]), Vector2i.ZERO)
	_grid.add_item(&"elbow", _make_item(&"debug_elbow", "L shape", [Vector2i.ZERO, Vector2i(0, 1), Vector2i(1, 1)]), Vector2i(3, 0))
	_grid.add_item(&"square", _make_item(&"debug_square", "Square", [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]), Vector2i(0, 2))
	_status.text = "Ready. Green preview fits; red preview is blocked."
	queue_redraw()


func _add_dot() -> void:
	_cancel_drag()
	var data: InventoryItemData = _make_item(&"debug_dot", "Dot", [Vector2i.ZERO])
	var dimensions: Vector2i = _grid.get_size()
	for y: int in range(dimensions.y):
		for x: int in range(dimensions.x):
			var cell: Vector2i = Vector2i(x, y)
			if _grid.can_place(data, cell):
				var instance_id: StringName = StringName("dot_%d" % _next_id)
				if _grid.add_item(instance_id, data, cell):
					_next_id += 1
					_status.text = "Added %s." % instance_id
				return
	_status.text = "Inventory full: new item rejected; existing items unchanged."


func _mouse_cell() -> Vector2i:
	var point: Vector2 = (get_local_mouse_position() - GRID_ORIGIN) / float(CELL)
	return Vector2i(floori(point.x), floori(point.y))


func _preview_origin() -> Vector2i:
	return _mouse_cell() - _grab_offset


func _cancel_drag() -> void:
	_drag_id = &""
	_drag_data = null
	queue_redraw()


func _input(event: InputEvent) -> void:
	if _grid == null:
		return
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			var instance_id: StringName = _grid.item_at(_mouse_cell())
			if instance_id != &"":
				var placement: Dictionary = _grid.get_placement(instance_id)
				_drag_id = instance_id
				_drag_data = placement["data"]
				_drag_turns = placement["turns"]
				var origin: Vector2i = placement["origin"]
				_grab_offset = _mouse_cell() - origin
				_status.text = "Dragging %s." % _drag_data.display_name
				queue_redraw()
		elif _drag_id != &"":
			var moved: bool = _grid.move_item(_drag_id, _preview_origin(), _drag_turns)
			_status.text = "Placed item." if moved else "Invalid drop: original placement kept."
			_cancel_drag()
	elif event is InputEventMouseMotion and _drag_id != &"":
		queue_redraw()
	elif event is InputEventKey and _drag_id != &"":
		var key: InputEventKey = event
		if not key.pressed or key.echo:
			return
		if key.keycode == KEY_R:
			_drag_turns = posmod(_drag_turns + 1, 4)
			_grab_offset = Vector2i.ZERO
			queue_redraw()
		elif key.keycode == KEY_ESCAPE:
			_status.text = "Drag cancelled; original placement kept."
			_cancel_drag()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_drag()


func _cell_rect(cell: Vector2i) -> Rect2:
	return Rect2(GRID_ORIGIN + Vector2(cell) * CELL + Vector2(2, 2), Vector2(CELL - 4, CELL - 4))


func _draw() -> void:
	if _grid == null:
		return
	var dimensions: Vector2i = _grid.get_size()
	for y: int in range(dimensions.y):
		for x: int in range(dimensions.x):
			draw_rect(_cell_rect(Vector2i(x, y)), Color(0.16, 0.18, 0.22))
	for instance_id: StringName in _grid.item_ids():
		var color: Color = Color.from_hsv(float(absi(String(instance_id).hash()) % 360) / 360.0, 0.5, 0.8)
		if instance_id == _drag_id:
			color.a = 0.25
		for cell: Vector2i in _grid.occupied_cells(instance_id):
			draw_rect(_cell_rect(cell), color)
			draw_string(ThemeDB.fallback_font, _cell_rect(cell).position + Vector2(5, 33), String(instance_id).left(1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	if _drag_id != &"":
		var origin: Vector2i = _preview_origin()
		var valid: bool = _grid.can_place(_drag_data, origin, _drag_turns, _drag_id)
		var preview_color: Color = Color(0.2, 0.9, 0.4, 0.7) if valid else Color(1.0, 0.2, 0.2, 0.7)
		for offset: Vector2i in _drag_data.rotated_cells(_drag_turns):
			draw_rect(_cell_rect(origin + offset), preview_color)
