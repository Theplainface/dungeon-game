extends Control

# Combat debug scene (D02). Drives a CombatSession through CombatWheelController.
# Placeholder UI only; final combat visuals belong to D04/D07.
# Keys: 1-6 wheel actions (Strike, Guard, Item, Order, Hand, Flee),
#       Q/W/E/R pick option 1-4 in the open menu (card, item slot, target or discard),
#       Z/X/C cycle hand card 1-3 (Hand menu), Backspace goes back,
#       P toggles a simulated pause (standalone debug scene only), N starts a new fight.
# Combat is untimed. The only clock here is the short placeholder "animation" while an
# action resolves; input is blocked until it ends.

const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")

const DEFAULT_SEED: int = 12345
const LOG_MIN_HEIGHT: float = 200.0
const ANIMATION_SECONDS: float = 0.45
const DEBUG_ITEMS: Array[String] = ["minor_tonic", "smoke_vial", "ember_flask"]
const OPTION_KEYS: Array[Key] = [KEY_Q, KEY_W, KEY_E, KEY_R]
const CYCLE_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C]

var _registry: ContentRegistry = ContentRegistry.new()
var _session: CombatSession
var _controller: CombatWheelController
var _strip: RefCounted = null
var _mode: StringName = CombatWheelController.MODE_TOWER
var _debug_hotkeys: bool = true
var _anim_elapsed: float = 0.0
var _debug_controls: Array[Control] = []
# D03: when set (inventory debug "Test fight"), the Warden is built from the loadout's derived
# stats and the fight uses the loadout's own consumable strip, so used items stay used.
var _loadout: RefCounted = null

var _seed_box: SpinBox
var _mode_option: OptionButton
var _two_enemies_box: CheckBox
var _boss_box: CheckBox
var _pause_button: Button
var _status_label: Label
var _feedback_label: Label
var _party_label: Label
var _enemy_label: Label
var _wheel_label: Label
var _order_label: Label
var _strip_label: Label
var _action_row: HBoxContainer
var _choice_title: Label
var _choice_row: HBoxContainer
var _log_view: RichTextLabel


func configure_loadout(registry: ContentRegistry, loadout: RefCounted) -> void:
	_registry = registry
	_loadout = loadout


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if _loadout == null:
		_registry.load_all()
	_build_ui()
	_start_fight()


func _notification(what: int) -> void:
	# The menu host disables the gameplay viewport while Settings/pause is open.
	if _controller == null:
		return
	if what == NOTIFICATION_DISABLED:
		_controller.set_paused(true)
	elif what == NOTIFICATION_ENABLED:
		_controller.set_paused(false)


func _process(delta: float) -> void:
	if _controller == null or _controller.paused or _controller.state != CombatWheelController.State.RESOLVING:
		return
	_anim_elapsed += delta
	if _anim_elapsed >= ANIMATION_SECONDS:
		_anim_elapsed = 0.0
		_controller.finish_resolving()
		_refresh()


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

	# Child order 0 = Seed label, 1 = seed box, 2 = New fight: the Spire panel relies on it.
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	column.add_child(top_row)
	top_row.add_child(_make_label("Seed"))
	_seed_box = SpinBox.new()
	_seed_box.min_value = 0.0
	_seed_box.max_value = 999999999.0
	_seed_box.step = 1.0
	_seed_box.value = float(DEFAULT_SEED)
	top_row.add_child(_seed_box)
	var new_button: Button = Button.new()
	new_button.text = "New fight (N)"
	new_button.pressed.connect(_on_new_fight_pressed)
	top_row.add_child(new_button)
	_mode_option = OptionButton.new()
	_mode_option.add_item("Tower")
	_mode_option.add_item("Crypt")
	_mode_option.tooltip_text = "Flee works only in the Tower."
	top_row.add_child(_mode_option)
	_two_enemies_box = CheckBox.new()
	_two_enemies_box.text = "Two enemies"
	top_row.add_child(_two_enemies_box)
	_boss_box = CheckBox.new()
	_boss_box.text = "Treat as boss"
	top_row.add_child(_boss_box)
	_pause_button = Button.new()
	_pause_button.text = "Pause (P)"
	_pause_button.pressed.connect(_toggle_pause)
	top_row.add_child(_pause_button)
	_debug_controls.assign([_mode_option, _two_enemies_box, _boss_box, _pause_button])
	_status_label = Label.new()
	column.add_child(_status_label)

	var info_row: HBoxContainer = HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 32)
	column.add_child(info_row)
	_party_label = Label.new()
	info_row.add_child(_party_label)
	_enemy_label = Label.new()
	info_row.add_child(_enemy_label)

	_wheel_label = Label.new()
	column.add_child(_wheel_label)
	_order_label = Label.new()
	column.add_child(_order_label)
	_strip_label = Label.new()
	column.add_child(_strip_label)

	column.add_child(_make_label("Action wheel"))
	_action_row = HBoxContainer.new()
	_action_row.add_theme_constant_override("separation", 8)
	column.add_child(_action_row)

	_choice_title = Label.new()
	column.add_child(_choice_title)
	_choice_row = HBoxContainer.new()
	_choice_row.add_theme_constant_override("separation", 8)
	column.add_child(_choice_row)

	_feedback_label = Label.new()
	_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.75, 0.45))
	column.add_child(_feedback_label)

	column.add_child(_make_label("Combat log"))
	_log_view = RichTextLabel.new()
	_log_view.custom_minimum_size = Vector2(0.0, LOG_MIN_HEIGHT)
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.scroll_following = true
	column.add_child(_log_view)


func _start_fight() -> void:
	_mode = CombatWheelController.MODE_CRYPT if _mode_option.selected == 1 else CombatWheelController.MODE_TOWER
	var warden: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, _registry, {&"max_hp": 60.0, &"speed": 8.0})
	if _loadout != null:
		warden = _loadout.make_combatant()
	var members: Array[CombatantState] = [warden]
	var enemy_datas: Array[EnemyData] = []
	var enemy_data: EnemyData = _registry.get_item(&"enemy_light_test") as EnemyData
	if enemy_data != null:
		if _boss_box.button_pressed:
			enemy_data = enemy_data.duplicate() as EnemyData
			enemy_data.tier = &"boss"
		enemy_datas.append(enemy_data)
		if _two_enemies_box.button_pressed:
			enemy_datas.append(enemy_data)
	var cards: Array[CardData] = []
	for id: StringName in _registry.item_ids():
		var card: CardData = _registry.get_item(id) as CardData
		if card != null:
			cards.append(card)
			cards.append(card)
	if _loadout != null:
		_strip = _loadout.strip
	else:
		_strip = Strip.new()
		for slot: int in DEBUG_ITEMS.size():
			_strip.set_slot(slot, "debug_item_%d" % slot, DEBUG_ITEMS[slot])
	_session = CombatSession.new()
	_session.defer_enemy_turns = true
	_session.setup(_registry, members, enemy_datas, cards, int(_seed_box.value), _mode == CombatWheelController.MODE_TOWER)
	_attach_controller()
	_feedback_label.text = ""
	_refresh()


func _attach_controller() -> void:
	_controller = CombatWheelController.new()
	_controller.setup(_session, _mode, _strip)
	_controller.set_paused(not can_process())
	_anim_elapsed = 0.0


func _card_name(card: CardData) -> String:
	return card.display_name if card.display_name != "" else String(card.id)


func _effect_text(card: CardData) -> String:
	var parts: PackedStringArray = []
	for ability: AbilityData in card.abilities:
		if ability != null and ability.effect != null:
			parts.append("%s %s" % [ability.effect.kind, ability.effect.amount])
	return ", ".join(parts)


func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _refresh() -> void:
	if _controller == null:
		return
	_refresh_status()
	_refresh_info()
	_refresh_actions()
	_refresh_choices()
	_log_view.text = "\n".join(_session.log_lines)
	_log_view.scroll_to_line.call_deferred(maxi(_log_view.get_line_count() - 1, 0))


func _refresh_status() -> void:
	var text_value: String = "%s  |  Round %d" % [String(_mode).capitalize(), _session.queue.round_number]
	match _session.outcome:
		&"victory":
			text_value += "  |  VICTORY"
		&"defeat":
			text_value += "  |  DEFEAT"
		&"fled":
			text_value += "  |  FLED (rewards forfeited)"
		_:
			var actor: CombatantState = _session.current_actor()
			if actor != null:
				text_value += "  |  Turn: %s" % actor.display_name
			text_value += "  |  %s" % CombatWheelController.state_name(_controller.state)
	if _controller.paused:
		text_value += "  |  PAUSED (input blocked)"
	_status_label.text = text_value
	_pause_button.text = "Resume (P)" if _controller.paused else "Pause (P)"


func _refresh_info() -> void:
	var party_lines: PackedStringArray = ["PARTY"]
	for member: CombatantState in _session.party.members:
		party_lines.append("%s   HP %.1f/%.1f   Block %.1f" % [member.display_name, member.hp, member.max_hp(), member.block])
	_party_label.text = "\n".join(party_lines)

	var enemy_lines: PackedStringArray = ["ENEMIES (intent)"]
	for intent: Dictionary in _controller.enemy_intents():
		var body: CombatantState = _session.enemies[intent["enemy_index"]].combatant
		enemy_lines.append("%d. %s   HP %.1f/%.1f   Block %.1f" % [int(intent["enemy_index"]) + 1, body.display_name, body.hp, body.max_hp(), body.block])
		if intent["alive"]:
			enemy_lines.append("   Next: %s %s %.0f on %s" % [intent["action_name"], intent["kind"], intent["amount"], intent["target"]])
		else:
			enemy_lines.append("   (defeated)")
	_enemy_label.text = "\n".join(enemy_lines)

	var wheel: TileWheel = _session.wheel
	var tiles: PackedStringArray = ["[%s]" % String(wheel.current()).to_upper()]
	for tile: StringName in wheel.upcoming(wheel.tile_count() - 1):
		tiles.append(String(tile))
	_wheel_label.text = "Wheel tiles:  " + "   ".join(tiles)

	var order: PackedStringArray = []
	for combatant: CombatantState in _session.queue.remaining():
		order.append(combatant.display_name)
	_order_label.text = "Turn order this round:  " + "  >  ".join(order)

	var slots: PackedStringArray = []
	for option: Dictionary in _controller.item_options():
		slots.append("%d: %s" % [int(option["slot"]) + 1, option["name"]])
	_strip_label.text = "Consumable strip:  " + "   ".join(slots)


func _refresh_actions() -> void:
	_clear_children(_action_row)
	var blocked: bool = _controller.is_input_blocked() or _controller.state != CombatWheelController.State.CHOOSE_ACTION
	var number: int = 1
	for entry: Dictionary in _controller.available_actions():
		var button: Button = Button.new()
		var text_value: String = "%d %s" % [number, entry["label"]]
		if entry["action"] == &"strike":
			text_value += " (%.0f)" % CombatSession.WHEEL_STRIKE_DAMAGE
		elif entry["action"] == &"guard":
			text_value += " (%.0f block)" % CombatSession.WHEEL_GUARD_BLOCK
		elif entry["action"] == &"flee" and entry["enabled"]:
			text_value += " (%d%%)" % roundi(float(entry["chance"]) * 100.0)
		if entry["matches_tile"]:
			text_value += " *tile*"
		if not entry["enabled"]:
			text_value += "\n" + entry["message"]
		button.text = text_value
		button.disabled = blocked or not entry["enabled"]
		button.tooltip_text = entry["message"]
		button.pressed.connect(_on_action.bind(entry["action"]))
		_action_row.add_child(button)
		number += 1


func _refresh_choices() -> void:
	_clear_children(_choice_row)
	var blocked: bool = _controller.paused
	match _controller.state:
		CombatWheelController.State.CHOOSE_CARD:
			_choice_title.text = "Hand: Q/W/E play, Z/X/C cycle (costs the turn), Backspace back"
			for option: Dictionary in _controller.hand_options():
				var instance: CardInstance = _session.deck.hand[option["index"]]
				var box: VBoxContainer = VBoxContainer.new()
				var play_button: Button = Button.new()
				var label_text: String = "%s\n[%s]  %s" % [option["name"], String(option["tag"]).to_upper(), _effect_text(instance.card)]
				if not option["playable"]:
					label_text += "\n" + CombatWheelController.reason_message(option["reason"])
				elif option["matches_tile"]:
					label_text += "\n* matches the tile *"
				play_button.text = label_text
				play_button.tooltip_text = instance.card.describe()
				play_button.disabled = blocked or not option["playable"]
				play_button.pressed.connect(_on_card.bind(option["index"]))
				box.add_child(play_button)
				var cycle_button: Button = Button.new()
				cycle_button.text = "Cycle"
				cycle_button.disabled = blocked
				cycle_button.pressed.connect(_on_cycle.bind(option["index"]))
				box.add_child(cycle_button)
				_choice_row.add_child(box)
			_add_back_button()
		CombatWheelController.State.CHOOSE_ITEM:
			_choice_title.text = "Item: Q/W/E use slot 1-3 (removed after use), Backspace back"
			for option: Dictionary in _controller.item_options():
				var button: Button = Button.new()
				button.text = "Slot %d: %s" % [int(option["slot"]) + 1, option["name"]]
				if not option["usable"]:
					button.text += "\n" + CombatWheelController.reason_message(option["reason"])
				button.disabled = blocked or not option["usable"]
				button.pressed.connect(_on_item.bind(option["slot"]))
				_choice_row.add_child(button)
			_add_back_button()
		CombatWheelController.State.CHOOSE_TARGET:
			_choice_title.text = "Choose a target: Q/W pick enemy, Backspace back"
			for option: Dictionary in _controller.target_options():
				var button: Button = Button.new()
				button.text = "%d. %s (HP %.0f)" % [int(option["index"]) + 1, option["name"], option["hp"]]
				if not option["valid"]:
					button.text += "\ndefeated"
				button.disabled = blocked or not option["valid"]
				button.pressed.connect(_on_target.bind(option["index"]))
				_choice_row.add_child(button)
			_add_back_button()
		CombatWheelController.State.DISCARD_OVERFLOW:
			_choice_title.text = "Hand is full: discard the new card or one from your hand (Q/W/E/R)"
			var choices: Array[CardInstance] = _controller.discard_choices()
			for index: int in choices.size():
				var button: Button = Button.new()
				button.text = ("Discard new: %s" if index == 0 else "Discard: %s") % _card_name(choices[index].card)
				button.disabled = blocked
				button.pressed.connect(_on_discard.bind(index))
				_choice_row.add_child(button)
		CombatWheelController.State.RESOLVING:
			var event: Dictionary = _controller.current_event
			_choice_title.text = "Resolving: %s - %s%s (input blocked)" % [event.get("actor", ""), event.get("label", ""), " -> " + event["target"] if event.get("target", "") != "" else ""]
		CombatWheelController.State.ENDED:
			_choice_title.text = "Fight over: %s" % String(_session.outcome)
		_:
			_choice_title.text = "Choose a wheel action (1-6)."


func _add_back_button() -> void:
	var back: Button = Button.new()
	back.text = "Back"
	back.disabled = _controller.paused
	back.pressed.connect(_on_back)
	_choice_row.add_child(back)


func _report(result: Dictionary) -> void:
	_feedback_label.text = "" if result["ok"] else "Not allowed: " + String(result["message"])
	_anim_elapsed = 0.0
	_refresh()


func _on_action(action: StringName) -> void:
	_report(_controller.select_action(action))


func _on_card(index: int) -> void:
	_report(_controller.select_card(index))


func _on_cycle(index: int) -> void:
	_report(_controller.cycle_card(index))


func _on_item(slot: int) -> void:
	_report(_controller.select_item(slot))


func _on_target(index: int) -> void:
	_report(_controller.select_target(index))


func _on_discard(index: int) -> void:
	_report(_controller.discard_overflow(index))


func _on_back() -> void:
	_report(_controller.cancel())


func _toggle_pause() -> void:
	_controller.set_paused(not _controller.paused)
	_feedback_label.text = "Paused: every combat input is rejected until Resume." if _controller.paused else ""
	_refresh()


func _pick_option(index: int) -> void:
	match _controller.state:
		CombatWheelController.State.CHOOSE_CARD:
			_on_card(index)
		CombatWheelController.State.CHOOSE_ITEM:
			_on_item(index)
		CombatWheelController.State.CHOOSE_TARGET:
			_on_target(index)
		CombatWheelController.State.DISCARD_OVERFLOW:
			_on_discard(index)
		_:
			_report(_controller.select_card(index))


func _unhandled_key_input(event: InputEvent) -> void:
	var key_event: InputEventKey = event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo or _controller == null:
		return
	var keycode: Key = key_event.keycode
	if keycode >= KEY_1 and keycode <= KEY_6:
		_on_action(CombatWheelController.ACTIONS[keycode - KEY_1])
	elif OPTION_KEYS.has(keycode):
		_pick_option(OPTION_KEYS.find(keycode))
	elif CYCLE_KEYS.has(keycode):
		_on_cycle(CYCLE_KEYS.find(keycode))
	elif keycode == KEY_BACKSPACE:
		_on_back()
	elif keycode == KEY_P and _debug_hotkeys:
		_toggle_pause()
	elif keycode == KEY_N and _debug_hotkeys:
		_on_new_fight_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func _on_new_fight_pressed() -> void:
	_start_fight()
