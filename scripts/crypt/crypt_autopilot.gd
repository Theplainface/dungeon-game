extends RefCounted

## D06 auto-play helper used by tests (seed-set evidence) and by the debug scene's
## "Auto" buttons. It only presses buttons the player could press: wheel actions
## through CombatWheelController (Crypt mode, so never Flee) and route choices
## through CryptGauntletRun. It is a simple, not-clever policy on purpose: if it
## can finish the gauntlet, a person can too.

const Run = preload("res://scripts/crypt/crypt_gauntlet_run.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")

## Route policies: "first" (always option 0), "last", "random" (seeded),
## "fight" (prefers combat exits and combat-heavy omens), "safe" (avoids combat).
const POLICIES: Array[String] = ["first", "last", "random", "fight", "safe"]


## Plays one fight to the end. Returns the outcome (&"victory"/&"defeat").
static func play_combat(controller: CombatWheelController, max_steps: int = 2000) -> StringName:
	var steps: int = 0
	while controller.state != CombatWheelController.State.ENDED and steps < max_steps:
		steps += 1
		match controller.state:
			CombatWheelController.State.RESOLVING:
				controller.finish_resolving()
			CombatWheelController.State.DISCARD_OVERFLOW:
				controller.discard_overflow(0)
			CombatWheelController.State.CHOOSE_TARGET:
				var best: int = -1
				var best_hp: float = INF
				for option: Dictionary in controller.target_options():
					if option["valid"] and option["hp"] < best_hp:
						best_hp = option["hp"]
						best = option["index"]
				controller.select_target(best)
			CombatWheelController.State.CHOOSE_CARD, CombatWheelController.State.CHOOSE_ITEM:
				controller.cancel()
			CombatWheelController.State.CHOOSE_ACTION:
				_take_turn(controller)
	return controller.session.outcome


static func _take_turn(controller: CombatWheelController) -> void:
	var player: CombatantState = controller.session.party.members[0]
	var ratio: float = player.hp / maxf(1.0, player.max_hp())
	var incoming: float = 0.0
	for intent: Dictionary in controller.enemy_intents():
		if intent["alive"] and intent["kind"] == "damage":
			incoming += float(intent["amount"])
	if ratio < 0.45 and _use_item(controller, "minor_tonic"):
		return
	if ratio < 0.6 and incoming >= 5.0 and player.block < incoming and _use_item(controller, "smoke_vial"):
		return
	if _use_item(controller, "ember_flask"):
		return
	if controller.action_info(&"hand")["enabled"]:
		var hand: Array[Dictionary] = controller.hand_options()
		var pick: int = _pick_card(controller, hand, ratio, incoming)
		if pick >= 0:
			controller.select_action(&"hand")
			if controller.select_card(pick)["ok"]:
				return
			controller.cancel()
	controller.select_action(&"strike")


static func _use_item(controller: CombatWheelController, item_id: String) -> bool:
	if not controller.action_info(&"item")["enabled"]:
		return false
	for option: Dictionary in controller.item_options():
		if option["usable"] and option["item_id"] == item_id:
			controller.select_action(&"item")
			if controller.select_item(option["slot"])["ok"]:
				return true
			controller.cancel()
	return false


static func _pick_card(controller: CombatWheelController, hand: Array[Dictionary], ratio: float, incoming: float) -> int:
	var best: int = -1
	var best_score: float = -1.0
	for option: Dictionary in hand:
		if not option["playable"]:
			continue
		var card: CardData = controller.session.deck.hand[option["index"]].card
		var score: float = 0.0
		for ability: AbilityData in card.abilities:
			if ability == null or ability.effect == null:
				continue
			match ability.effect.kind:
				&"damage":
					score += ability.effect.amount * 1.2
				&"heal":
					score += ability.effect.amount * (2.0 if ratio < 0.6 else 0.3)
				&"block":
					score += ability.effect.amount * 0.6
				&"draw":
					score += 1.0
		if option["matches_tile"]:
			score *= 1.5
		if score > best_score:
			best_score = score
			best = option["index"]
	return best if best_score >= 5.0 else -1


## Plays a whole run with a route policy. Returns a summary dictionary.
static func play_run(run: RefCounted, policy: String, policy_seed: int = 0, max_rooms: int = 400) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = policy_seed
	var rooms_visited: Array[String] = [run.state.room_id]
	var kinds: Dictionary = {}
	var fights: int = 0
	var guard: int = 0
	while run.outcome == "" and guard < max_rooms:
		guard += 1
		match run.phase:
			Run.PHASE_FORK:
				run.choose_mouth(_pick_mouth(run.fork_view(), policy, rng))
				_track(run, rooms_visited, kinds)
			Run.PHASE_CHOICE:
				var choices: Array = run.room_view()["choices"]
				run.choose_option(_pick_choice(run, choices, rng, policy))
			Run.PHASE_COMBAT:
				fights += 1
				play_combat(run.combat_controller)
				run.finish_combat()
			Run.PHASE_EXIT:
				run.choose_exit(_pick_exit(run.exit_options(), policy, rng))
				_track(run, rooms_visited, kinds)
	return {"outcome": run.outcome, "rooms": rooms_visited, "kinds": kinds, "fights": fights, "hp": run.state.hp, "route_length": run.state.route.size(), "floor": run.state.floor_index}


static func _track(run: RefCounted, rooms_visited: Array[String], kinds: Dictionary) -> void:
	rooms_visited.append(run.state.room_id)
	var kind: String = run.current_room().get("kind", "")
	kinds[kind] = kinds.get(kind, 0) + 1


static func _pick_mouth(view: Dictionary, policy: String, rng: RandomNumberGenerator) -> int:
	var mouths: Array = view["mouths"]
	match policy:
		"last":
			return mouths.size() - 1
		"random":
			return rng.randi_range(0, mouths.size() - 1)
		"fight", "safe":
			for mouth: Dictionary in mouths:
				var combat_possible: bool = mouth["possible_kinds"].has("combat")
				if combat_possible == (policy == "fight"):
					return mouth["index"]
	return 0


static func _pick_exit(options: Array[Dictionary], policy: String, rng: RandomNumberGenerator) -> int:
	match policy:
		"last":
			return options.size() - 1
		"random":
			return rng.randi_range(0, options.size() - 1)
		"fight", "safe":
			for option: Dictionary in options:
				if (option["kind"] == "combat") == (policy == "fight"):
					return option["index"]
	return 0


## Event/mystery choices: heal when hurt, otherwise vary with the policy.
static func _pick_choice(run: RefCounted, choices: Array, rng: RandomNumberGenerator, policy: String) -> int:
	if choices.is_empty():
		return 0
	var hurt: bool = run.state.hp < run.state.max_hp * 0.85
	if hurt:
		for choice: Dictionary in choices:
			var label: String = choice["label"]
			if label.begins_with("Pray") or label.begins_with("Rest") or label.begins_with("Wipe"):
				return choice["index"]
	if policy == "random":
		return rng.randi_range(0, choices.size() - 1)
	if run.state.consumables.slots.find(null) < 0:
		for choice: Dictionary in choices:
			if choice["label"].begins_with("Leave") or choice["label"].begins_with("Walk") or choice["label"].begins_with("Look"):
				return choice["index"]
	if policy == "safe":
		return choices.size() - 1
	return 0
