extends VBoxContainer

## D06 three-mouth fork presentation hook (functional debug version).
## D07 replaces this with the animated corridor: keep the same two members.
##   present(view)        view = CryptGauntletRun.fork_view()
##   signal mouth_chosen  emitted with the mouth index (0 = left, 1 = middle, 2 = right)
## The presenter only shows what fork_view() gives it, so the hidden-information
## rules stay in the run logic, not in the art.

signal mouth_chosen(index: int)

const MOUTH_NAMES: Array[String] = ["Left mouth", "Middle mouth", "Right mouth"]


func present(view: Dictionary) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	if view.is_empty():
		return
	var title: Label = Label.new()
	title.text = "Choose a mouth (floor %d -> floor %d). Keys 1/2/3." % [view["from_floor"], view["to_floor"]] if view["room_id"] != "f1_gate" else "Choose a mouth into floor 1. Keys 1/2/3."
	add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	add_child(row)
	for mouth: Dictionary in view["mouths"]:
		var button: Button = Button.new()
		var lines: PackedStringArray = [MOUTH_NAMES[mouth["index"]], "\"%s\"" % mouth["omen_text"]]
		lines.append("Could be: %s" % " or ".join(PackedStringArray(mouth["possible_kinds"])))
		if mouth["revealed_kind"] != "":
			lines.append("Bell Rope says: %s" % mouth["revealed_kind"])
		button.text = "\n".join(lines)
		button.custom_minimum_size = Vector2(220, 90)
		var index: int = mouth["index"]
		button.pressed.connect(func() -> void: mouth_chosen.emit(index))
		row.add_child(button)
