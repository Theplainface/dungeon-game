class_name Deck
extends RefCounted

# Draw pile, hand (max 3), discard pile. Cards never exhaust.
# Cards drawn past a full hand wait in overflow until the player discards
# either the new card or a card from the hand (resolve_overflow).

const HAND_SIZE: int = 3

var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []
var overflow: Array[CardInstance] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func setup(cards: Array[CardData], seed_value: int) -> void:
	_rng.seed = seed_value
	draw_pile.clear()
	hand.clear()
	discard_pile.clear()
	overflow.clear()
	for card: CardData in cards:
		draw_pile.append(CardInstance.new(card))
	_shuffle(draw_pile)


func total_cards() -> int:
	return draw_pile.size() + hand.size() + discard_pile.size() + overflow.size()


func has_pending_overflow() -> bool:
	return not overflow.is_empty()


func playable_hand() -> Array[CardInstance]:
	var result: Array[CardInstance] = []
	for instance: CardInstance in hand:
		if instance.is_playable():
			result.append(instance)
	return result


# Draws up to count cards. Returns every card drawn, including ones sent to overflow.
func draw(count: int) -> Array[CardInstance]:
	var drawn: Array[CardInstance] = []
	for _i: int in count:
		var instance: CardInstance = _take_from_draw_pile()
		if instance == null:
			break
		drawn.append(instance)
		if hand.size() < HAND_SIZE:
			hand.append(instance)
		else:
			overflow.append(instance)
	return drawn


# Discards either the oldest overflow card or a card from the hand (the overflow card takes its place).
func resolve_overflow(to_discard: CardInstance) -> bool:
	if overflow.is_empty():
		return false
	var incoming: CardInstance = overflow[0]
	if to_discard == incoming:
		overflow.remove_at(0)
		discard_pile.append(incoming)
		return true
	var index: int = hand.find(to_discard)
	if index == -1:
		return false
	hand.remove_at(index)
	discard_pile.append(to_discard)
	overflow.remove_at(0)
	hand.append(incoming)
	return true


func refill() -> Array[CardInstance]:
	var missing: int = HAND_SIZE - hand.size()
	if missing <= 0 or has_pending_overflow():
		var none: Array[CardInstance] = []
		return none
	return draw(missing)


# Plays a card: it goes to the discard pile and the hand refills automatically.
func play(instance: CardInstance) -> bool:
	if has_pending_overflow() or not instance.is_playable():
		return false
	var index: int = hand.find(instance)
	if index == -1:
		return false
	hand.remove_at(index)
	discard_pile.append(instance)
	refill()
	return true


# Swaps a hand card for a new one. The tile cost is handled by the combat flow, not here.
func cycle(instance: CardInstance) -> bool:
	var index: int = hand.find(instance)
	if index == -1 or has_pending_overflow():
		return false
	var replacement: CardInstance = _take_from_draw_pile()
	if replacement == null:
		return false
	hand.remove_at(index)
	discard_pile.append(instance)
	hand.insert(index, replacement)
	return true


# Forced discard from the hand. The hand is not refilled until the next play.
func force_discard(instance: CardInstance) -> bool:
	var index: int = hand.find(instance)
	if index == -1:
		return false
	hand.remove_at(index)
	discard_pile.append(instance)
	return true


func disable(instance: CardInstance) -> void:
	instance.disabled = true


func enable(instance: CardInstance) -> void:
	instance.disabled = false


func _take_from_draw_pile() -> CardInstance:
	if draw_pile.is_empty() and not discard_pile.is_empty():
		draw_pile.append_array(discard_pile)
		discard_pile.clear()
		_shuffle(draw_pile)
	if draw_pile.is_empty():
		return null
	return draw_pile.pop_back()


func _shuffle(pile: Array[CardInstance]) -> void:
	for i: int in range(pile.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var temp: CardInstance = pile[i]
		pile[i] = pile[j]
		pile[j] = temp
