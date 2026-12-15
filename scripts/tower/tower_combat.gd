extends RefCounted

## D05 Tower fight: a D02 CombatSession + CombatWheelController built from the D03 loadout,
## plus an input journal so a crash mid-fight can be restored exactly (D-079).
##
## Combat is fully deterministic for a given seed and input sequence (seeded deck shuffle,
## seeded Flee roll, enemies cycle their actions in order). So the recovery snapshot does not
## copy every internal field; it stores the fight's starting point (seed, enemy, player HP,
## consumable strip) and every accepted player input. Restore rebuilds the fight and replays
## the inputs, then checks the result against the stored log fingerprint and strip.
## Animations are not journaled: the replay settles every resolution immediately.

signal turn_saved_point

const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Insects = preload("res://scripts/tower/tower_insects.gd")

const INPUTS: Array[String] = ["select_action", "select_card", "cycle_card", "select_item", "select_target", "discard_overflow", "cancel"]
const KEYS: Array = ["encounter_id", "enemy_type", "floor_index", "seed", "start_hp", "start_consumables", "inputs", "log_size", "log_hash"]

var session: CombatSession
var controller: CombatWheelController
var encounter_id: String = ""
var enemy_type: String = ""
var floor_index: int = 0
var seed_value: int = 0
var start_hp: int = 0
var start_consumables: Dictionary = {}
var inputs: Array = []
var boss: bool = false

var _resolved_since_point: bool = true


## loadout: the D03 Loadout whose strip is the TowerState's live consumable strip.
static func begin(registry: ContentRegistry, loadout: RefCounted, cards: Array[CardData], p_encounter_id: String, p_enemy_type: String, p_floor_index: int, p_seed: int, hp: int) -> RefCounted:
	var fight = load("res://scripts/tower/tower_combat.gd").new()
	fight.encounter_id = p_encounter_id
	fight.enemy_type = p_enemy_type
	fight.floor_index = p_floor_index
	fight.seed_value = p_seed
	fight.start_hp = hp
	fight.start_consumables = loadout.strip.to_dict()
	fight._build(registry, loadout, cards)
	return fight


func _build(registry: ContentRegistry, loadout: RefCounted, cards: Array[CardData]) -> void:
	var player: CombatantState = loadout.make_combatant()
	player.hp = clampf(float(start_hp), 1.0, player.max_hp())
	var members: Array[CombatantState] = [player]
	var enemy_datas: Array[EnemyData] = [Insects.make_enemy_data(enemy_type, floor_index)]
	boss = enemy_datas[0].tier == &"boss"
	session = CombatSession.new()
	session.defer_enemy_turns = true
	session.setup(registry, members, enemy_datas, cards, seed_value, true)
	controller = CombatWheelController.new()
	controller.turn_resolved.connect(_on_turn_resolved)
	controller.state_changed.connect(_on_state_changed)
	controller.setup(session, CombatWheelController.MODE_TOWER, loadout.strip)


## Every player input goes through here so it can be journaled. method is one of INPUTS.
## select_action takes an action name ("strike", "hand", ...); the others take an index.
func input(method: String, arg: Variant = 0) -> Dictionary:
	if not INPUTS.has(method):
		return {"ok": false, "reason": &"unknown_input", "message": "Unknown input."}
	var result: Dictionary
	var saved: Variant
	if method == "cancel":
		result = controller.cancel()
		saved = 0
	elif method == "select_action":
		result = controller.select_action(StringName(str(arg)))
		saved = str(arg)
	else:
		result = controller.call(method, int(arg))
		saved = int(arg)
	if result["ok"]:
		inputs.append([method, saved])
	return result


func player() -> CombatantState:
	return session.party.members[0]


func player_hp() -> int:
	return maxi(0, ceili(player().hp))


func is_over() -> bool:
	return controller.state == CombatWheelController.State.ENDED


## True when the fight is waiting for the player after something resolved: a Q03a
## "after every combat turn" save point (also true once at the start of the fight).
func take_save_point() -> bool:
	var state: int = controller.state
	var resting: bool = state == CombatWheelController.State.CHOOSE_ACTION or state == CombatWheelController.State.DISCARD_OVERFLOW or state == CombatWheelController.State.ENDED
	if resting and _resolved_since_point:
		_resolved_since_point = false
		return true
	return false


func _on_turn_resolved(_event: Dictionary) -> void:
	_resolved_since_point = true


func _on_state_changed(_state: int) -> void:
	if take_save_point():
		turn_saved_point.emit()


func export() -> Dictionary:
	return {
		"encounter_id": encounter_id,
		"enemy_type": enemy_type,
		"floor_index": floor_index,
		"seed": seed_value,
		"start_hp": start_hp,
		"start_consumables": start_consumables.duplicate(true),
		"inputs": inputs.duplicate(true),
		"log_size": session.log_lines.size(),
		"log_hash": log_hash(),
	}


func log_hash() -> String:
	return str("\n".join(PackedStringArray(session.log_lines)).hash())


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary):
		errors.append("Combat state must be an object.")
		return errors
	for key: String in KEYS:
		if not value.has(key):
			errors.append("Combat state is missing %s." % key)
	if not errors.is_empty():
		return errors
	if not Insects.TYPES.has(String(value["enemy_type"])):
		errors.append("Unknown enemy type.")
	if not (value["inputs"] is Array):
		errors.append("Combat inputs must be a list.")
	else:
		for entry: Variant in value["inputs"]:
			if not (entry is Array) or entry.size() != 2 or not INPUTS.has(String(entry[0])):
				errors.append("Bad combat input.")
				break
	errors.append_array(Strip.validate(value["start_consumables"]))
	return errors


## Rebuilds a fight from export(). The loadout's strip is reset to the fight's starting strip
## and replay uses it up again. Returns {"ok", "fight", "error"}.
static func restore(value: Variant, registry: ContentRegistry, loadout: RefCounted, cards: Array[CardData]) -> Dictionary:
	var errors: PackedStringArray = validate(value)
	if not errors.is_empty():
		return {"ok": false, "fight": null, "error": "; ".join(errors)}
	var fight = load("res://scripts/tower/tower_combat.gd").new()
	fight.encounter_id = String(value["encounter_id"])
	fight.enemy_type = String(value["enemy_type"])
	fight.floor_index = int(value["floor_index"])
	fight.seed_value = int(value["seed"])
	fight.start_hp = int(value["start_hp"])
	fight.start_consumables = (value["start_consumables"] as Dictionary).duplicate(true)
	var strip: RefCounted = Strip.from_dict(fight.start_consumables)
	loadout.strip.slots = strip.slots
	fight._build(registry, loadout, cards)
	for entry: Array in value["inputs"]:
		var arg: Variant = str(entry[1]) if String(entry[0]) == "select_action" else int(entry[1])
		var result: Dictionary = fight.input(String(entry[0]), arg)
		if not result["ok"]:
			return {"ok": false, "fight": null, "error": "Replay rejected %s: %s" % [entry[0], result["reason"]]}
		fight.controller.settle_all()
	fight._resolved_since_point = false
	if fight.session.log_lines.size() != int(value["log_size"]) or fight.log_hash() != String(value["log_hash"]):
		return {"ok": false, "fight": null, "error": "Replay does not match the saved fight."}
	return {"ok": true, "fight": fight, "error": ""}


## Everything observable about the fight, for exactness checks (tests and debug).
func fingerprint() -> Dictionary:
	var bodies: Array = []
	for body: CombatantState in [player()] + session.living_enemies():
		bodies.append([String(body.id), body.hp, body.block])
	var enemies: Array = []
	for unit: EnemyUnit in session.enemies:
		enemies.append([unit.combatant.hp, unit.combatant.block, String(unit.next_action.id) if unit.next_action != null else "", unit._action_index])
	return {
		"bodies": bodies,
		"enemies": enemies,
		"hand": _ids(session.deck.hand),
		"draw": _ids(session.deck.draw_pile),
		"discard": _ids(session.deck.discard_pile),
		"overflow": _ids(session.deck.overflow),
		"wheel": [session.wheel._index, session.wheel.current()],
		"queue": [session.queue.round_number, session.queue._cursor, session.queue.current().display_name if session.queue.current() != null else ""],
		"outcome": String(session.outcome),
		"log": session.log_lines.duplicate(),
		"flee_rng": session._flee_rng.state,
		"controller": controller.state,
		"strip": controller.strip.to_dict() if controller.strip != null else {},
	}


static func _ids(cards: Array[CardInstance]) -> Array:
	var result: Array = []
	for instance: CardInstance in cards:
		result.append([String(instance.card.id), instance.disabled])
	return result
