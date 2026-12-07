extends Control

const ROLLS_SHOWN: int = 5
const TREE_MIN_HEIGHT: float = 300.0

var _registry: ContentRegistry = ContentRegistry.new()
var _tree: Tree
var _table_picker: OptionButton
var _seed_box: SpinBox
var _result_label: Label
var _status_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_registry.load_all()
	_build_ui()
	_populate_tree()
	_refresh_status()


func _make_label(text_value: String) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	return label


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		margin.add_theme_constant_override(side, 12)
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	margin.add_child(column)

	_status_label = Label.new()
	column.add_child(_status_label)

	var roll_row: HBoxContainer = HBoxContainer.new()
	roll_row.add_theme_constant_override("separation", 8)
	column.add_child(roll_row)
	roll_row.add_child(_make_label("Table"))
	_table_picker = OptionButton.new()
	for table_id: StringName in _registry.table_ids():
		_table_picker.add_item(String(table_id))
	roll_row.add_child(_table_picker)
	roll_row.add_child(_make_label("Seed"))
	_seed_box = SpinBox.new()
	_seed_box.min_value = 0.0
	_seed_box.max_value = 999999999.0
	_seed_box.step = 1.0
	_seed_box.value = 12345.0
	roll_row.add_child(_seed_box)
	var roll_button: Button = Button.new()
	roll_button.text = "Roll"
	roll_button.pressed.connect(_on_roll_pressed)
	roll_row.add_child(roll_button)
	_result_label = Label.new()
	roll_row.add_child(_result_label)

	_tree = Tree.new()
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.custom_minimum_size = Vector2(0.0, TREE_MIN_HEIGHT)
	_tree.columns = 2
	_tree.hide_root = true
	_tree.set_column_expand(0, true)
	_tree.set_column_expand(1, true)
	column.add_child(_tree)


func _group_of(item: ContentData) -> String:
	var relative: String = item.resource_path.trim_prefix(ContentRegistry.ROOT + "/")
	return relative.get_slice("/", 0)


func _populate_tree() -> void:
	_tree.clear()
	var root: TreeItem = _tree.create_item()
	var groups: Dictionary = {}
	for id: StringName in _registry.item_ids():
		var item: ContentData = _registry.get_item(id)
		var group_name: String = _group_of(item)
		if not groups.has(group_name):
			var new_group: TreeItem = _tree.create_item(root)
			new_group.set_text(0, group_name.capitalize())
			groups[group_name] = new_group
		var group_item: TreeItem = groups[group_name]
		var row: TreeItem = _tree.create_item(group_item)
		row.set_text(0, "%s  (%s)" % [item.display_name, item.id])
		row.set_text(1, item.describe())

	if _registry.table_count() == 0:
		return
	var tables_root: TreeItem = _tree.create_item(root)
	tables_root.set_text(0, "Drop Tables")
	for table_id: StringName in _registry.table_ids():
		var table: DropTable = _registry.get_table(table_id)
		var total: float = table.total_weight()
		var table_row: TreeItem = _tree.create_item(tables_root)
		table_row.set_text(0, String(table.id))
		if table.requires_curse:
			table_row.set_text(1, "curse required")
		for entry: DropEntry in table.entries:
			var share: float = 0.0
			if total > 0.0:
				share = entry.weight / total * 100.0
			var entry_row: TreeItem = _tree.create_item(table_row)
			entry_row.set_text(0, String(entry.item_id))
			entry_row.set_text(1, "weight %s (%.1f%%)" % [entry.weight, share])


func _refresh_status() -> void:
	var problems: PackedStringArray = _registry.validate()
	var summary: String = "Items %d | Stats %d | Tables %d | " % [
		_registry.item_count(), _registry.stat_count(), _registry.table_count()]
	if problems.is_empty():
		_status_label.text = summary + "Validation: OK"
	else:
		_status_label.text = summary + "Validation problems: " + "; ".join(problems)


func _on_roll_pressed() -> void:
	if _table_picker.item_count == 0:
		return
	_seed_box.apply()
	var table_id: StringName = StringName(_table_picker.get_item_text(_table_picker.selected))
	var table: DropTable = _registry.get_table(table_id)
	if table == null:
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(_seed_box.value)
	var results: PackedStringArray = []
	for i: int in ROLLS_SHOWN:
		results.append(String(table.roll(rng)))
	_result_label.text = "  " + ", ".join(results)
