extends Node3D

const SpireRun = preload("res://scripts/spire/spire_run.gd")
const RoomView = preload("res://scripts/spire/spire_dungeon_room.gd")
const CombatPanel = preload("res://scripts/spire/spire_combat_panel.gd")
const ROOM_SCENE: PackedScene = preload("res://scenes/spire/spire_dungeon_room.tscn")

@export var seed_value: int = 123

var _registry: ContentRegistry = ContentRegistry.new()
var _run: SpireRun = SpireRun.new()
var _room: RoomView
var _hud: CanvasLayer
var _combat_layer: CanvasLayer
var _combat_panel: CombatPanel
var _status: Label
var _message: Label
var _loot_label: Label
var _checkpoint_button: Button
var _restart_button: Button
var _transitioning: bool = false


func _ready() -> void:
	_registry.load_all()
	_build_hud()
	_start_run()


func _build_hud() -> void:
	_hud = CanvasLayer.new()
	_hud.layer = 10
	add_child(_hud)
	var panel: PanelContainer = PanelContainer.new()
	_hud.add_child(panel)
	panel.anchor_right = 1.0
	panel.offset_left = 12.0
	panel.offset_right = -12.0
	panel.offset_top = 80.0
	var column: VBoxContainer = VBoxContainer.new()
	panel.add_child(column)
	_status = Label.new()
	column.add_child(_status)
	_message = Label.new()
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_message)
	_loot_label = Label.new()
	_loot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_loot_label)
	var buttons: HBoxContainer = HBoxContainer.new()
	column.add_child(buttons)
	_checkpoint_button = Button.new()
	_checkpoint_button.text = "Return to checkpoint"
	_checkpoint_button.focus_mode = Control.FOCUS_NONE
	_checkpoint_button.pressed.connect(_on_checkpoint_pressed)
	buttons.add_child(_checkpoint_button)
	_restart_button = Button.new()
	_restart_button.text = "Restart run (same seed)"
	_restart_button.focus_mode = Control.FOCUS_NONE
	_restart_button.pressed.connect(_on_restart_pressed)
	buttons.add_child(_restart_button)
	_combat_layer = CanvasLayer.new()
	_combat_layer.layer = 20
	add_child(_combat_layer)


func _start_run() -> void:
	if not _run.start(_registry, seed_value):
		_message.text = "Spire run could not start: check registered floor content."
		_checkpoint_button.disabled = true
		_restart_button.disabled = true
		if is_instance_valid(_room):
			_room.set_exploration_enabled(false)
		return
	if is_instance_valid(_room):
		remove_child(_room)
		_room.queue_free()
	_room = ROOM_SCENE.instantiate() as RoomView
	_room.floor_data = _run.get_floor_data()
	add_child(_room)
	var grid_player: GridPlayer = _room.get_node("GridPlayer") as GridPlayer
	grid_player.stepped.connect(_on_player_stepped)
	_message.text = "Explore the floor. Red markers start combat; the blue marker activates the checkpoint."
	_refresh_hud()


func _on_player_stepped(cell: Vector2i) -> void:
	if not _run.move_to(cell):
		_room.set_exploration_enabled(false)
		_message.text = "Exploration stopped: visible player and run position disagree. Restart the run."
		return
	if _run.checkpoint_active:
		_room.set_teleport_active()
	if _run.combat != null:
		_open_combat()
	elif _run.checkpoint_active and cell == Vector2i(_run.get_floor_data()["teleport"]):
		_message.text = "Checkpoint active. Returning here preserves this floor, HP, cleared encounters and loot."
	_refresh_hud()


func _open_combat() -> void:
	_room.set_exploration_enabled(false)
	_hud.hide()
	_combat_panel = CombatPanel.new()
	_combat_panel.configure(_run.combat)
	_combat_panel.combat_closed.connect(_on_combat_closed)
	var background: ColorRect = ColorRect.new()
	background.color = Color(0.06, 0.06, 0.08, 1.0)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_panel.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_combat_layer.add_child(_combat_panel)


func _on_combat_closed() -> void:
	var outcome: StringName = _run.finish_combat()
	if outcome == &"":
		return
	_combat_layer.remove_child(_combat_panel)
	_combat_panel.queue_free()
	_combat_panel = null
	for cell: Vector2i in _run.cleared_cells():
		_room.clear_encounter_marker(cell)
	_hud.show()
	_room.set_exploration_enabled(not _run.defeated and not _transitioning)
	_message.text = "Victory: encounter cleared and loot recorded. HP carries forward." if outcome == &"victory" else "Defeated. Restart the run to try again; defeat awards no loot."
	_refresh_hud()


func _on_checkpoint_pressed() -> void:
	if _transitioning or not _run.checkpoint_active or _run.combat != null or _run.defeated:
		return
	_transitioning = true
	_room.set_exploration_enabled(false)
	_refresh_hud()
	# Let any already-running movement or turn tween finish before relocation.
	await get_tree().create_timer(maxf(GridPlayer.STEP_SECONDS, GridPlayer.TURN_SECONDS) + 0.05).timeout
	if _run.return_to_checkpoint():
		_room.return_to_teleport()
		_message.text = "Returned to checkpoint. Floor, HP, cleared encounters and loot retained."
	_transitioning = false
	_room.set_exploration_enabled(_run.combat == null and not _run.defeated)
	_refresh_hud()


func _on_restart_pressed() -> void:
	if _transitioning or _run.combat != null:
		return
	_start_run()


func _refresh_hud() -> void:
	if _run.player == null:
		return
	var data: Dictionary = _run.get_floor_data()
	_status.text = "Spire | Seed %d | HP %.1f/%.1f | Encounters %d/%d | Checkpoint: %s" % [seed_value, _run.player.hp, _run.player.max_hp(), _run.cleared_cells().size(), data["encounters"].size(), "active" if _run.checkpoint_active else "inactive"]
	var names: PackedStringArray = []
	for item_id: StringName in _run.loot_ids():
		names.append(String(item_id))
	_loot_label.text = "Loot results: " + (", ".join(names) if not names.is_empty() else "none")
	_checkpoint_button.disabled = _transitioning or not _run.checkpoint_active or _run.combat != null or _run.defeated
	_restart_button.disabled = _transitioning or _run.combat != null
