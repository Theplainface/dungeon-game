class_name TileWheel
extends RefCounted

# The action wheel. One tile is highlighted at a time and the highlight advances after every action.
# An action whose tag matches the highlighted tile gets match_multiplier.
# Tags belong to actions (a card, an item or a basic wheel action), not to the wheel itself.
# Flee is only on the wheel in Spire fights.

const STRIKE: StringName = &"strike"
const GUARD: StringName = &"guard"
const ITEM: StringName = &"item"
const ORDER: StringName = &"order"
const HAND: StringName = &"hand"
const FLEE: StringName = &"flee"

# Placeholder value. Other multipliers (for example from speed) are planned after the demo.
var match_multiplier: float = 1.5

var _tiles: Array[StringName] = []
var _index: int = 0


func setup(include_flee: bool = false, start_index: int = 0) -> void:
	_tiles.assign([STRIKE, GUARD, ITEM, ORDER, HAND])
	if include_flee:
		_tiles.append(FLEE)
	_index = posmod(start_index, _tiles.size())


func tile_count() -> int:
	return _tiles.size()


func current() -> StringName:
	if _tiles.is_empty():
		return &""
	return _tiles[_index]


func advance() -> StringName:
	if _tiles.is_empty():
		return &""
	_index = (_index + 1) % _tiles.size()
	return current()


# The next count tiles after the current one, for display.
func upcoming(count: int) -> Array[StringName]:
	var result: Array[StringName] = []
	if _tiles.is_empty():
		return result
	for offset: int in range(1, count + 1):
		result.append(_tiles[(_index + offset) % _tiles.size()])
	return result


func matches(tag: StringName) -> bool:
	return tag != &"" and tag == current()


func multiplier_for(tag: StringName) -> float:
	if matches(tag):
		return match_multiplier
	return 1.0


static func tag_for_card(card: CardData) -> StringName:
	match card.action_tag:
		CardData.ActionTag.STRIKE:
			return STRIKE
		CardData.ActionTag.GUARD:
			return GUARD
		CardData.ActionTag.ITEM:
			return ITEM
		CardData.ActionTag.HAND:
			return HAND
	return &""
