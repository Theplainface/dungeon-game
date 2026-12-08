@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _cards(count: int) -> Array[CardData]:
	var result: Array[CardData] = []
	for i: int in count:
		var card: CardData = CardData.new()
		card.id = StringName("card_%d" % i)
		result.append(card)
	return result


func _ids(list: Array[CardInstance]) -> Array:
	var result: Array = []
	for instance: CardInstance in list:
		result.append(instance.card.id)
	return result


func _new_deck(count: int, seed_value: int) -> Deck:
	var deck: Deck = Deck.new()
	deck.setup(_cards(count), seed_value)
	return deck


func _run() -> void:
	var deck: Deck = _new_deck(8, 42)
	_check("setup fills the draw pile", deck.draw_pile.size() == 8 and deck.hand.is_empty() and deck.total_cards() == 8)

	deck.draw(3)
	_check("draw(3) fills the hand", deck.hand.size() == 3 and deck.draw_pile.size() == 5 and deck.total_cards() == 8)

	var twin: Deck = _new_deck(8, 42)
	twin.draw(3)
	_check("same seed gives the same hand and pile", _ids(deck.hand) == _ids(twin.hand) and _ids(deck.draw_pile) == _ids(twin.draw_pile))
	_check("different seed gives a different order", _ids(_new_deck(8, 7).draw_pile) != _ids(_new_deck(8, 42).draw_pile))

	var drawn: Array[CardInstance] = deck.draw(1)
	_check("drawing past three goes to overflow", drawn.size() == 1 and deck.hand.size() == 3 and deck.overflow.size() == 1 and deck.has_pending_overflow())
	var incoming: CardInstance = deck.overflow[0]
	_check("play is blocked while overflow is pending", not deck.play(deck.hand[0]) and deck.discard_pile.is_empty())
	_check("discarding the new card keeps the hand", deck.resolve_overflow(incoming) and deck.overflow.is_empty() and deck.discard_pile.size() == 1 and not deck.hand.has(incoming))

	deck.draw(1)
	var incoming_two: CardInstance = deck.overflow[0]
	var old_card: CardInstance = deck.hand[0]
	_check("discarding a hand card takes the new card in", deck.resolve_overflow(old_card) and deck.hand.has(incoming_two) and not deck.hand.has(old_card) and deck.hand.size() == 3 and deck.discard_pile.size() == 2)

	deck.draw(1)
	_check("resolving with an unrelated card fails", not deck.resolve_overflow(CardInstance.new(CardData.new())) and deck.has_pending_overflow())
	deck.resolve_overflow(deck.overflow[0])
	_check("no cards lost after overflow handling", deck.total_cards() == 8 and deck.draw_pile.size() == 2 and deck.discard_pile.size() == 3)

	var played: CardInstance = deck.hand[0]
	_check("play moves the card to discard and refills", deck.play(played) and deck.discard_pile.has(played) and deck.hand.size() == 3 and deck.draw_pile.size() == 1 and deck.total_cards() == 8)

	var target: CardInstance = deck.hand[0]
	deck.disable(target)
	_check("disabled card cannot be played", not deck.play(target) and deck.hand.has(target) and deck.playable_hand().size() == 2)
	deck.enable(target)
	_check("enabled card is playable again", deck.playable_hand().size() == 3)

	var cycled: CardInstance = deck.hand[1]
	_check("cycle swaps a hand card", deck.cycle(cycled) and not deck.hand.has(cycled) and deck.discard_pile.has(cycled) and deck.hand.size() == 3 and deck.draw_pile.is_empty() and deck.total_cards() == 8)

	_check("empty draw pile reshuffles the discard pile", deck.play(deck.hand[0]) and deck.hand.size() == 3 and deck.draw_pile.size() == 5 and deck.discard_pile.is_empty() and deck.total_cards() == 8)

	var forced: CardInstance = deck.hand[0]
	_check("force_discard removes the card without refilling", deck.force_discard(forced) and deck.hand.size() == 2 and deck.discard_pile.has(forced))
	_check("force_discard of a non-hand card fails", not deck.force_discard(forced))
	_check("refill restores the hand to three", deck.refill().size() == 1 and deck.hand.size() == 3)

	var tiny: Deck = _new_deck(2, 1)
	var tiny_drawn: Array[CardInstance] = tiny.draw(3)
	_check("small deck leaves the hand short", tiny_drawn.size() == 2 and tiny.hand.size() == 2 and not tiny.has_pending_overflow())
	_check("cycle fails when nothing can be drawn", not tiny.cycle(tiny.hand[0]) and tiny.hand.size() == 2)

	print("M4.4 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
