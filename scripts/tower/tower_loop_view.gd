extends Control

## D05 Turris Deorum preview scene (placeholder visuals; D07 owns presentation).
## Top-down map with fog: only areas you have entered (or a map fragment showed) are drawn.
## Launch screen follows SaveCoordinator.tower_launch_choice(): New climb / Continue /
## "Resume interrupted run" (after an unclean exit) / Recovery screen. There is no Save button:
## the game autosaves at every room entry and after every combat turn.
##
## Keys: WASD or arrows move, F search, Enter climb (home base) or continue (after a fight).
## Debug (preview only): jump to any floor, jump to the boss, full heal, simulate a crash.

const SaveCoordinator = preload("res://scripts/state/save_coordinator.gd")
const Run = preload("res://scripts/tower/tower_run.gd")
const Gen = preload("res://scripts/tower/tower_floor_generator.gd")
const Insects = preload("res://scripts/tower/tower_insects.gd")
const CombatPanel = preload("res://scripts/tower/tower_combat_panel.gd")
const Tower = preload("res://scripts/state/tower_state.gd")

## Preview saves live apart from the real game saves until D08 wires the Tower into the menu.
@export var save_root: String = "user://d05_tower_preview"

const COLORS: Dictionary = {
	"fog": Color(0.03, 0.03, 0.05),
	"floor": Color(0.36, 0.34, 0.30),
	"corridor": Color(0.28, 0.27, 0.25),
	"wall": Color(0.16, 0.12, 0.10),
	"player": Color(0.35, 0.75, 1.0),
	"lever": Color(0.95, 0.80, 0.20),
	"lever_on": Color(0.45, 0.90, 0.35),
	"slope": Color(0.55, 0.55, 0.60),
	"stairs": Color(0.95, 0.95, 0.95),
	"spikes": Color(0.85, 0.20, 0.20),
	"vent": Color(1.0, 0.50, 0.10),
	"event": Color(0.30, 0.85, 0.85),
	"secret": Color(0.70, 0.50, 0.90),
	"teleporter": Color(0.60, 0.20, 0.90),
	"mana_mite": Color(0.40, 0.95, 0.55),
	"shell_beetle": Color(0.80, 0.60, 0.25),
	"glass_wasp": Color(0.85, 0.95, 1.0),
	"brood_matron": Color(0.85, 0.15, 0.55),
}

var registry: ContentRegistry = ContentRegistry.new()
var saves: RefCounted
var run: RefCounted = null
var launch_choice: Dictionary = {}

var _launch: CenterContainer
var _launch_title: Label
var _launch_text: Label
var _launch_buttons: VBoxContainer
var _seed_edit: LineEdit
var _game: HBoxContainer
var _map: Control
var _status: Label
var _legend: Label
var _log: RichTextLabel
var _home_box: VBoxContainer
var _floor_spin: SpinBox
var _combat_panel: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	registry.load_all()
	saves = SaveCoordinator.new(save_root)
	_build()
	show_launch()


# --- Launch screen ------------------------------------------------------------------------------

## Reads the disk like a fresh start of the game would.
func show_launch() -> void:
	_close_combat()
	run = null
	launch_choice = saves.tower_launch_choice()
	_game.hide()
	_launch.show()
	for child: Node in _launch_buttons.get_children():
		_launch_buttons.remove_child(child)
		child.queue_free()
	match String(launch_choice["action"]):
		"new_run":
			_launch_title.text = "Turris Deorum"
			_launch_text.text = "No climb yet. Start one with the starter kit."
			_add_launch_button("Start new climb", _on_new_climb)
		"continue":
			var state: RefCounted = launch_choice["state"]
			_launch_title.text = "Turris Deorum"
			_launch_text.text = "Climb %s. You are at the %s. HP %d/%d." % [state.tower_seed, "teleporter (floor 10 checkpoint)" if state.checkpoint_floor > 0 else "home base", state.hp, state.max_hp]
			_add_launch_button("Continue climb", _on_continue)
			_add_launch_button("Start new climb (replaces this one)", _on_new_climb)
		"resume_interrupted":
			var state: RefCounted = launch_choice["state"]
			_launch_title.text = "Resume interrupted run"
			_launch_text.text = "The game did not close normally last time.\nResume puts you back exactly where it stopped: floor %d%s." % [int(state.location["floor_index"]), ", in a fight" if launch_choice.get("combat") != null else ""]
			_add_launch_button("Resume interrupted run", _on_continue)
			_add_launch_button("Start new climb (replaces this one)", _on_new_climb)
		"recovery_screen":
			_launch_title.text = "Save problem"
			_launch_text.text = "A save file could not be read. Nothing was deleted.\n%s" % launch_choice.get("detail", "")
			_add_launch_button("Restore last checkpoint", _on_restore_checkpoint)
			_add_launch_button("Start new run", _on_discard_new)


func _add_launch_button(text_value: String, callback: Callable) -> void:
	var button: Button = Button.new()
	button.text = text_value
	button.pressed.connect(callback)
	_launch_buttons.add_child(button)


func _seed_text() -> String:
	var digits: String = ""
	for character: String in _seed_edit.text.strip_edges():
		if character >= "0" and character <= "9":
			digits += character
	return digits if digits != "" else "1001"


func _on_new_climb() -> void:
	var fresh: RefCounted = Run.new(registry, saves)
	if not fresh.start_new(_seed_text()):
		_launch_text.text = "Could not write the save files."
		return
	_attach_run(fresh)


func _on_continue() -> void:
	var loaded: RefCounted = Run.new(registry, saves)
	var result: Dictionary = loaded.load_choice(launch_choice)
	if not result["ok"]:
		_launch_text.text = "This save could not be restored: %s" % result["error"]
		return
	_attach_run(loaded)


func _on_restore_checkpoint() -> void:
	if saves.restore_tower_checkpoint(launch_choice.get("restore_state")):
		show_launch()


func _on_discard_new() -> void:
	saves.discard_to_new_tower(_seed_text())
	show_launch()


func _attach_run(value: RefCounted) -> void:
	run = value
	run.changed.connect(_refresh)
	run.combat_started.connect(_open_combat)
	_launch.hide()
	_game.show()
	if run.fight != null:
		_open_combat()
	_refresh()


# --- Game screen --------------------------------------------------------------------------------

func _refresh() -> void:
	if run == null:
		return
	var tower: RefCounted = run.tower
	var mode: String = run.mode()
	var lines: PackedStringArray = []
	match mode:
		"home":
			lines.append("HOME BASE (not a floor)")
		"teleporter":
			lines.append("TELEPORTER - floor 10 checkpoint")
		_:
			lines.append("FLOOR %d / %d" % [run.floor_index(), Tower.FLOOR_COUNT])
	lines.append("HP %d / %d" % [tower.hp, tower.max_hp])
	if mode == "floor" or mode == "combat":
		if run.floor["boss"].is_empty():
			lines.append("Lever: %s" % ("pulled - stairs are up" if run.lever_pulled() else "not found yet"))
		else:
			lines.append("Boss: %s" % ("beaten - step into the portal" if tower.boss_defeated else "the Brood Matron waits"))
		lines.append("Areas revealed: %d / %d" % [run.revealed_areas().size(), run.floor["area_ids"].size()])
	var strip: PackedStringArray = []
	for slot: Variant in tower.consumables.slots:
		strip.append("-" if slot == null else String(slot["item_id"]).replace("_", " "))
	lines.append("Strip: " + " | ".join(strip))
	lines.append("Climb %s, shuffle %d" % [tower.tower_seed, tower.shuffle_epoch])
	_status.text = "\n".join(lines)
	_home_box.visible = mode == "home" or mode == "teleporter"
	(_home_box.get_child(0) as Button).visible = mode == "home"
	(_home_box.get_child(1) as Label).text = "You stand on the black-void portal. The demo ends here; the Tower above floor 10 is not built." if mode == "teleporter" else "Safe. Your inventory is here. Climb when ready (Enter)."
	_log.text = "\n".join(PackedStringArray(run.messages))
	_log.scroll_to_line.call_deferred(maxi(_log.get_line_count() - 1, 0))
	_map.queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if run == null or key_event == null or not key_event.pressed or key_event.echo or _combat_panel != null:
		return
	var dir: int = -1
	match key_event.keycode:
		KEY_W, KEY_UP:
			dir = 0
		KEY_D, KEY_RIGHT:
			dir = 1
		KEY_S, KEY_DOWN:
			dir = 2
		KEY_A, KEY_LEFT:
			dir = 3
		KEY_F:
			run.search()
		KEY_ENTER, KEY_KP_ENTER:
			if run.mode() == "home":
				run.climb_from_home()
		_:
			return
	if dir >= 0:
		run.move(dir)
	_refresh()
	get_viewport().set_input_as_handled()


func _open_combat() -> void:
	if _combat_panel != null or run == null or run.fight == null:
		return
	var panel: Control = CombatPanel.new()
	panel.configure(run)
	panel.combat_closed.connect(_on_combat_closed)
	var backdrop: ColorRect = ColorRect.new()
	backdrop.color = Color(0.05, 0.05, 0.07, 1.0)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.add_child(panel)
	add_child(backdrop)
	_combat_panel = backdrop
	_game.hide()


func _on_combat_closed() -> void:
	_close_combat()
	if run != null and run.fight != null:
		run.finish_fight()
	_refresh()


func _close_combat() -> void:
	if _combat_panel != null:
		remove_child(_combat_panel)
		_combat_panel.queue_free()
		_combat_panel = null
		if run != null:
			_game.show()


func _on_quit() -> void:
	if run != null and run.fight == null:
		run.quit()
		show_launch()


func _on_abandon() -> void:
	if run != null and run.fight == null:
		run.abandon()
		_refresh()


func _on_debug_jump() -> void:
	if run != null:
		run.debug_jump(int(_floor_spin.value))
		_refresh()


func _on_debug_boss() -> void:
	if run != null:
		run.debug_jump_boss()
		_refresh()


func _on_debug_heal() -> void:
	if run != null:
		run.debug_full_heal()


## Same as killing the game: nothing is written, the next launch reads what is on disk.
func _on_simulate_crash() -> void:
	show_launch()


# --- Map drawing --------------------------------------------------------------------------------

func _draw_map() -> void:
	_map.draw_rect(Rect2(Vector2.ZERO, _map.size), COLORS["fog"])
	if run == null or run.floor.is_empty():
		var text_value: String = "Home base" if run != null and run.mode() == "home" else "Teleporter"
		_map.draw_string(get_theme_default_font(), Vector2(24, 48), text_value, HORIZONTAL_ALIGNMENT_LEFT, -1, 28)
		return
	var floor: Dictionary = run.floor
	var cell_px: float = floorf(minf(_map.size.x / float(floor["width"]), _map.size.y / float(floor["height"])))
	var origin: Vector2 = (_map.size - Vector2(floor["width"], floor["height"]) * cell_px) * 0.5
	for y: int in int(floor["height"]):
		for x: int in int(floor["width"]):
			var cell: Vector2i = Vector2i(x, y)
			var rect: Rect2 = Rect2(origin + Vector2(x, y) * cell_px, Vector2.ONE * cell_px)
			if run.is_walkable(cell) or cell == floor["slope"]:
				if run.is_revealed(cell):
					var area: String = Gen.area_of(floor, cell)
					_map.draw_rect(rect.grow(-0.5), COLORS["corridor"] if area.begins_with("c") else COLORS["floor"])
			elif _touches_revealed(cell):
				_map.draw_rect(rect, COLORS["wall"])
	for hazard: Dictionary in floor["hazards"]:
		if run.is_revealed(hazard["cell"]):
			var hot: bool = hazard["kind"] == "spikes" or run.vent_active(hazard)
			_mark(origin, cell_px, hazard["cell"], COLORS[hazard["kind"]] if hot else COLORS[hazard["kind"]].darkened(0.6), "^" if hazard["kind"] == "spikes" else "~")
	for event: Dictionary in floor["events"]:
		if run.is_revealed(event["cell"]) and not run.runtime["used_events"].has(event["id"]):
			_mark(origin, cell_px, event["cell"], COLORS["event"], {"shrine": "+", "cache": "$", "map_fragment": "M"}[event["kind"]])
	for secret: Dictionary in floor["secrets"]:
		if run.runtime["opened_secrets"].has(secret["id"]) and not run.runtime["looted"].has(secret["id"]):
			_mark(origin, cell_px, secret["alcove"], COLORS["secret"], "?")
	if floor["boss"].is_empty():
		if run.is_revealed(floor["lever"]):
			_mark(origin, cell_px, floor["lever"], COLORS["lever_on"] if run.lever_pulled() else COLORS["lever"], "L")
		if run.is_revealed(floor["slope"]):
			_mark(origin, cell_px, floor["slope"], COLORS["stairs"] if run.lever_pulled() else COLORS["slope"], "=" if run.lever_pulled() else "/")
	elif run.teleporter_open():
		_mark(origin, cell_px, floor["teleporter"], COLORS["teleporter"], "O")
	for enemy: Dictionary in run.runtime["enemies"]:
		if run.is_revealed(enemy["cell"]):
			var label: String = "B" if enemy["type"] == Insects.BOSS_TYPE else String(enemy["state"]).left(1).to_upper()
			_mark(origin, cell_px, enemy["cell"], COLORS[enemy["type"]], label, true)
	var player_rect: Rect2 = Rect2(origin + Vector2(run.player_cell()) * cell_px, Vector2.ONE * cell_px)
	_map.draw_circle(player_rect.get_center(), cell_px * 0.42, COLORS["player"])
	var facing: Vector2 = Vector2(run.DIR_VECTORS[int(run.tower.location["facing"])])
	_map.draw_line(player_rect.get_center(), player_rect.get_center() + facing * cell_px * 0.5, Color.WHITE, 2.0)


func _touches_revealed(cell: Vector2i) -> bool:
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			var near: Vector2i = cell + Vector2i(dx, dy)
			if near != cell and run.is_revealed(near) and (run.is_walkable(near) or near == run.floor["slope"]):
				return true
	return false


func _mark(origin: Vector2, cell_px: float, cell: Vector2i, color: Color, glyph: String, round_mark: bool = false) -> void:
	var rect: Rect2 = Rect2(origin + Vector2(cell) * cell_px, Vector2.ONE * cell_px)
	if round_mark:
		_map.draw_circle(rect.get_center(), cell_px * 0.40, color)
	else:
		_map.draw_rect(rect.grow(-cell_px * 0.12), color)
	var font: Font = get_theme_default_font()
	var font_size: int = int(cell_px * 0.6)
	var text_size: Vector2 = font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	_map.draw_string(font, rect.get_center() + Vector2(-text_size.x * 0.5, font_size * 0.35), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.BLACK)


# --- Layout -------------------------------------------------------------------------------------

func _build() -> void:
	var background: ColorRect = ColorRect.new()
	background.color = Color(0.08, 0.08, 0.10)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	_game = HBoxContainer.new()
	_game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_game.add_theme_constant_override("separation", 12)
	add_child(_game)
	_map = Control.new()
	_map.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.draw.connect(_draw_map)
	_map.resized.connect(_map.queue_redraw)
	_game.add_child(_map)

	var side: VBoxContainer = VBoxContainer.new()
	side.custom_minimum_size = Vector2(380, 0)
	side.add_theme_constant_override("separation", 6)
	_game.add_child(side)
	_status = Label.new()
	side.add_child(_status)
	_home_box = VBoxContainer.new()
	var climb: Button = Button.new()
	climb.text = "Climb the Tower (Enter)"
	climb.focus_mode = Control.FOCUS_NONE
	climb.pressed.connect(func() -> void:
		if run != null:
			run.climb_from_home())
	_home_box.add_child(climb)
	var home_text: Label = Label.new()
	home_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_home_box.add_child(home_text)
	side.add_child(_home_box)
	_legend = Label.new()
	_legend.text = "Move WASD/arrows   Search F\nL lever  / slope  = stairs  O portal\n^ spikes  ~ vent  + shrine  $ cache  M map\n? hidden chest   insects: I/P/C/R = idle/patrol/chase/return\nAutosaves at every room entry and fight turn."
	_legend.add_theme_font_size_override("font_size", 12)
	side.add_child(_legend)
	var row: HBoxContainer = HBoxContainer.new()
	side.add_child(row)
	_add_button(row, "Quit to menu", _on_quit, "Keeps every item. Reshuffles floors above the checkpoint. Full HP.")
	_add_button(row, "Abandon climb", _on_abandon, "Same as death: this climb's pickups are lost, gear loses durability, reshuffle.")
	var debug_title: Label = Label.new()
	debug_title.text = "DEBUG (preview only)"
	debug_title.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3))
	side.add_child(debug_title)
	var debug_row: HBoxContainer = HBoxContainer.new()
	side.add_child(debug_row)
	_floor_spin = SpinBox.new()
	_floor_spin.min_value = 1
	_floor_spin.max_value = Tower.FLOOR_COUNT
	_floor_spin.value = 5
	debug_row.add_child(_floor_spin)
	_add_button(debug_row, "Jump to floor", _on_debug_jump)
	_add_button(debug_row, "Jump to boss", _on_debug_boss)
	var debug_row2: HBoxContainer = HBoxContainer.new()
	side.add_child(debug_row2)
	_add_button(debug_row2, "Full heal", _on_debug_heal)
	_add_button(debug_row2, "Simulate crash", _on_simulate_crash, "Drops everything in memory without saving, like killing the game.")
	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	side.add_child(_log)

	_launch = CenterContainer.new()
	_launch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_launch)
	var box: VBoxContainer = VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 0)
	box.add_theme_constant_override("separation", 10)
	_launch.add_child(box)
	_launch_title = Label.new()
	_launch_title.add_theme_font_size_override("font_size", 28)
	box.add_child(_launch_title)
	_launch_text = Label.new()
	_launch_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_launch_text)
	var seed_row: HBoxContainer = HBoxContainer.new()
	var seed_label: Label = Label.new()
	seed_label.text = "Seed for a new climb"
	seed_row.add_child(seed_label)
	_seed_edit = LineEdit.new()
	_seed_edit.text = "1001"
	_seed_edit.custom_minimum_size = Vector2(140, 0)
	seed_row.add_child(_seed_edit)
	box.add_child(seed_row)
	_launch_buttons = VBoxContainer.new()
	box.add_child(_launch_buttons)


func _add_button(parent: Node, text_value: String, callback: Callable, tooltip: String = "") -> void:
	var button: Button = Button.new()
	button.text = text_value
	button.tooltip_text = tooltip
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	parent.add_child(button)
