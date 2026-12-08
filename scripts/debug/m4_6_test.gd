@tool
extends EditorScript

var _failures: int = 0


func _check(label: String, condition: bool) -> void:
	if not condition:
		_failures += 1
	print("%s: %s" % ["PASS" if condition else "FAIL", label])


func _fx(kind: StringName, amount: float, stat: StringName = &"") -> EffectData:
	var effect: EffectData = EffectData.new()
	effect.kind = kind
	effect.amount = amount
	effect.stat_id = stat
	return effect


func _card(tag: CardData.ActionTag) -> CardData:
	var card: CardData = CardData.new()
	card.action_tag = tag
	return card


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()

	var wheel: TileWheel = TileWheel.new()
	wheel.setup()
	_check("normal wheel has five tiles", wheel.tile_count() == 5)
	_check("wheel starts on strike", wheel.current() == TileWheel.STRIKE)
	_check("upcoming shows the next tiles", wheel.upcoming(2) == [TileWheel.GUARD, TileWheel.ITEM])
	_check("advance moves to guard", wheel.advance() == TileWheel.GUARD)
	for _i: int in 3:
		wheel.advance()
	_check("fourth advance reaches hand", wheel.current() == TileWheel.HAND)
	_check("wheel wraps back to strike", wheel.advance() == TileWheel.STRIKE)
	_check("upcoming wraps around", wheel.upcoming(5) == [TileWheel.GUARD, TileWheel.ITEM, TileWheel.ORDER, TileWheel.HAND, TileWheel.STRIKE])

	var spire: TileWheel = TileWheel.new()
	spire.setup(true)
	_check("spire wheel has six tiles", spire.tile_count() == 6)
	for _i: int in 5:
		spire.advance()
	_check("flee is the sixth tile", spire.current() == TileWheel.FLEE)
	_check("spire wheel wraps to strike", spire.advance() == TileWheel.STRIKE)

	wheel.setup(false, 3)
	_check("start index selects the tile", wheel.current() == TileWheel.ORDER)
	wheel.setup(false, -1)
	_check("negative start index wraps", wheel.current() == TileWheel.HAND)

	wheel.setup()
	_check("matching tag matches", wheel.matches(TileWheel.STRIKE))
	_check("other tag does not match", not wheel.matches(TileWheel.GUARD))
	_check("empty tag never matches", not wheel.matches(&""))
	_check("match gives the multiplier", is_equal_approx(wheel.multiplier_for(TileWheel.STRIKE), 1.5))
	_check("no match gives 1.0", is_equal_approx(wheel.multiplier_for(TileWheel.GUARD), 1.0) and is_equal_approx(wheel.multiplier_for(&""), 1.0))
	wheel.match_multiplier = 2.0
	_check("multiplier is configurable", is_equal_approx(wheel.multiplier_for(TileWheel.STRIKE), 2.0))
	wheel.match_multiplier = 1.5

	_check("card tags map to wheel tags", TileWheel.tag_for_card(_card(CardData.ActionTag.STRIKE)) == TileWheel.STRIKE and TileWheel.tag_for_card(_card(CardData.ActionTag.GUARD)) == TileWheel.GUARD and TileWheel.tag_for_card(_card(CardData.ActionTag.ITEM)) == TileWheel.ITEM and TileWheel.tag_for_card(_card(CardData.ActionTag.HAND)) == TileWheel.HAND)
	_check("untagged card maps to an empty tag", TileWheel.tag_for_card(_card(CardData.ActionTag.NONE)) == &"")

	var runner: EffectRunner = EffectRunner.new()
	var warden: CombatantState = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, registry, {&"max_hp": 60.0, &"speed": 8.0})
	var ghoul: CombatantState = CombatantState.new(&"ghoul", "Ghoul", CombatantState.Team.ENEMY, registry, {&"max_hp": 30.0, &"speed": 5.0})
	var on_ghoul: Array[CombatantState] = [ghoul]
	var on_warden: Array[CombatantState] = [warden]

	var results: Array[EffectRunner.Result] = runner.apply(_fx(&"damage", 10.0), warden, on_ghoul, &"", wheel.multiplier_for(TileWheel.STRIKE))
	_check("matching strike deals 15", is_equal_approx(results[0].amount, 15.0) and is_equal_approx(ghoul.hp, 15.0))
	results = runner.apply(_fx(&"damage", 10.0), warden, on_ghoul, &"", wheel.multiplier_for(TileWheel.GUARD))
	_check("non-matching tag deals 10", is_equal_approx(results[0].amount, 10.0) and is_equal_approx(ghoul.hp, 5.0))

	wheel.advance()
	runner.apply(_fx(&"block", 6.0), warden, on_warden, &"", wheel.multiplier_for(TileWheel.GUARD))
	_check("matching guard gives 9 block", is_equal_approx(warden.block, 9.0))
	runner.apply(_fx(&"modify_stat", 3.0, &"speed"), warden, on_warden, &"", 1.5)
	_check("multiplier does not scale stat changes", is_equal_approx(warden.speed(), 11.0))

	print("M4.6 result: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
