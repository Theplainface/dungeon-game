extends Control

## D06 Crypt gauntlet debug scene (functional presentation; art is D07).
## Saves go to user://saves_d06_debug so the real game saves are never touched.
## The profile is read (never written) from user://saves if one exists.
##
## Keys outside combat: 1/2/3 pick a choice, exit or mouth. M toggles the debug
## map reveal. F5 auto-plays the current room. In combat the D02 keys apply.

const Run = preload("res://scripts/crypt/crypt_gauntlet_run.gd")
const Auto = preload("res://scripts/crypt/crypt_autopilot.gd")
const Generator = preload("res://scripts/crypt/crypt_floor_generator.gd")
const Coordinator = preload("res://scripts/state/save_coordinator.gd")
const Profile = preload("res://scripts/state/profile_state.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")
const CombatPanel = preload("res://scripts/crypt/crypt_combat_panel.gd")
const DEFAULT_SEED: int = 2026
const DEBUG_SAVE_ROOT: String = "user://saves_d06_debug"

## D07 hook: set to a scene whose root has present(view) and signal mouth_chosen.
@export var fork_presenter_scene: PackedScene

var registry: ContentRegistry = ContentRegistry.new()
var coordinator: RefCounted
var profile: RefCounted
var run: RefCounted

var _seed_box: SpinBox
var _floor_box: SpinBox
var _reveal_box: CheckBox
var _status_label: Label
var _title_label: Label
var _text_label: Label
var _result_label: Label
var _choice_box: VBoxContainer
var _map_label: Label
var _fork_presenter: Variant = null
var _main: Control
var _combat_layer: Control
var _combat_panel: Variant = null
var _message_label: Label
var _recovery_state: RefCounted = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	registry.load_all()
	coordinator = Coordinator.new(DEBUG_SAVE_ROOT)
	profile = Coordinator.new().load_profile()
	if profile == null:
		profile = Profile.new()
	run = Run.new(registry, coordinator)
	run.combat_started.connect(_on_combat_started)
	run.fork_presented.connect(_on_fork_presented)
	_build_ui()
	_message("Press New run, or Continue saved run. Debug saves: %s" % ProjectSettings.globalize_path(DEBUG_SAVE_ROOT))
	_refresh()


func _build_ui() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Color(0.07, 0.07, 0.1)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	_main = MarginContainer.new()
	for side: String in ["margin_left", "margin_top", "margin_right", "margin_bottom"]:
		_main.add_theme_constant_override(side, 12)
	_main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_main)
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_main.add_child(column)

	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	column.add_child(top)
	top.add_child(_label("Seed"))
	_seed_box = SpinBox.new()
	_seed_box.max_value = 999999999.0
	_seed_box.value = DEFAULT_SEED
	top.add_child(_seed_box)
	top.add_child(_button("New run", _on_new_run))
	top.add_child(_button("Continue saved run", _on_continue))
	top.add_child(_button("Save and quit", _on_save_quit))
	top.add_child(_button("Abandon", _on_abandon))
	var debug_row: HBoxContainer = HBoxContainer.new()
	debug_row.add_theme_constant_override("separation", 8)
	column.add_child(debug_row)
	top = debug_row
	top.add_child(_label("Debug: floor"))
	_floor_box = SpinBox.new()
	_floor_box.min_value = 1
	_floor_box.max_value = 10
	_floor_box.value = 5
	top.add_child(_floor_box)
	top.add_child(_button("Jump to floor", _on_jump_floor))
	top.add_child(_button("Jump to boss", _on_jump_boss))
	top.add_child(_button("Auto room (F5)", _on_auto_room))
	top.add_child(_button("Auto floor", _on_auto_floor))
	_reveal_box = CheckBox.new()
	_reveal_box.text = "Reveal map (M)"
	_reveal_box.toggled.connect(func(_on: bool) -> void: _refresh())
	top.add_child(_reveal_box)

	_message_label = _label("")
	_message_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.5))
	column.add_child(_message_label)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 24)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(body)
	var room_column: VBoxContainer = VBoxContainer.new()
	room_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room_column.add_theme_constant_override("separation", 8)
	body.add_child(room_column)
	_status_label = _label("")
	room_column.add_child(_status_label)
	_title_label = _label("")
	_title_label.add_theme_font_size_override("font_size", 22)
	room_column.add_child(_title_label)
	_text_label = _label("")
	_text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room_column.add_child(_text_label)
	_result_label = _label("")
	_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_result_label.add_theme_color_override("font_color", Color(0.7, 0.9, 1.0))
	room_column.add_child(_result_label)
	if fork_presenter_scene != null:
		_fork_presenter = fork_presenter_scene.instantiate()
	else:
		_fork_presenter = preload("res://scripts/crypt/crypt_fork_presenter.gd").new()
	_fork_presenter.connect("mouth_chosen", _on_mouth)
	room_column.add_child(_fork_presenter)
	_choice_box = VBoxContainer.new()
	room_column.add_child(_choice_box)
	var map_column: VBoxContainer = VBoxContainer.new()
	map_column.custom_minimum_size = Vector2(380, 0)
	body.add_child(map_column)
	_map_label = _label("")
	var mono: SystemFont = SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "monospace"])
	_map_label.add_theme_font_override("font", mono)
	map_column.add_child(_map_label)

	_combat_layer = ColorRect.new()
	(_combat_layer as ColorRect).color = Color(0.05, 0.05, 0.08)
	_combat_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat_layer.hide()
	add_child(_combat_layer)


# --- Actions ------------------------------------------------------------------------------

func _on_new_run() -> void:
	_close_combat()
	_recovery_state = null
	if not run.start_new(str(int(_seed_box.value)), profile):
		_message("Could not start a run (save failed).")
	else:
		_message("New run, seed %s. Inventory and consumables start empty; %d profile cards carried in." % [run.state.run_seed, run.state.entry_collection["cards"].size()])
	_refresh()


func _on_continue() -> void:
	_close_combat()
	var choice: Dictionary = coordinator.crypt_launch_choice()
	match choice["action"]:
		"continue":
			if run.resume(choice["state"]):
				_message("Resumed at room entry: %s (floor %d)." % [run.state.room_id, run.state.floor_index])
			else:
				_recovery_state = null
				_message("The saved route does not match this build. Nothing was deleted. Start a new run.")
		"new_run":
			_message("No active Crypt run saved. Start a new run.")
		"recovery_screen":
			_recovery_state = choice["restore_state"]
			_message("The Crypt save is damaged. Nothing was deleted. Choose Restore last checkpoint or Start new run below.")
	_refresh()


func _on_save_quit() -> void:
	if run.state == null or not run.state.is_resumable():
		_message("No active run to save.")
		return
	_close_combat()
	var ok: bool = run.save_and_quit()
	run = _fresh_run()
	_message("Saved at the current room's entry. Press Continue saved run to resume." if ok else "Save failed.")
	_refresh()


func _on_abandon() -> void:
	if run.state == null or not run.state.is_resumable():
		return
	_close_combat()
	run.abandon()
	_message("Run abandoned. Nothing carries over.")
	_refresh()


func _on_jump_floor() -> void:
	_close_combat()
	run.debug_jump_to_floor(str(int(_seed_box.value)), profile, int(_floor_box.value))
	_message("Debug: jumped to floor %d (full HP, empty strip)." % run.state.floor_index)
	_refresh()


func _on_jump_boss() -> void:
	_close_combat()
	run.debug_jump_to_boss(str(int(_seed_box.value)), profile)
	_message("Debug: jumped to the Crypt boss (full HP, empty strip).")
	_refresh()


func _on_auto_room() -> void:
	if run.state == null or run.outcome != "":
		return
	_auto_step()
	_refresh()


func _on_auto_floor() -> void:
	if run.state == null or run.outcome != "":
		return
	var start_floor: int = run.state.floor_index
	var guard: int = 0
	while run.outcome == "" and run.state.floor_index == start_floor and guard < 60:
		guard += 1
		_auto_step()
	_refresh()


func _auto_step() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = run.state.route.size()
	match run.phase:
		Run.PHASE_FORK:
			run.choose_mouth(0)
		Run.PHASE_CHOICE:
			run.choose_option(Auto._pick_choice(run, run.room_view()["choices"], rng, "first"))
		Run.PHASE_COMBAT:
			Auto.play_combat(run.combat_controller)
			_close_combat()
			run.finish_combat()
		Run.PHASE_EXIT:
			run.choose_exit(0)


func _on_mouth(index: int) -> void:
	if run.choose_mouth(index)["ok"]:
		_refresh()


func _on_choice(index: int) -> void:
	if run.phase == Run.PHASE_CHOICE:
		run.choose_option(index)
	elif run.phase == Run.PHASE_EXIT:
		run.choose_exit(index)
	_refresh()


func _on_restore() -> void:
	if _recovery_state == null or not run.resume(_recovery_state):
		_message("No valid checkpoint to restore. Start a new run.")
	else:
		coordinator.save_crypt(run.state)
		_message("Restored the last valid checkpoint.")
	_recovery_state = null
	_refresh()


func _on_combat_started(session: CombatSession, controller: CombatWheelController) -> void:
	_close_combat()
	var panel: Variant = CombatPanel.new()
	panel.configure(session, controller)
	panel.combat_closed.connect(_on_combat_closed)
	_combat_panel = panel
	_combat_layer.add_child(panel)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	var room: Dictionary = run.current_room()
	var where: String = "Crypt boss" if room.get("kind", "") == "boss" else ("Ambush" if room.get("kind", "") == "mystery" else "Combat room")
	header.add_child(_label("Floor %d/10  |  %s  |  %s" % [run.state.floor_index, where, run.state.room_id]))
	header.add_child(_button("Debug: auto-finish fight", func() -> void: panel.auto_finish()))
	_combat_layer.add_child(header)
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	header.position = Vector2(get_viewport_rect().size.x - header.get_combined_minimum_size().x - 12, 12)
	header.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_combat_layer.show()


func _on_combat_closed() -> void:
	_close_combat()
	run.finish_combat()
	_refresh()


func _on_fork_presented(view: Dictionary) -> void:
	if _fork_presenter != null:
		_fork_presenter.present(view)


func _close_combat() -> void:
	for child: Node in _combat_layer.get_children():
		_combat_layer.remove_child(child)
		child.queue_free()
	_combat_panel = null
	_combat_layer.hide()


func _fresh_run() -> RefCounted:
	var fresh: RefCounted = Run.new(registry, coordinator)
	fresh.combat_started.connect(_on_combat_started)
	fresh.fork_presented.connect(_on_fork_presented)
	return fresh


# --- View ---------------------------------------------------------------------------------

func _refresh() -> void:
	for child: Node in _choice_box.get_children():
		_choice_box.remove_child(child)
		child.queue_free()
	if run.state == null:
		_status_label.text = "No run."
		_title_label.text = "Crypt gauntlet (D06 debug)"
		_text_label.text = "Ten floors. Each floor has several paths and ends in a three-mouth fork; floor 10 ends in the Crypt boss. A new run starts with an empty pack and strip."
		_result_label.text = ""
		_fork_presenter.present({})
		_map_label.text = ""
		if _recovery_state != null:
			_choice_box.add_child(_button("Restore last checkpoint", _on_restore))
			_choice_box.add_child(_button("Start new run", _on_new_run))
		return
	var state: RefCounted = run.state
	var slots: PackedStringArray = []
	for slot: Variant in state.consumables.slots:
		slots.append("-" if slot == null else Catalog.display_name(slot["item_id"]))
	var gear: PackedStringArray = []
	for placement: Dictionary in state.inventory.placements:
		gear.append(placement["item_id"])
	_status_label.text = "Seed %s   Floor %d/10   Room %s   HP %d/%d   Status %s\nStrip: %s   Gear: %s   Route steps: %d   Autosaves: %d%s" % [
		state.run_seed, state.floor_index, state.room_id, state.hp, state.max_hp, state.status,
		" | ".join(slots), ", ".join(gear) if not gear.is_empty() else "(none)", state.route.size(), run.save_count,
		"" if run.last_save_ok else "   SAVE FAILED"]
	var view: Dictionary = run.room_view()
	_title_label.text = "%s  [%s]" % [view["name"], view["kind"]]
	_text_label.text = view["text"]
	_result_label.text = run.last_result
	_fork_presenter.present(run.fork_view() if run.phase == Run.PHASE_FORK else {})
	if run.phase == Run.PHASE_CHOICE:
		for choice: Dictionary in view["choices"]:
			var index: int = choice["index"]
			_choice_box.add_child(_button("%d. %s" % [index + 1, choice["label"]], func() -> void: _on_choice(index)))
	elif run.phase == Run.PHASE_EXIT:
		_choice_box.add_child(_label("Exits (you see the kind of room, not what is inside):"))
		for option: Dictionary in run.exit_options():
			var exit_index: int = option["index"]
			_choice_box.add_child(_button("%d. %s (%s)" % [exit_index + 1, option["label"], option["direction"]], func() -> void: _on_choice(exit_index)))
	elif run.phase == Run.PHASE_WON or run.phase == Run.PHASE_DEAD:
		_choice_box.add_child(_label("Run %s. Press New run to start again (nothing carries over)." % run.outcome))
	_map_label.text = _map_text()


## Text map of the current floor. Without Reveal, only visited rooms and the
## current room's exits are shown (fog), matching the hidden-information rules.
func _map_text() -> String:
	var floor: Dictionary = run.floor_layout(run.state.floor_index)
	var visited: Dictionary = _visited_rooms()
	var exits: Array = run.current_room().get("next", []) if run.phase == Run.PHASE_EXIT else []
	var lines: PackedStringArray = ["Floor %d map (top = start)%s" % [run.state.floor_index, "  REVEALED (debug)" if _reveal_box.button_pressed else ""]]
	for depth: int in floor["depth"]:
		var cells: PackedStringArray = []
		for lane: int in Generator.LANES:
			var id: String = Generator.room_id(run.state.floor_index, lane, depth)
			var room: Dictionary = floor["rooms"][id]
			var mark: String = "  ....  "
			if _reveal_box.button_pressed or visited.has(id) or exits.has(id):
				mark = " %-6s " % _short(room["kind"])
			if id == run.state.room_id:
				mark = "[%-6s]" % _short(room["kind"])
			cells.append(mark)
		lines.append(" ".join(cells))
		if _reveal_box.button_pressed:
			var links: PackedStringArray = []
			for lane: int in Generator.LANES:
				var room_links: PackedStringArray = []
				for next_id: String in floor["rooms"][Generator.room_id(run.state.floor_index, lane, depth)]["next"]:
					var target: Dictionary = floor["rooms"][next_id]
					room_links.append("v" if target["lane"] == lane or target["kind"] == "fork" or target["kind"] == "boss" else ("\\" if target["lane"] > lane else "/"))
				links.append("  %-6s " % "".join(room_links))
			lines.append(" ".join(links))
	var terminal: String = floor["terminal"]
	lines.append("         %s" % ("[BOSS]" if terminal == "f10_boss" else "[FORK]") + ("  <- you" if run.state.room_id == terminal else ""))
	if _reveal_box.button_pressed:
		lines.append("")
		for depth: int in floor["depth"]:
			for lane: int in Generator.LANES:
				var room: Dictionary = floor["rooms"][Generator.room_id(run.state.floor_index, lane, depth)]
				lines.append("%s %s %s" % [room["id"], room["kind"], str(room["content"])])
	return "\n".join(lines)


func _visited_rooms() -> Dictionary:
	var visited: Dictionary = {run.state.room_id: true}
	var replay_floor: int = 1
	var room: String = "f1_gate"
	var awaiting: bool = false
	for step: Dictionary in run.state.route:
		var rooms: Dictionary = run.floor_layout(replay_floor)["rooms"]
		if awaiting:
			awaiting = false
			continue
		if rooms[room]["kind"] == "fork":
			replay_floor = 1 if room == "f1_gate" else replay_floor + 1
			room = run.floor_layout(replay_floor)["entries"][int(step["choice_index"])]
		else:
			room = rooms[room]["next"][int(step["choice_index"])]
		visited[room] = true
		var kind: String = run.floor_layout(replay_floor)["rooms"][room]["kind"]
		awaiting = kind == "event" or kind == "mystery"
	return visited


static func _short(kind: String) -> String:
	match kind:
		"combat":
			return "FIGHT"
		"event":
			return "EVENT"
		"mystery":
			return "?"
		"shop":
			return "SHOP"
	return kind.to_upper()


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo or _combat_layer.visible:
		return
	if key.keycode >= KEY_1 and key.keycode <= KEY_3 and run.state != null:
		var index: int = key.keycode - KEY_1
		if run.phase == Run.PHASE_FORK:
			_on_mouth(index)
		elif run.phase == Run.PHASE_CHOICE or run.phase == Run.PHASE_EXIT:
			_on_choice(index)
	elif key.keycode == KEY_M:
		_reveal_box.button_pressed = not _reveal_box.button_pressed
	elif key.keycode == KEY_F5:
		_on_auto_room()
	else:
		return
	get_viewport().set_input_as_handled()


func _message(text_value: String) -> void:
	_message_label.text = text_value


func _label(text_value: String) -> Label:
	var label: Label = Label.new()
	label.text = text_value
	return label


func _button(text_value: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text_value
	button.pressed.connect(callback)
	return button
