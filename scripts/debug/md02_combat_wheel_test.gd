extends SceneTree
## D02 untimed combat and action wheel tests (headless).
## Covers wheel states, card/target selection, invalid-action reasons, pause and
## animation handoff, Item/Order/Flee rules, enemy intents and the Gravewarden cards.
## Touches no user:// files; protected files are fingerprinted before and after anyway.

const SpireRun = preload("res://scripts/spire/spire_run.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")
const PROTECTED: PackedStringArray = ["user://run_save.json", "user://settings.cfg"]
const GRAVEWARDEN: Array[StringName] = [&"gw_strike", &"gw_guard", &"gw_requiem", &"gw_headstone", &"gw_grave_dirt", &"gw_exhume"]

const S = CombatWheelController.State

var _checks: int = 0
var _failures: int = 0
var _registry: ContentRegistry


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var before: Dictionary = _fingerprint()
	_registry = ContentRegistry.new()
	_registry.load_all()
	_test_initial_state_and_wheel()
	_test_strike_and_enemy_handoff()
	_test_target_selection()
	_test_hand_and_cards()
	_test_disabled_card_and_overflow()
	_test_item()
	_test_order()
	_test_flee()
	_test_pause()
	_test_intents()
	_test_gravewarden_cards()
	_test_no_timer()
	_test_legacy_session_unchanged()
	await _test_debug_scenes()
	_check("protected user files untouched", _fingerprint() == before)
	print("D02 combat wheel: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _check(label: String, condition: bool) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL: " + label)


func _fingerprint() -> Dictionary:
	var result: Dictionary = {}
	for path: String in PROTECTED:
		result[path] = FileAccess.get_md5(path) if FileAccess.file_exists(path) else "missing"
	return result


func _card(id: StringName) -> CardData:
	return _registry.get_item(id) as CardData


func _enemy(boss: bool = false) -> EnemyData:
	var data: EnemyData = _registry.get_item(&"enemy_light_test") as EnemyData
	if boss:
		data = data.duplicate() as EnemyData
		data.tier = &"boss"
	return data


func _strip(items: Array) -> RefCounted:
	var strip: RefCounted = Strip.new()
	for slot: int in items.size():
		if items[slot] != "":
			strip.set_slot(slot, "inst_%d" % slot, items[slot])
	return strip


# Deck made only of card_ids (repeated), so the hand content is known.
func _make(card_ids: Array, mode: StringName = CombatWheelController.MODE_TOWER, enemy_count: int = 1, strip: RefCounted = null, boss: bool = false, defer: bool = true) -> CombatWheelController:
	var warden: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, _registry, {&"max_hp": 60.0, &"speed": 8.0})
	var members: Array[CombatantState] = [warden]
	var enemies: Array[EnemyData] = []
	for i: int in enemy_count:
		enemies.append(_enemy(boss))
	var cards: Array[CardData] = []
	for repeat: int in 9:
		for id: StringName in card_ids:
			cards.append(_card(id))
	var session: CombatSession = CombatSession.new()
	session.defer_enemy_turns = defer
	session.setup(_registry, members, enemies, cards, 99, mode == CombatWheelController.MODE_TOWER)
	var controller: CombatWheelController = CombatWheelController.new()
	controller.setup(session, mode, strip)
	return controller


func _reason(result: Dictionary) -> StringName:
	return result["reason"]


func _test_initial_state_and_wheel() -> void:
	var c: CombatWheelController = _make([&"gw_strike"])
	_check("player (speed 8) starts in CHOOSE_ACTION", c.state == S.CHOOSE_ACTION and c.session.is_player_turn())
	var actions: Array = []
	for entry: Dictionary in c.available_actions():
		actions.append(entry["action"])
		_check("action entry has label/enabled/reason/message: %s" % entry["action"], entry.has("label") and entry.has("enabled") and entry.has("reason") and entry.has("message") and entry.has("matches_tile"))
	_check("wheel lists Strike, Guard, Item, Order, Hand, Flee", actions == [&"strike", &"guard", &"item", &"order", &"hand", &"flee"])
	_check("Strike matches the first tile", c.action_info(&"strike")["matches_tile"])
	_check("unknown action rejected", _reason(c.select_action(&"dance")) == &"unknown_action")
	_check("select_card outside Hand menu is wrong_state", _reason(c.select_card(0)) == &"wrong_state")
	_check("select_target outside target step is wrong_state", _reason(c.select_target(0)) == &"wrong_state")
	_check("cancel at the top level has a reason", _reason(c.cancel()) == &"nothing_to_cancel")
	_check("finish_resolving without a resolution is rejected", _reason(c.finish_resolving()) == &"not_resolving")
	_check("every reason has a message", c.reason_message(&"no_companions") == "No companions." and c.reason_message(&"flee_crypt") != "")


func _test_strike_and_enemy_handoff() -> void:
	var c: CombatWheelController = _make([&"gw_strike"])
	var enemy: CombatantState = c.session.enemies[0].combatant
	var warden: CombatantState = c.session.party.members[0]
	var events: Array = []
	c.resolving_started.connect(func(event: Dictionary) -> void: events.append(event))
	var result: Dictionary = c.select_action(&"strike")
	_check("Strike with one enemy auto-targets and resolves", result["ok"] and c.state == S.RESOLVING)
	_check("matching Strike deals 7.5", is_equal_approx(enemy.hp, 24.0 - 7.5))
	_check("player event describes the action", events.size() == 1 and events[0]["team"] == "player" and events[0]["action"] == "strike" and events[0]["target"] == enemy.display_name and not events[0]["log"].is_empty())
	_check("enemy has not acted yet during the player's animation", is_equal_approx(warden.hp, 60.0))
	_check("input blocked while resolving", c.is_input_blocked() and c.block_reason() == &"resolving")
	_check("Guard rejected while resolving", _reason(c.select_action(&"guard")) == &"resolving")
	_check("cancel rejected while resolving", _reason(c.cancel()) == &"resolving")
	c.finish_resolving()
	_check("after ack the enemy turn resolves as its own event", c.state == S.RESOLVING and events.size() == 2 and events[1]["team"] == "enemy" and events[1]["label"] == "Claw")
	_check("enemy claw landed", is_equal_approx(warden.hp, 54.0))
	c.finish_resolving()
	_check("back to CHOOSE_ACTION after enemy animation", c.state == S.CHOOSE_ACTION and c.session.is_player_turn())
	var turns: Array = []
	c.turn_resolved.connect(func(event: Dictionary) -> void: turns.append(event))
	c.select_action(&"guard")
	_check("Guard off its tile adds the base 4 block", is_equal_approx(warden.block, 4.0))
	c.settle_all()
	_check("turn_resolved fires for player and enemy", turns.size() == 2 and turns[0]["team"] == "player")
	_check("after Guard and the enemy turn it is the player's choice again", c.state == S.CHOOSE_ACTION)


func _test_target_selection() -> void:
	var c: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 2)
	var first: CombatantState = c.session.enemies[0].combatant
	var second: CombatantState = c.session.enemies[1].combatant
	c.select_action(&"strike")
	_check("two enemies: Strike asks for a target", c.state == S.CHOOSE_TARGET and c.pending_selection()["kind"] == "strike")
	_check("target options list both enemies", c.target_options().size() == 2 and c.target_options()[1]["valid"])
	_check("out-of-range target rejected", _reason(c.select_target(5)) == &"invalid_target" and c.state == S.CHOOSE_TARGET)
	_check("action menu input rejected during target step", _reason(c.select_action(&"guard")) == &"wrong_state")
	c.cancel()
	_check("cancel from target returns to action menu", c.state == S.CHOOSE_ACTION and c.pending_selection().is_empty())
	c.select_action(&"strike")
	_check("explicit target hits the second enemy", c.select_target(1)["ok"] and is_equal_approx(second.hp, 16.5) and is_equal_approx(first.hp, 24.0))
	c.settle_all()
	second.take_damage(999.0)
	c.select_action(&"hand")
	c.select_card(0)
	_check("with one enemy left, a damage card auto-targets it", c.state == S.RESOLVING and first.hp < 24.0)
	c.settle_all()
	var c2: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 2)
	c2.session.enemies[0].combatant.take_damage(999.0)
	c2.auto_target_single = false
	c2.select_action(&"strike")
	_check("defeated enemy is an invalid target", _reason(c2.select_target(0)) == &"invalid_target" and c2.target_options()[0]["valid"] == false)
	_check("living enemy accepted", c2.select_target(1)["ok"])
	var c3: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 2)
	c3.select_action(&"hand")
	c3.select_card(0)
	_check("damage card asks for a target with two enemies", c3.state == S.CHOOSE_TARGET)
	c3.cancel()
	_check("cancel from card target returns to Hand menu", c3.state == S.CHOOSE_CARD)


func _test_hand_and_cards() -> void:
	var c: CombatWheelController = _make([&"gw_guard"])
	_check("Hand opens the card menu", c.select_action(&"hand")["ok"] and c.state == S.CHOOSE_CARD)
	_check("hand options list 3 cards", c.hand_options().size() == 3 and c.hand_options()[0]["playable"] and not c.hand_options()[0]["needs_target"])
	_check("bad card index rejected", _reason(c.select_card(7)) == &"card_not_in_hand")
	c.cancel()
	_check("cancel from Hand returns to actions", c.state == S.CHOOSE_ACTION)
	c.select_action(&"hand")
	var warden: CombatantState = c.session.party.members[0]
	_check("block card resolves without target", c.select_card(0)["ok"] and c.state == S.RESOLVING and warden.block > 0.0)
	c.settle_all()
	c.select_action(&"hand")
	var before: int = c.session.deck.discard_pile.size()
	_check("cycle costs the turn", c.cycle_card(0)["ok"] and c.state == S.RESOLVING and c.current_event["action"] == "cycle")
	c.settle_all()
	_check("cycle moved a card to discard", c.session.deck.discard_pile.size() > before)
	var empty: CombatWheelController = _make([&"gw_guard"])
	empty.session.deck.draw_pile.clear()
	empty.session.deck.discard_pile.clear()
	empty.select_action(&"hand")
	_check("cycle with no cards to draw is rejected", _reason(empty.cycle_card(0)) == &"cannot_cycle")
	empty.session.deck.hand.clear()
	empty.cancel()
	_check("empty hand disables Hand", _reason(empty.select_action(&"hand")) == &"no_cards" and not empty.action_info(&"hand")["enabled"])


func _test_disabled_card_and_overflow() -> void:
	var c: CombatWheelController = _make([&"gw_guard"])
	c.session.deck.disable(c.session.deck.hand[1])
	c.select_action(&"hand")
	_check("disabled card shows reason", c.hand_options()[1]["playable"] == false and c.hand_options()[1]["reason"] == &"card_disabled")
	_check("disabled card cannot be played", _reason(c.select_card(1)) == &"card_disabled" and c.state == S.CHOOSE_CARD)

	var o: CombatWheelController = _make([&"gw_exhume"])
	o.select_action(&"hand")
	o.select_card(0)
	o.settle_all()
	_check("draw into a full hand enters DISCARD_OVERFLOW", o.state == S.DISCARD_OVERFLOW)
	_check("actions rejected until discard", _reason(o.select_action(&"guard")) == &"overflow_pending")
	_check("discard choices = new card + hand", o.discard_choices().size() == 4)
	_check("invalid discard rejected", _reason(o.discard_overflow(9)) == &"invalid_discard")
	_check("discarding returns to CHOOSE_ACTION", o.discard_overflow(0)["ok"] and o.state == S.CHOOSE_ACTION and o.session.deck.hand.size() == 3)


func _test_item() -> void:
	var none: CombatWheelController = _make([&"gw_strike"])
	_check("no strip: Item disabled 'No consumables'", _reason(none.select_action(&"item")) == &"no_consumables" and none.action_info(&"item")["message"] == "No consumables in your strip.")
	var strip: RefCounted = _strip(["minor_tonic", "", "ember_flask"])
	var c: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 2, strip)
	var warden: CombatantState = c.session.party.members[0]
	warden.take_damage(20.0)
	_check("Item opens the item menu", c.select_action(&"item")["ok"] and c.state == S.CHOOSE_ITEM)
	var options: Array[Dictionary] = c.item_options()
	_check("item options mirror the 3 slots", options.size() == Strip.SLOT_COUNT and options[0]["usable"] and options[1]["reason"] == &"slot_empty")
	_check("empty slot rejected", _reason(c.select_item(1)) == &"slot_empty")
	_check("out of range slot rejected", _reason(c.select_item(5)) == &"slot_empty")
	_check("heal item resolves", c.select_item(0)["ok"] and c.state == S.RESOLVING and is_equal_approx(warden.hp, 52.0))
	_check("used item removed from the strip", strip.slots[0] == null and strip.slots[2] != null)
	_check("item event recorded", c.current_event["action"] == "item" and c.current_event["label"] == "Minor Tonic")
	c.settle_all()
	c.select_action(&"item")
	_check("damage item asks for a target", c.select_item(2)["ok"] and c.state == S.CHOOSE_TARGET)
	_check("item not consumed before target is chosen", strip.slots[2] != null)
	c.cancel()
	_check("cancel from item target returns to item menu, item kept", c.state == S.CHOOSE_ITEM and strip.slots[2] != null)
	c.select_item(2)
	c.select_target(1)
	_check("ember flask hit the chosen enemy and was consumed", strip.slots[2] == null and c.session.enemies[1].combatant.hp < 24.0 and is_equal_approx(c.session.enemies[0].combatant.hp, 24.0))
	c.settle_all()
	_check("all slots used: Item disabled", _reason(c.select_action(&"item")) == &"no_consumables")
	var odd: RefCounted = _strip(["mystery_rock"])
	var u: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 1, odd)
	_check("only unknown items: Item disabled", _reason(u.select_action(&"item")) == &"no_consumables")
	var mixed: RefCounted = _strip(["mystery_rock", "smoke_vial"])
	var m: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 1, mixed)
	m.select_action(&"item")
	_check("unknown item rejected and kept", _reason(m.select_item(0)) == &"item_unknown" and mixed.slots[0] != null)
	_check("smoke vial adds 8 block (no tile match on the Strike tile)", m.select_item(1)["ok"] and is_equal_approx(m.session.party.members[0].block, 8.0))
	_check("catalog has the three placeholder consumables", Catalog.has_item("minor_tonic") and Catalog.has_item("smoke_vial") and Catalog.has_item("ember_flask"))


func _test_order() -> void:
	var c: CombatWheelController = _make([&"gw_strike"])
	var info: Dictionary = c.action_info(&"order")
	_check("Order is shown but disabled", not info.is_empty() and info["enabled"] == false)
	_check("Order reason is 'No companions.'", info["reason"] == &"no_companions" and info["message"] == "No companions.")
	_check("selecting Order is rejected and changes nothing", _reason(c.select_action(&"order")) == &"no_companions" and c.state == S.CHOOSE_ACTION)
	var crypt: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_CRYPT)
	_check("Order disabled in the Crypt too", _reason(crypt.select_action(&"order")) == &"no_companions")


func _test_flee() -> void:
	var c: CombatWheelController = _make([&"gw_strike"])
	_check("Flee enabled in the Tower", c.action_info(&"flee")["enabled"])
	_check("Tower wheel has a Flee tile", c.session.wheel.tile_count() == 6)
	_check("Flee shows its chance (50% at baseline speed 8, D03)", is_equal_approx(float(c.action_info(&"flee")["chance"]), 0.5))
	_check("Flee resolves", c.select_action(&"flee")["ok"] and c.state == S.RESOLVING)
	# D03: Flee is a seeded roll now, so keep trying until it works (deterministic per seed).
	var attempts: int = 1
	c.settle_all()
	while c.session.outcome == &"" and attempts < 30:
		if c.state == S.CHOOSE_ACTION:
			c.select_action(&"flee")
			attempts += 1
		c.settle_all()
	_check("Flee sets outcome fled and forfeits rewards", c.session.outcome == &"fled" and c.session.rewards_forfeited)
	c.settle_all()
	_check("after fleeing the fight is ENDED", c.state == S.ENDED and _reason(c.select_action(&"strike")) == &"combat_over")
	var crypt: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_CRYPT)
	_check("Flee rejected in the Crypt with reason", _reason(crypt.select_action(&"flee")) == &"flee_crypt" and crypt.session.outcome == &"")
	_check("Crypt Flee entry shown disabled", crypt.action_info(&"flee")["enabled"] == false and crypt.action_info(&"flee")["message"] == "You cannot flee in the Crypt.")
	_check("Crypt wheel has no Flee tile", crypt.session.wheel.tile_count() == 5)
	var boss: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 1, null, true)
	_check("Flee rejected against a boss (proposed D-059)", _reason(boss.select_action(&"flee")) == &"flee_boss")

	# Spire run: fleeing keeps the encounter, awards no loot and does not end the run.
	var run: SpireRun = SpireRun.new()
	var ok: bool = run.start(_registry, 123)
	_check("spire run starts", ok)
	if ok:
		var encounter: Vector2i = _walk_to_encounter(run)
		_check("spire run reaches an encounter", run.combat != null)
		if run.combat != null:
			var tries: int = 0
			while run.combat.outcome == &"" and tries < 30:
				run.combat.flee()
				tries += 1
			_check("spire finish_combat returns fled", run.finish_combat() == &"fled")
			_check("fled: not defeated, no loot, encounter not cleared", not run.defeated and run.loot_ids().is_empty() and not run.cleared_cells().has(encounter))


# Walks the run's floor until an encounter starts (breadth-first over open cells).
func _walk_to_encounter(run: SpireRun) -> Vector2i:
	var data: Dictionary = run.get_floor_data()
	var target: Vector2i = data["encounters"][0]
	var rows: PackedStringArray = data["rows"]
	var start: Vector2i = run.position
	var previous: Dictionary = {start: start}
	var frontier: Array[Vector2i] = [start]
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_front()
		if cell == target:
			break
		for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + step
			if previous.has(next) or DungeonLayout.is_wall(rows, next):
				continue
			if next != target and next in data["encounters"]:
				continue
			previous[next] = cell
			frontier.append(next)
	var path: Array[Vector2i] = []
	var walk: Vector2i = target
	while previous.has(walk) and walk != start:
		path.push_front(walk)
		walk = previous[walk]
	for cell: Vector2i in path:
		run.move_to(cell)
		if run.combat != null:
			return cell
	return target


func _test_pause() -> void:
	var c: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 2, _strip(["minor_tonic"]))
	c.set_paused(true)
	_check("paused blocks input", c.is_input_blocked() and c.block_reason() == &"paused")
	for action: StringName in CombatWheelController.ACTIONS:
		_check("paused rejects %s with 'paused'" % action, _reason(c.select_action(action)) == &"paused")
	_check("paused rejects cancel", _reason(c.cancel()) == &"paused")
	c.set_paused(false)
	c.select_action(&"strike")
	c.set_paused(true)
	_check("pause keeps the target step", c.state == S.CHOOSE_TARGET and _reason(c.select_target(0)) == &"paused")
	c.set_paused(false)
	c.select_target(0)
	c.set_paused(true)
	_check("pause during an animation: ack rejected, still resolving", _reason(c.finish_resolving()) == &"paused" and c.state == S.RESOLVING)
	c.settle_all()
	_check("settle_all does nothing while paused", c.state == S.RESOLVING)
	c.set_paused(false)
	c.settle_all()
	_check("resume continues exactly where it stopped", c.state == S.CHOOSE_ACTION)
	c.select_action(&"hand")
	c.set_paused(true)
	_check("pause in Hand menu rejects cards and cycle", _reason(c.select_card(0)) == &"paused" and _reason(c.cycle_card(0)) == &"paused")
	c.set_paused(false)
	c.cancel()
	c.select_action(&"item")
	c.set_paused(true)
	_check("pause in Item menu rejects slots", _reason(c.select_item(0)) == &"paused")


func _test_intents() -> void:
	var c: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 2)
	var intents: Array[Dictionary] = c.enemy_intents()
	_check("one intent per enemy", intents.size() == 2)
	var first: Dictionary = intents[0]
	_check("intent exposes id/name/action/kind/amount/target", first["enemy_index"] == 0 and first["enemy_id"] == "enemy_light_test" and first["action_id"] == "claw" and first["kind"] == "damage" and is_equal_approx(first["amount"], 6.0) and first["target"] == "opponent" and first["alive"])
	c.select_action(&"guard")
	c.settle_all()
	var next: Dictionary = c.enemy_intents()[0]
	_check("after acting the intent advances to brace (self block)", next["action_id"] == "brace" and next["kind"] == "block" and next["target"] == "self")
	c.session.enemies[1].combatant.take_damage(999.0)
	_check("defeated enemy intent is empty and not alive", c.enemy_intents()[1]["alive"] == false and c.enemy_intents()[1]["action_id"] == "")


func _test_gravewarden_cards() -> void:
	var registered: int = 0
	for id: StringName in GRAVEWARDEN:
		if _card(id) != null:
			registered += 1
	_check("at least 5 Gravewarden cards registered", registered >= 5)
	# Each card is played through the wheel in a fresh fight and its main effect checked.
	var expectations: Dictionary = {
		&"gw_strike": "damage", &"gw_guard": "block", &"gw_requiem": "heal",
		&"gw_headstone": "block", &"gw_grave_dirt": "damage", &"gw_exhume": "draw",
	}
	var working: int = 0
	for id: StringName in GRAVEWARDEN:
		var c: CombatWheelController = _make([id])
		var warden: CombatantState = c.session.party.members[0]
		var enemy: CombatantState = c.session.enemies[0].combatant
		warden.take_damage(10.0)
		var draw_before: int = c.session.deck.draw_pile.size()
		c.select_action(&"hand")
		var ok: bool = c.select_card(0)["ok"]
		var effect_ok: bool = false
		match expectations[id]:
			"damage":
				effect_ok = enemy.hp < 24.0
			"block":
				effect_ok = warden.block > 0.0
			"heal":
				effect_ok = warden.hp > 50.0
			"draw":
				effect_ok = c.session.deck.has_pending_overflow() or c.session.deck.draw_pile.size() < draw_before
		_check("%s plays through the wheel and applies %s" % [id, expectations[id]], ok and effect_ok)
		if ok and effect_ok:
			working += 1
	_check("at least 5 Gravewarden cards work", working >= 5)


func _test_no_timer() -> void:
	var source: String = FileAccess.get_file_as_string("res://scripts/combat/combat_wheel_controller.gd") + FileAccess.get_file_as_string("res://scripts/combat/combat_session.gd")
	_check("no timers or timeouts in combat logic", not source.contains("Timer") and not source.contains("create_timer") and not source.to_lower().contains("timeout") and not source.contains("_process("))
	var c: CombatWheelController = _make([&"gw_strike"])
	for i: int in 1000:
		c.available_actions()
	_check("waiting does not change the state (untimed)", c.state == S.CHOOSE_ACTION and c.session.outcome == &"")


func _test_legacy_session_unchanged() -> void:
	# Non-deferred sessions (Spire run, older tests) still resolve enemy turns inside the player's action.
	var c: CombatWheelController = _make([&"gw_strike"], CombatWheelController.MODE_TOWER, 1, null, false, false)
	var warden: CombatantState = c.session.party.members[0]
	c.select_action(&"strike")
	_check("legacy session: enemy answered within one resolution", c.state == S.RESOLVING and is_equal_approx(warden.hp, 54.0))
	c.finish_resolving()
	_check("legacy session: one ack returns to CHOOSE_ACTION", c.state == S.CHOOSE_ACTION)


func _test_debug_scenes() -> void:
	var scene: Control = (load("res://scenes/debug/combat_debug.tscn") as PackedScene).instantiate() as Control
	root.add_child(scene)
	await process_frame
	var c: CombatWheelController = scene._controller
	_check("combat debug scene builds a controller", c != null and c.state == S.CHOOSE_ACTION)
	_check("debug scene fills the strip with 3 consumables", c.item_options().size() == 3 and c.item_options()[2]["usable"])
	scene._on_action(&"order")
	_check("debug scene shows the Order reason", String(scene._feedback_label.text).contains("No companions"))
	scene._toggle_pause()
	scene._on_action(&"strike")
	_check("debug pause blocks Strike", c.paused and String(scene._feedback_label.text).contains("paused") and c.state == S.CHOOSE_ACTION)
	scene._toggle_pause()
	scene._on_action(&"strike")
	_check("debug Strike starts resolving", c.state == S.RESOLVING)
	scene._process(1.0)
	_check("debug animation stand-in hands off to the enemy turn", c.state == S.RESOLVING and c.current_event["team"] == "enemy")
	scene._process(1.0)
	_check("debug scene back to the wheel", c.state == S.CHOOSE_ACTION)
	scene._notification(Node.NOTIFICATION_DISABLED)
	_check("menu host disabling the viewport pauses combat", c.paused)
	scene._notification(Node.NOTIFICATION_ENABLED)
	_check("re-enabling resumes combat", not c.paused)
	scene._mode_option.select(1)
	scene._on_new_fight_pressed()
	_check("Crypt fight: Flee disabled with reason", scene._controller.action_info(&"flee")["reason"] == &"flee_crypt")
	root.remove_child(scene)
	scene.free()

	var run: SpireRun = SpireRun.new()
	run.start(_registry, 123)
	_walk_to_encounter(run)
	if run.combat == null:
		_check("spire panel fixture reached combat", false)
		return
	var panel: Control = (load("res://scripts/spire/spire_combat_panel.gd") as GDScript).new() as Control
	panel.configure(run.combat)
	root.add_child(panel)
	await process_frame
	var pc: CombatWheelController = panel._controller
	_check("spire panel uses a Tower controller", pc != null and pc.mode == CombatWheelController.MODE_TOWER and pc.action_info(&"flee")["enabled"])
	_check("spire panel Continue disabled during the fight", panel._continue_button.disabled)
	for attempt: int in 30:
		if pc.state == S.ENDED:
			break
		panel._on_action(&"flee")
		for step: int in 8:
			panel._process(1.0)
	_check("spire panel: Flee ends the fight and enables Continue", pc.state == S.ENDED and not panel._continue_button.disabled)
	var closed: Array = []
	panel.combat_closed.connect(func() -> void: closed.append(true))
	panel._on_new_fight_pressed()
	_check("spire panel Continue emits combat_closed", closed.size() == 1 and run.finish_combat() == &"fled")
	root.remove_child(panel)
	panel.free()
