class_name CombatSession
extends RefCounted

# Runs one fight: party, enemies, deck, wheel and speed queue.
# Placeholder rules for the debug scene:
# - Card abilities run directly and their triggers are ignored.
# - Damage targets the first living opponent. Block, heal and stat effects target the actor.
# - After every action (player or enemy) the wheel and the queue advance.
# - Enemy turns resolve automatically using their telegraphed action (no tile bonus yet).
# D02 additions (all optional, older callers are unchanged):
# - Damage can name an explicit target; without one it hits the first living opponent.
# - defer_enemy_turns = true (set before setup) makes enemies act one at a time through
#   run_next_enemy_turn(), so CombatWheelController can show each action before the next.
# - use_item() and flee() back the Item and Flee wheel actions. Nothing here is timed.
# D03 addition (Josh: Flee must not always work):
# - flee() rolls against flee_chance() using an RNG seeded from the fight seed, so the same
#   seed and the same choices always give the same result. A failed attempt uses the turn
#   (enemies act) and logs "Flee failed (NN%).". Success ends the fight as before.

const WHEEL_STRIKE_DAMAGE: float = 5.0
const WHEEL_GUARD_BLOCK: float = 4.0
const MAX_AUTO_STEPS: int = 50
const Stats = preload("res://scripts/stats/derived_stats.gd")
const FLEE_SEED_SALT: int = 7919

var party: Party = Party.new()
var enemies: Array[EnemyUnit] = []
var deck: Deck = Deck.new()
var wheel: TileWheel = TileWheel.new()
var queue: TurnQueue = TurnQueue.new()
var log_lines: Array[String] = []
var outcome: StringName = &""
# Outcomes: &"" (ongoing), &"victory", &"defeat", &"fled" (Tower only, rewards forfeited).
var rewards_forfeited: bool = false
var defer_enemy_turns: bool = false
## Last Flee attempt: {"chance", "roll", "success"} (empty until someone tries).
var last_flee: Dictionary = {}

var _flee_rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _runner: EffectRunner = EffectRunner.new()


func setup(registry: ContentRegistry, members: Array[CombatantState], enemy_datas: Array[EnemyData], cards: Array[CardData], seed_value: int, spire: bool = false) -> void:
	party = Party.new()
	enemies.clear()
	log_lines.clear()
	outcome = &""
	rewards_forfeited = false
	last_flee = {}
	_flee_rng.seed = hash([seed_value, FLEE_SEED_SALT])
	for member: CombatantState in members:
		party.add_member(member)
	for data: EnemyData in enemy_datas:
		enemies.append(EnemyUnit.new(data, registry))
	deck = Deck.new()
	deck.setup(cards, seed_value)
	deck.refill()
	wheel = TileWheel.new()
	wheel.setup(spire)
	var roster: Array[CombatantState] = []
	roster.append_array(party.members)
	for unit: EnemyUnit in enemies:
		roster.append(unit.combatant)
	queue = TurnQueue.new()
	queue.build(roster)
	_log("Fight starts (seed %d)." % seed_value)
	if not defer_enemy_turns:
		_run_enemy_turns()


func current_actor() -> CombatantState:
	return queue.current()


func is_player_turn() -> bool:
	var actor: CombatantState = queue.current()
	return outcome == &"" and actor != null and actor.team == CombatantState.Team.PLAYER


func can_act() -> bool:
	return is_player_turn() and not deck.has_pending_overflow()


func play_card(instance: CardInstance, target: CombatantState = null) -> bool:
	if not can_act() or not deck.hand.has(instance) or not instance.is_playable():
		return false
	var actor: CombatantState = queue.current()
	var tag: StringName = TileWheel.tag_for_card(instance.card)
	var multiplier: float = wheel.multiplier_for(tag)
	_log("%s plays %s%s." % [actor.display_name, instance.card.display_name, _match_text(tag, multiplier)])
	deck.play(instance)
	for ability: AbilityData in instance.card.abilities:
		if ability != null and ability.effect != null:
			_apply_effect(ability.effect, actor, multiplier, target)
	_finish_action()
	return true


func wheel_strike(target: CombatantState = null) -> bool:
	return _wheel_action(TileWheel.STRIKE, &"damage", WHEEL_STRIKE_DAMAGE, "Strike", target)


func wheel_guard() -> bool:
	return _wheel_action(TileWheel.GUARD, &"block", WHEEL_GUARD_BLOCK, "Guard")


# Cycling swaps a hand card for a new one and costs a tile.
func cycle_card(instance: CardInstance) -> bool:
	if not can_act() or not deck.cycle(instance):
		return false
	_log("%s cycles %s (costs a tile)." % [queue.current().display_name, instance.card.display_name])
	_finish_action()
	return true


# Resolves a pending overflow by discarding the new card or a card from the hand.
func resolve_overflow(instance: CardInstance) -> bool:
	if outcome != &"" or not deck.resolve_overflow(instance):
		return false
	_log("Hand is full: discarded %s." % instance.card.display_name)
	return true


# Uses a consumable's effect. The caller removes the item from the strip. Item actions match the ITEM tile.
func use_item(effect: EffectData, label: String, target: CombatantState = null) -> bool:
	if not can_act() or effect == null:
		return false
	var actor: CombatantState = queue.current()
	var multiplier: float = wheel.multiplier_for(TileWheel.ITEM)
	_log("%s uses item %s%s." % [actor.display_name, label, _match_text(TileWheel.ITEM, multiplier)])
	_apply_effect(effect, actor, multiplier, target)
	_finish_action()
	return true


# Ends the fight as &"fled". The mode rules (Tower only, not bosses) live in CombatWheelController.
# Returns true when an attempt was made (check outcome or last_flee for the result).
func flee() -> bool:
	if not can_act():
		return false
	var chance: float = flee_chance()
	var roll: float = _flee_rng.randf()
	last_flee = {"chance": chance, "roll": roll, "success": roll < chance}
	if not last_flee["success"]:
		_log("Flee failed (%d%%)." % roundi(chance * 100.0))
		_finish_action()
		return true
	_log("%s flees (%d%%). This encounter's rewards are forfeited." % [queue.current().display_name, roundi(chance * 100.0)])
	outcome = &"fled"
	rewards_forfeited = true
	return true


# Chance for the player whose turn it is (or the first party member), from their speed.
func flee_chance() -> float:
	var actor: CombatantState = queue.current()
	if actor == null or actor.team != CombatantState.Team.PLAYER:
		actor = party.members[0] if not party.members.is_empty() else null
	if actor == null:
		return Stats.FLEE_BASE_CHANCE
	return Stats.flee_chance_for_speed(actor.speed())


func living_enemies() -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	for unit: EnemyUnit in enemies:
		if unit.combatant.is_alive():
			result.append(unit.combatant)
	return result


# Runs exactly one enemy turn when defer_enemy_turns is on. Returns false if it is not an enemy's turn.
func run_next_enemy_turn() -> bool:
	if outcome != &"":
		return false
	var actor: CombatantState = queue.current()
	if actor == null or actor.team == CombatantState.Team.PLAYER:
		return false
	_enemy_step(actor)
	return true


func _wheel_action(tag: StringName, kind: StringName, amount: float, label: String, target: CombatantState = null) -> bool:
	if not can_act():
		return false
	var actor: CombatantState = queue.current()
	var multiplier: float = wheel.multiplier_for(tag)
	_log("%s uses %s%s." % [actor.display_name, label, _match_text(tag, multiplier)])
	var effect: EffectData = EffectData.new()
	effect.kind = kind
	effect.amount = amount
	_apply_effect(effect, actor, multiplier, target)
	_finish_action()
	return true


func _match_text(tag: StringName, multiplier: float) -> String:
	if wheel.matches(tag):
		return " (matches the %s tile, x%.2f)" % [tag, multiplier]
	return ""


func _apply_effect(effect: EffectData, actor: CombatantState, multiplier: float, target: CombatantState = null) -> void:
	var targets: Array[CombatantState] = []
	match effect.kind:
		&"draw":
			var drawn: Array[CardInstance] = deck.draw(int(effect.amount))
			_log("  %s draws %d card(s)." % [actor.display_name, drawn.size()])
			if deck.has_pending_overflow():
				_log("  Hand is full: discard the new card or one from your hand.")
			return
		&"damage":
			var opponents: Array[CombatantState] = _opponents_of(actor)
			if target != null and opponents.has(target):
				targets.append(target)
			elif not opponents.is_empty():
				targets.append(opponents[0])
		&"block", &"heal", &"modify_stat", &"raise_cap":
			targets.append(actor)
		_:
			_log("  Effect '%s' is not handled yet." % effect.kind)
			return
	_log_results(_runner.apply(effect, actor, targets, &"", multiplier))


func _opponents_of(actor: CombatantState) -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	if actor.team == CombatantState.Team.PLAYER:
		for unit: EnemyUnit in enemies:
			if unit.combatant.is_alive():
				result.append(unit.combatant)
	else:
		result.append_array(party.living_members())
	return result


func _log_results(results: Array[EffectRunner.Result]) -> void:
	for result: EffectRunner.Result in results:
		if result.applied:
			_log("  %s: %s %.1f (hp %.1f/%.1f, block %.1f)" % [result.target.display_name, result.kind, result.amount, result.target.hp, result.target.max_hp(), result.target.block])
		else:
			_log("  %s: not applied (%s)" % [result.target.display_name, result.note])


func _finish_action() -> void:
	_check_outcome()
	if outcome != &"":
		return
	wheel.advance()
	queue.advance()
	if not defer_enemy_turns:
		_run_enemy_turns()


func _run_enemy_turns() -> void:
	var steps: int = 0
	while outcome == &"" and steps < MAX_AUTO_STEPS:
		var actor: CombatantState = queue.current()
		if actor == null or actor.team == CombatantState.Team.PLAYER:
			break
		if _unit_for(actor) == null:
			break
		steps += 1
		_enemy_step(actor)


func _enemy_step(actor: CombatantState) -> void:
	var unit: EnemyUnit = _unit_for(actor)
	if unit == null:
		queue.advance()
		return
	if unit.next_action != null:
		_log("%s uses %s." % [actor.display_name, unit.next_action.display_name])
	var opponents: Array[CombatantState] = []
	opponents.assign(party.members)
	_log_results(unit.act(_runner, opponents))
	_check_outcome()
	if outcome != &"":
		return
	wheel.advance()
	queue.advance()


func _unit_for(combatant: CombatantState) -> EnemyUnit:
	for unit: EnemyUnit in enemies:
		if unit.combatant == combatant:
			return unit
	return null


func _check_outcome() -> void:
	if party.is_defeated():
		outcome = &"defeat"
		_log("The party is defeated.")
		return
	for unit: EnemyUnit in enemies:
		if unit.combatant.is_alive():
			return
	outcome = &"victory"
	_log("Victory!")


func _log(text: String) -> void:
	log_lines.append(text)
