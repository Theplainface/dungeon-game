class_name CombatWheelController
extends RefCounted

# Player-facing action wheel for one CombatSession (D02).
# Combat is untimed: nothing here counts down. The controller only moves when the player
# (or the presentation layer) calls one of its methods.
#
# Flow:
#   CHOOSE_ACTION -> (Hand) CHOOSE_CARD -> [CHOOSE_TARGET] -> RESOLVING
#                 -> (Item) CHOOSE_ITEM -> [CHOOSE_TARGET] -> RESOLVING
#                 -> (Strike) [CHOOSE_TARGET] -> RESOLVING
#                 -> (Guard / Flee) RESOLVING
#   RESOLVING waits for finish_resolving() (the presentation calls it when its animation ends).
#   Enemy turns also pass through RESOLVING, one enemy at a time, when the session defers them.
#   DISCARD_OVERFLOW appears when a draw overfilled the hand. ENDED once there is an outcome.
# Paused is a separate flag (Settings/pause open). While paused every input is rejected and
# the underlying state is kept, so Resume returns exactly where the player was.
#
# Every input returns {"ok": bool, "reason": StringName, "message": String}. reason is &"" on success.

signal state_changed(state: int)
signal resolving_started(event: Dictionary)
signal turn_resolved(event: Dictionary)

const Catalog = preload("res://scripts/combat/consumable_catalog.gd")

enum State { CHOOSE_ACTION, CHOOSE_CARD, CHOOSE_ITEM, CHOOSE_TARGET, RESOLVING, DISCARD_OVERFLOW, ENDED }

const MODE_TOWER: StringName = &"tower"
const MODE_CRYPT: StringName = &"crypt"

# Wheel actions in display order. Flee is listed in both modes so the Crypt can explain why it is unavailable.
const ACTIONS: Array[StringName] = [&"strike", &"guard", &"item", &"order", &"hand", &"flee"]
const ACTION_LABELS: Dictionary = {
	&"strike": "Strike", &"guard": "Guard", &"item": "Item", &"order": "Order", &"hand": "Hand", &"flee": "Flee",
}

const REASONS: Dictionary = {
	&"paused": "The game is paused. Resume to continue.",
	&"resolving": "Wait for the current action to finish.",
	&"combat_over": "This fight is over.",
	&"not_player_turn": "It is not your turn.",
	&"overflow_pending": "Your hand is full. Discard a card first.",
	&"wrong_state": "That choice is not available right now.",
	&"unknown_action": "That is not a wheel action.",
	&"no_companions": "No companions.",
	&"flee_crypt": "You cannot flee in the Crypt.",
	&"flee_boss": "You cannot flee from a boss.",
	&"no_consumables": "No consumables in your strip.",
	&"slot_empty": "That consumable slot is empty.",
	&"item_unknown": "This item cannot be used in combat.",
	&"no_cards": "Your hand is empty.",
	&"card_not_in_hand": "That card is not in your hand.",
	&"card_disabled": "That card is disabled for this fight.",
	&"cannot_cycle": "There is no card to cycle into.",
	&"invalid_target": "Choose a living enemy.",
	&"invalid_discard": "Choose the new card or a card in your hand.",
	&"nothing_to_cancel": "Nothing to cancel.",
	&"not_resolving": "No action is resolving.",
}

var session: CombatSession
var mode: StringName = MODE_TOWER
var strip: RefCounted = null
# With one living enemy the target step is skipped (it is the only valid choice).
var auto_target_single: bool = true
var state: int = State.CHOOSE_ACTION
var paused: bool = false
var current_event: Dictionary = {}

var _pending: Dictionary = {}
var _target_return_state: int = State.CHOOSE_ACTION
var _log_cursor: int = 0
var _turn_index: int = 0


# p_strip is the D01 ConsumableStripState (or null for no consumables).
func setup(p_session: CombatSession, p_mode: StringName, p_strip: RefCounted = null) -> void:
	session = p_session
	mode = p_mode
	strip = p_strip
	paused = false
	_pending.clear()
	current_event.clear()
	_log_cursor = 0
	_turn_index = 0
	_settle()


# --- Pause / animation handoff -------------------------------------------------------------

func set_paused(value: bool) -> void:
	paused = value


func is_input_blocked() -> bool:
	return paused or state == State.RESOLVING or state == State.ENDED


func block_reason() -> StringName:
	if paused:
		return &"paused"
	if state == State.RESOLVING:
		return &"resolving"
	if state == State.ENDED:
		return &"combat_over"
	return &""


# Called by the presentation when the current action's animation is done.
func finish_resolving() -> Dictionary:
	if paused:
		return _fail(&"paused")
	if state != State.RESOLVING:
		return _fail(&"not_resolving")
	var event: Dictionary = current_event
	current_event = {}
	if event.get("team", "") == "player":
		_turn_index += 1
	turn_resolved.emit(event)
	_settle()
	return _ok()


# Headless helper: acknowledges resolutions until the player must choose again or the fight ends.
func settle_all(max_steps: int = 100) -> void:
	var steps: int = 0
	while state == State.RESOLVING and not paused and steps < max_steps:
		finish_resolving()
		steps += 1


# --- Read-only views for UI and tests -------------------------------------------------------

func available_actions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for action: StringName in ACTIONS:
		var reason: StringName = _action_reason(action)
		result.append({
			"action": action,
			"label": ACTION_LABELS[action],
			"enabled": reason == &"",
			"reason": reason,
			"message": REASONS.get(reason, ""),
			"matches_tile": session.wheel.matches(action),
			"chance": session.flee_chance() if action == &"flee" else -1.0,
		})
	return result


func action_info(action: StringName) -> Dictionary:
	for entry: Dictionary in available_actions():
		if entry["action"] == action:
			return entry
	return {}


func hand_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in session.deck.hand.size():
		var instance: CardInstance = session.deck.hand[index]
		var tag: StringName = TileWheel.tag_for_card(instance.card)
		result.append({
			"index": index,
			"card_id": String(instance.card.id),
			"name": instance.card.display_name if instance.card.display_name != "" else String(instance.card.id),
			"tag": tag,
			"playable": instance.is_playable(),
			"reason": &"" if instance.is_playable() else &"card_disabled",
			"needs_target": _card_targets_enemy(instance.card),
			"matches_tile": session.wheel.matches(tag),
		})
	return result


func item_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot: int in _slot_count():
		var item_id: String = _slot_item(slot)
		var reason: StringName = &""
		if item_id == "":
			reason = &"slot_empty"
		elif not Catalog.has_item(item_id):
			reason = &"item_unknown"
		result.append({
			"slot": slot,
			"item_id": item_id,
			"name": Catalog.display_name(item_id) if item_id != "" else "(empty)",
			"usable": reason == &"",
			"reason": reason,
		})
	return result


func target_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in session.enemies.size():
		var body: CombatantState = session.enemies[index].combatant
		result.append({"index": index, "name": body.display_name, "valid": body.is_alive(), "hp": body.hp})
	return result


# Enemy telegraphs as data: one entry per enemy, including defeated ones (alive = false).
func enemy_intents() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in session.enemies.size():
		var entry: Dictionary = session.enemies[index].intent()
		entry["enemy_index"] = index
		result.append(entry)
	return result


func pending_selection() -> Dictionary:
	return _pending.duplicate()


static func state_name(value: int) -> String:
	return State.keys()[value]


static func reason_message(reason: StringName) -> String:
	return REASONS.get(reason, "")


# --- Inputs ---------------------------------------------------------------------------------

func select_action(action: StringName) -> Dictionary:
	var gate: StringName = _gate()
	if gate != &"":
		return _fail(gate)
	if state != State.CHOOSE_ACTION:
		return _fail(&"wrong_state")
	if not ACTIONS.has(action):
		return _fail(&"unknown_action")
	var reason: StringName = _action_reason(action)
	if reason != &"":
		return _fail(reason)
	match action:
		&"strike":
			_pending = {"kind": "strike"}
			return _maybe_target(State.CHOOSE_ACTION)
		&"guard":
			_pending = {"kind": "guard"}
			return _commit(null)
		&"item":
			_set_state(State.CHOOSE_ITEM)
		&"hand":
			_set_state(State.CHOOSE_CARD)
		&"flee":
			_pending = {"kind": "flee"}
			return _commit(null)
	return _ok()


func select_card(index: int) -> Dictionary:
	var gate: StringName = _gate()
	if gate != &"":
		return _fail(gate)
	if state != State.CHOOSE_CARD:
		return _fail(&"wrong_state")
	if index < 0 or index >= session.deck.hand.size():
		return _fail(&"card_not_in_hand")
	var instance: CardInstance = session.deck.hand[index]
	if not instance.is_playable():
		return _fail(&"card_disabled")
	_pending = {"kind": "card", "instance": instance}
	if _card_targets_enemy(instance.card):
		return _maybe_target(State.CHOOSE_CARD)
	return _commit(null)


# Cycling is part of the Hand menu: swap a card for a new one. It costs the turn (a tile).
func cycle_card(index: int) -> Dictionary:
	var gate: StringName = _gate()
	if gate != &"":
		return _fail(gate)
	if state != State.CHOOSE_CARD:
		return _fail(&"wrong_state")
	if index < 0 or index >= session.deck.hand.size():
		return _fail(&"card_not_in_hand")
	if session.deck.draw_pile.is_empty() and session.deck.discard_pile.is_empty():
		return _fail(&"cannot_cycle")
	_pending = {"kind": "cycle", "instance": session.deck.hand[index]}
	return _commit(null)


func select_item(slot: int) -> Dictionary:
	var gate: StringName = _gate()
	if gate != &"":
		return _fail(gate)
	if state != State.CHOOSE_ITEM:
		return _fail(&"wrong_state")
	if slot < 0 or slot >= _slot_count():
		return _fail(&"slot_empty")
	var item_id: String = _slot_item(slot)
	if item_id == "":
		return _fail(&"slot_empty")
	if not Catalog.has_item(item_id):
		return _fail(&"item_unknown")
	_pending = {"kind": "item", "slot": slot, "item_id": item_id}
	if Catalog.needs_target(item_id):
		return _maybe_target(State.CHOOSE_ITEM)
	return _commit(null)


func select_target(enemy_index: int) -> Dictionary:
	var gate: StringName = _gate()
	if gate != &"":
		return _fail(gate)
	if state != State.CHOOSE_TARGET:
		return _fail(&"wrong_state")
	if enemy_index < 0 or enemy_index >= session.enemies.size():
		return _fail(&"invalid_target")
	var body: CombatantState = session.enemies[enemy_index].combatant
	if not body.is_alive():
		return _fail(&"invalid_target")
	return _commit(body)


func discard_overflow(index: int) -> Dictionary:
	if paused:
		return _fail(&"paused")
	if state != State.DISCARD_OVERFLOW:
		return _fail(&"wrong_state")
	var choices: Array[CardInstance] = discard_choices()
	if index < 0 or index >= choices.size():
		return _fail(&"invalid_discard")
	session.resolve_overflow(choices[index])
	_settle()
	return _ok()


# Index 0 is the new card; the rest are the hand in order.
func discard_choices() -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	if session.deck.has_pending_overflow():
		result.append(session.deck.overflow[0])
		result.append_array(session.deck.hand)
	return result


# Steps back one level: target -> card/item/action menu, card/item menu -> action menu.
func cancel() -> Dictionary:
	if paused:
		return _fail(&"paused")
	match state:
		State.CHOOSE_TARGET:
			_pending.clear()
			_set_state(_target_return_state)
			return _ok()
		State.CHOOSE_CARD, State.CHOOSE_ITEM:
			_pending.clear()
			_set_state(State.CHOOSE_ACTION)
			return _ok()
		State.RESOLVING:
			return _fail(&"resolving")
		State.ENDED:
			return _fail(&"combat_over")
	return _fail(&"nothing_to_cancel")


# --- Internals ------------------------------------------------------------------------------

func _gate() -> StringName:
	if paused:
		return &"paused"
	if state == State.RESOLVING:
		return &"resolving"
	if state == State.ENDED or session.outcome != &"":
		return &"combat_over"
	if state == State.DISCARD_OVERFLOW:
		return &"overflow_pending"
	if not session.is_player_turn():
		return &"not_player_turn"
	return &""


func _action_reason(action: StringName) -> StringName:
	match action:
		&"order":
			return &"no_companions"
		&"flee":
			if mode != MODE_TOWER:
				return &"flee_crypt"
			if _has_boss():
				return &"flee_boss"
		&"item":
			if _usable_item_count() == 0:
				return &"no_consumables"
		&"hand":
			if session.deck.hand.is_empty():
				return &"no_cards"
	return &""


func _maybe_target(return_state: int) -> Dictionary:
	var living: Array[CombatantState] = session.living_enemies()
	if auto_target_single and living.size() == 1:
		return _commit(living[0])
	_target_return_state = return_state
	_set_state(State.CHOOSE_TARGET)
	return _ok()


func _commit(target: CombatantState) -> Dictionary:
	var actor: CombatantState = session.current_actor()
	var kind: String = _pending.get("kind", "")
	var ok: bool = false
	var label: String = kind
	match kind:
		"strike":
			ok = session.wheel_strike(target)
			label = "Strike"
		"guard":
			ok = session.wheel_guard()
			label = "Guard"
		"card":
			var instance: CardInstance = _pending["instance"]
			label = instance.card.display_name
			ok = session.play_card(instance, target)
		"cycle":
			var cycled: CardInstance = _pending["instance"]
			label = "Cycle %s" % cycled.card.display_name
			ok = session.cycle_card(cycled)
		"item":
			var item_id: String = _pending["item_id"]
			label = Catalog.display_name(item_id)
			ok = session.can_act()
			if ok:
				strip.use(int(_pending["slot"]))
				ok = session.use_item(Catalog.effect_for(item_id), label, target)
		"flee":
			ok = session.flee()
			label = "Flee" if session.outcome == &"fled" else "Flee failed"
	_pending.clear()
	if not ok:
		_settle()
		return _fail(&"wrong_state")
	_begin_resolving(actor, kind, label, target)
	return _ok()


func _begin_resolving(actor: CombatantState, action: String, label: String, target: CombatantState) -> void:
	var lines: Array[String] = []
	for index: int in range(_log_cursor, session.log_lines.size()):
		lines.append(session.log_lines[index])
	_log_cursor = session.log_lines.size()
	current_event = {
		"turn": _turn_index,
		"actor": actor.display_name if actor != null else "",
		"team": "player" if actor != null and actor.team == CombatantState.Team.PLAYER else "enemy",
		"action": action,
		"label": label,
		"target": target.display_name if target != null else "",
		"log": lines,
	}
	_set_state(State.RESOLVING)
	resolving_started.emit(current_event)


# Decides the next state after an action resolved (or at setup).
func _settle() -> void:
	if session.outcome != &"":
		_set_state(State.ENDED)
		return
	var actor: CombatantState = session.current_actor()
	if actor != null and actor.team != CombatantState.Team.PLAYER and session.defer_enemy_turns:
		var unit: EnemyUnit = session._unit_for(actor)
		var label: String = unit.next_action.display_name if unit != null and unit.next_action != null else "act"
		session.run_next_enemy_turn()
		_begin_resolving(actor, "enemy", label, null)
		return
	_log_cursor = session.log_lines.size()
	if session.deck.has_pending_overflow():
		_set_state(State.DISCARD_OVERFLOW)
	else:
		_set_state(State.CHOOSE_ACTION)


func _set_state(value: int) -> void:
	if state == value:
		return
	state = value
	state_changed.emit(state)


func _card_targets_enemy(card: CardData) -> bool:
	for ability: AbilityData in card.abilities:
		if ability != null and ability.effect != null and ability.effect.kind == &"damage":
			return true
	return false


func _has_boss() -> bool:
	for unit: EnemyUnit in session.enemies:
		if unit.data.tier == &"boss":
			return true
	return false


func _slot_count() -> int:
	return 0 if strip == null else strip.slots.size()


func _slot_item(slot: int) -> String:
	if strip == null or slot < 0 or slot >= strip.slots.size() or strip.slots[slot] == null:
		return ""
	return String(strip.slots[slot]["item_id"])


func _usable_item_count() -> int:
	var count: int = 0
	for slot: int in _slot_count():
		if Catalog.has_item(_slot_item(slot)):
			count += 1
	return count


func _ok() -> Dictionary:
	return {"ok": true, "reason": &"", "message": ""}


func _fail(reason: StringName) -> Dictionary:
	return {"ok": false, "reason": reason, "message": REASONS.get(reason, String(reason))}
