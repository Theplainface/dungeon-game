class_name TurnQueue
extends RefCounted

# One tile per living combatant per round, fastest first.
# Speed is read only when a round's tiles are built, so mid-round changes apply next round.

var round_number: int = 0

var _roster: Array[CombatantState] = []
var _tiles: Array[CombatantState] = []
var _cursor: int = 0


func build(combatants: Array[CombatantState]) -> void:
	_roster = combatants.duplicate()
	round_number = 0
	_start_round()


func current() -> CombatantState:
	if _cursor >= _tiles.size():
		return null
	return _tiles[_cursor]


func advance() -> CombatantState:
	_cursor += 1
	_skip_dead()
	if _cursor >= _tiles.size():
		_start_round()
	return current()


# Living combatants still to act this round, starting with the current tile.
func remaining() -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	for i: int in range(_cursor, _tiles.size()):
		if _tiles[i].is_alive():
			result.append(_tiles[i])
	return result


func peek(count: int) -> Array[CombatantState]:
	var result: Array[CombatantState] = remaining()
	if count < result.size():
		result.resize(maxi(count, 0))
	return result


# Adds a combatant (for example a summon). Its tile goes to the end of this round.
func insert(combatant: CombatantState) -> bool:
	if _roster.has(combatant):
		return false
	_roster.append(combatant)
	_tiles.append(combatant)
	return true


func remove(combatant: CombatantState) -> bool:
	if not _roster.has(combatant):
		return false
	_roster.erase(combatant)
	var index: int = _tiles.find(combatant)
	if index != -1:
		_tiles.remove_at(index)
		if index < _cursor:
			_cursor -= 1
	if _cursor >= _tiles.size():
		_start_round()
	return true


# Moves a tile that has not acted yet so it acts right after the current tile.
func move_next(combatant: CombatantState) -> bool:
	var index: int = _tiles.find(combatant)
	if index <= _cursor:
		return false
	_tiles.remove_at(index)
	_tiles.insert(_cursor + 1, combatant)
	return true


# Pushes a tile that has not acted yet later in this round, clamped to the end.
func delay(combatant: CombatantState, slots: int) -> bool:
	var index: int = _tiles.find(combatant)
	if index <= _cursor or slots <= 0:
		return false
	_tiles.remove_at(index)
	_tiles.insert(mini(index + slots, _tiles.size()), combatant)
	return true


func _start_round() -> void:
	round_number += 1
	_cursor = 0
	var living: Array[CombatantState] = []
	for combatant: CombatantState in _roster:
		if combatant.is_alive():
			living.append(combatant)
	living.sort_custom(_faster_first)
	_tiles = living


func _skip_dead() -> void:
	while _cursor < _tiles.size() and not _tiles[_cursor].is_alive():
		_cursor += 1


# Ties keep roster order, so results are the same every run.
func _faster_first(a: CombatantState, b: CombatantState) -> bool:
	var speed_a: float = a.speed()
	var speed_b: float = b.speed()
	if not is_equal_approx(speed_a, speed_b):
		return speed_a > speed_b
	return _roster.find(a) < _roster.find(b)
