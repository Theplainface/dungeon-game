extends Control

const DEFAULT_SEED: int = 12345
const LOG_MIN_HEIGHT: float = 240.0

var _registry: ContentRegistry = ContentRegistry.new()
var _session: CombatSession
var _seed_box: SpinBox
var _status_label: Label
var _party_label: Label
var _enemy_label: Label
var _wheel_label: Label
var _order_label: Label
var _hand_row: HBoxContainer
var _overflow_box: VBoxContainer
var _strike_button: Button
var _guard_button: Button
var _log_view: RichTextLabel


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_registry.load_all()
	_build_ui()
	_start_fight()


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
	new_button.text = "New fight"
	new_button.pressed.connect(_on_new_fight_pressed)
	top_row.add_child(new_button)
	_status_label = Label.new()
	top_row.add_child(_status_label)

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

	column.add_child(_make_label("Hand"))
	_hand_row = HBoxContainer.new()
	_hand_row.add_theme_constant_override("separation", 8)
	column.add_child(_hand_row)

	_overflow_box = VBoxContainer.new()
	column.add_child(_overflow_box)

	var action_row: HBoxContainer = HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	column.add_child(action_row)
	_strike_button = Button.new()
	_strike_button.pressed.connect(_on_strike_pressed)
	action_row.add_child(_strike_button)
	_guard_button = Button.new()
	_guard_button.pressed.connect(_on_guard_pressed)
	action_row.add_child(_guard_button)

	column.add_child(_make_label("Combat log"))
	_log_view = RichTextLabel.new()
	_log_view.custom_minimum_size = Vector2(0.0, LOG_MIN_HEIGHT)
	_log_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_view.scroll_following = true
	column.add_child(_log_view)


func _start_fight() -> void:
	var warden: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, _registry, {&"max_hp": 60.0, &"speed": 8.0})
	var members: Array[CombatantState] = [warden]
	var enemy_datas: Array[EnemyData] = []
	var enemy_data: EnemyData = _registry.get_item(&"enemy_light_test") as EnemyData
	if enemy_data != null:
		enemy_datas.append(enemy_data)
	var cards: Array[CardData] = []
	for id: StringName in _registry.item_ids():
		var card: CardData = _registry.get_item(id) as CardData
		if card != null:
			cards.append(card)
			cards.append(card)
	_session = CombatSession.new()
	_session.setup(_registry, members, enemy_datas, cards, int(_seed_box.value))
	_refresh()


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
	_refresh_status()
	_refresh_info()
	_refresh_hand()
	_refresh_actions()
	_log_view.text = "\n".join(_session.log_lines)
	_log_view.scroll_to_line.call_deferred(maxi(_log_view.get_line_count() - 1, 0))


func _refresh_status() -> void:
	var text_value: String = "Round %d" % _session.queue.round_number
	if _session.outcome == &"victory":
		text_value += "  |  VICTORY"
	elif _session.outcome == &"defeat":
		text_value += "  |  DEFEAT"
	else:
		var actor: CombatantState = _session.current_actor()
		if actor != null:
			text_value += "  |  Turn: %s" % actor.display_name
		if _session.deck.has_pending_overflow():
			text_value += "  |  Hand is full: discard a card"
	_status_label.text = text_value


func _refresh_info() -> void:
	var party_lines: PackedStringArray = ["PARTY"]
	for member: CombatantState in _session.party.members:
		party_lines.append("%s   HP %.1f/%.1f   Block %.1f" % [member.display_name, member.hp, member.max_hp(), member.block])
	_party_label.text = "\n".join(party_lines)

	var enemy_lines: PackedStringArray = ["ENEMIES"]
	for unit: EnemyUnit in _session.enemies:
		var body: CombatantState = unit.combatant
		enemy_lines.append("%s   HP %.1f/%.1f   Block %.1f" % [body.display_name, body.hp, body.max_hp(), body.block])
		if body.is_alive():
			enemy_lines.append("   Next: %s" % unit.telegraph_text())
		else:
			enemy_lines.append("   (defeated)")
	_enemy_label.text = "\n".join(enemy_lines)

	var wheel: TileWheel = _session.wheel
	var tiles: PackedStringArray = ["[%s]" % String(wheel.current()).to_upper()]
	for tile: StringName in wheel.upcoming(wheel.tile_count() - 1):
		tiles.append(String(tile))
	_wheel_label.text = "Wheel:  " + "   ".join(tiles)

	var order: PackedStringArray = []
	for combatant: CombatantState in _session.queue.remaining():
		order.append(combatant.display_name)
	_order_label.text = "Turn order this round:  " + "  >  ".join(order)


func _refresh_hand() -> void:
	_clear_children(_hand_row)
	for instance: CardInstance in _session.deck.hand:
		var tag: StringName = TileWheel.tag_for_card(instance.card)
		var box: VBoxContainer = VBoxContainer.new()
		var play_button: Button = Button.new()
		var label_text: String = "%s\n[%s]  %s" % [_card_name(instance.card), String(tag).to_upper(), _effect_text(instance.card)]
		if instance.disabled:
			label_text += "\nDISABLED"
		elif _session.wheel.matches(tag):
			label_text += "\n* matches the tile *"
		play_button.text = label_text
		play_button.tooltip_text = instance.card.describe()
		play_button.disabled = not _session.can_act() or not instance.is_playable()
		play_button.pressed.connect(_on_card_pressed.bind(instance))
		box.add_child(play_button)
		var cycle_button: Button = Button.new()
		cycle_button.text = "Cycle (costs a tile)"
		cycle_button.disabled = not _session.can_act()
		cycle_button.pressed.connect(_on_cycle_pressed.bind(instance))
		box.add_child(cycle_button)
		_hand_row.add_child(box)

	_clear_children(_overflow_box)
	_overflow_box.visible = _session.deck.has_pending_overflow() and _session.outcome == &""
	if _overflow_box.visible:
		_overflow_box.add_child(_make_label("Hand is full. Discard the new card or one from your hand:"))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_overflow_box.add_child(row)
		var incoming: CardInstance = _session.deck.overflow[0]
		var new_button: Button = Button.new()
		new_button.text = "Discard new: %s" % _card_name(incoming.card)
		new_button.pressed.connect(_on_discard_pressed.bind(incoming))
		row.add_child(new_button)
		for held: CardInstance in _session.deck.hand:
			var held_button: Button = Button.new()
			held_button.text = "Discard: %s" % _card_name(held.card)
			held_button.pressed.connect(_on_discard_pressed.bind(held))
			row.add_child(held_button)


func _refresh_actions() -> void:
	var can_act: bool = _session.can_act()
	_strike_button.text = "Strike (%.0f damage)%s" % [CombatSession.WHEEL_STRIKE_DAMAGE, "  * matches the tile *" if _session.wheel.matches(TileWheel.STRIKE) else ""]
	_strike_button.disabled = not can_act
	_guard_button.text = "Guard (%.0f block)%s" % [CombatSession.WHEEL_GUARD_BLOCK, "  * matches the tile *" if _session.wheel.matches(TileWheel.GUARD) else ""]
	_guard_button.disabled = not can_act


func _on_card_pressed(instance: CardInstance) -> void:
	_session.play_card(instance)
	_refresh()


func _on_cycle_pressed(instance: CardInstance) -> void:
	_session.cycle_card(instance)
	_refresh()


func _on_discard_pressed(instance: CardInstance) -> void:
	_session.resolve_overflow(instance)
	_refresh()


func _on_strike_pressed() -> void:
	_session.wheel_strike()
	_refresh()


func _on_guard_pressed() -> void:
	_session.wheel_guard()
	_refresh()


func _on_new_fight_pressed() -> void:
	_start_fight()
