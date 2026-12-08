@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _make(registry: ContentRegistry, id: StringName, spd: float) -> CombatantState:
	return CombatantState.new(id, String(id).capitalize(), CombatantState.Team.PLAYER, registry, {&"max_hp": 20.0, &"speed": spd})


func _ids(list: Array[CombatantState]) -> Array:
	var result: Array = []
	for combatant: CombatantState in list:
		result.append(combatant.id)
	return result


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()

	var a: CombatantState = _make(registry, &"a", 8.0)
	var b: CombatantState = _make(registry, &"b", 5.0)
	var c: CombatantState = _make(registry, &"c", 12.0)
	var d: CombatantState = _make(registry, &"d", 5.0)
	var roster: Array[CombatantState] = [a, b, c, d]

	var queue: TurnQueue = TurnQueue.new()
	queue.build(roster)
	_check("round 1 sorted by speed, tie by roster order", _ids(queue.remaining()) == [&"c", &"a", &"b", &"d"])
	_check("round number is 1", queue.round_number == 1)
	_check("current is the fastest", queue.current() == c)
	_check("peek(2) returns two tiles", _ids(queue.peek(2)) == [&"c", &"a"])

	queue.advance()
	_check("advance moves to next tile", queue.current() == a)

	b.get_stat_block(&"speed").set_value(15.0)
	_check("speed change does not reorder this round", _ids(queue.remaining()) == [&"a", &"b", &"d"])

	queue.advance()
	queue.advance()
	queue.advance()
	_check("queue wraps to round 2", queue.round_number == 2)
	_check("speed change applies next round", _ids(queue.remaining()) == [&"b", &"c", &"a", &"d"])

	c.take_damage(999.0)
	queue.advance()
	_check("dead tile is skipped", queue.current() == a)
	_check("remaining excludes the dead", _ids(queue.remaining()) == [&"a", &"d"])

	var e: CombatantState = _make(registry, &"e", 3.0)
	_check("insert adds a summon", queue.insert(e))
	_check("duplicate insert rejected", not queue.insert(e))
	_check("summon acts last this round", _ids(queue.remaining()) == [&"a", &"d", &"e"])

	_check("move_next works", queue.move_next(e) and _ids(queue.remaining()) == [&"a", &"e", &"d"])
	_check("move_next rejects the current tile", not queue.move_next(a))
	_check("delay clamps to the end", queue.delay(e, 5) and _ids(queue.remaining()) == [&"a", &"d", &"e"])

	_check("remove a pending tile", queue.remove(d) and _ids(queue.remaining()) == [&"a", &"e"])
	_check("remove a tile that already acted keeps current", queue.remove(b) and queue.current() == a)
	_check("remove unknown returns false", not queue.remove(b))

	queue.advance()
	queue.advance()
	_check("round 3 starts without removed or dead units", queue.round_number == 3 and _ids(queue.remaining()) == [&"a", &"e"])

	a.take_damage(999.0)
	e.take_damage(999.0)
	queue.advance()
	_check("empty queue returns null", queue.current() == null)

	print("M4.2 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
