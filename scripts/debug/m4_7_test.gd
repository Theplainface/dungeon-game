@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _new_session(registry: ContentRegistry, seed_value: int) -> CombatSession:
	var warden: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, registry, {&"max_hp": 60.0, &"speed": 8.0})
	var members: Array[CombatantState] = [warden]
	var enemy_datas: Array[EnemyData] = [registry.get_item(&"enemy_light_test") as EnemyData]
	var cards: Array[CardData] = []
	for id: StringName in registry.item_ids():
		var card: CardData = registry.get_item(id) as CardData
		if card != null:
			cards.append(card)
			cards.append(card)
	var session: CombatSession = CombatSession.new()
	session.setup(registry, members, enemy_datas, cards, seed_value)
	return session


func _ids(list: Array[CardInstance]) -> Array:
	var result: Array = []
	for instance: CardInstance in list:
		result.append(instance.card.id)
	return result


func _log_has(session: CombatSession, fragment: String) -> bool:
	for line: String in session.log_lines:
		if line.contains(fragment):
			return true
	return false


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()

	var session: CombatSession = _new_session(registry, 42)
	var warden: CombatantState = session.party.members[0]
	var enemy: CombatantState = session.enemies[0].combatant
	var card_count: int = session.deck.total_cards()

	_check("deck is built from the cards", card_count > 0 and card_count % 2 == 0)
	_check("setup deals three cards and starts on the player", session.deck.hand.size() == 3 and session.is_player_turn() and session.current_actor() == warden and session.outcome == &"")
	_check("wheel starts on strike", session.wheel.current() == TileWheel.STRIKE)
	_check("enemy telegraphs claw", session.enemies[0].next_action.id == &"claw")

	var twin: CombatSession = _new_session(registry, 42)
	_check("same seed gives the same opening hand", _ids(session.deck.hand) == _ids(twin.deck.hand))

	_check("wheel strike succeeds", session.wheel_strike())
	_check("matching strike deals 7.5", is_equal_approx(enemy.hp, 16.5) and _log_has(session, "matches the strike tile"))
	_check("enemy answered with claw", is_equal_approx(warden.hp, 54.0))
	_check("wheel and queue advanced after both actions", session.wheel.current() == TileWheel.ITEM and session.queue.round_number == 2 and session.is_player_turn())

	_check("wheel guard succeeds", session.wheel_guard())
	_check("non-matching guard gives plain 4 block", is_equal_approx(warden.block, 4.0) and not _log_has(session, "matches the guard tile"))
	_check("enemy answered with brace", is_equal_approx(enemy.block, 5.0))
	_check("wheel is on hand in round 3", session.wheel.current() == TileWheel.HAND and session.queue.round_number == 3)

	_check("card not in hand cannot be played", not session.play_card(CardInstance.new(CardData.new())))

	var card: CardInstance = session.deck.playable_hand()[0]
	_check("playing a card works", session.play_card(card) and session.deck.discard_pile.has(card) and session.deck.total_cards() == card_count)
	if session.deck.has_pending_overflow():
		session.resolve_overflow(session.deck.overflow[0])
	_check("turn returns to the player", session.is_player_turn())

	session.deck.draw(1)
	var hp_before: float = enemy.hp
	_check("overflow blocks actions", session.deck.has_pending_overflow() and not session.can_act() and not session.wheel_strike() and is_equal_approx(enemy.hp, hp_before))
	_check("resolving overflow unblocks actions", session.resolve_overflow(session.deck.overflow[0]) and session.can_act() and session.deck.total_cards() == card_count)

	var tile_before: StringName = session.wheel.current()
	var cycled: CardInstance = session.deck.hand[0]
	_check("cycling costs a tile", session.cycle_card(cycled) and session.deck.discard_pile.has(cycled) and session.wheel.current() != tile_before and session.deck.total_cards() == card_count)

	enemy.take_damage(999.0)
	session.wheel_strike()
	_check("killing the enemy ends the fight in victory", session.outcome == &"victory" and not session.can_act())
	_check("no actions after the fight ends", not session.play_card(session.deck.hand[0]) and not session.wheel_guard())

	var doomed: CombatSession = _new_session(registry, 7)
	doomed.party.members[0].take_damage(999.0)
	doomed.wheel_guard()
	_check("party defeat ends the fight in defeat", doomed.outcome == &"defeat")
	_check("combat log is recorded", session.log_lines.size() > 5)

	print("M4.7 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
