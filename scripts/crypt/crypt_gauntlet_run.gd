extends RefCounted

## D06 ten-floor Crypt gauntlet run controller (logic only; no nodes).
##
## Owns one D01 CryptRunState. The state's `route` is the full decision log:
## every mouth picked at a fork, every exit picked inside a floor, and every
## choice made in an event or mystery room, in order. Replaying the route over the
## seeded floors puts the player back in `room_id`, so no new save fields are
## needed. Room outcomes (HP, consumables, equipment) live in the state itself.
##
## Autosave happens on every room entry (D01). Save and quit writes the snapshot
## taken at room entry, so resuming always restarts the current room at entry.
## Room outcomes are seeded by run seed + room id, so reloading never rerolls them.
##
## Hidden information (D-093): see fork_view() and exit_options().
## D07 hook: `fork_presented` fires with the same view the debug UI draws; an
## animated corridor presenter can listen to it and call choose_mouth().

signal room_entered(view: Dictionary)
signal fork_presented(view: Dictionary)
signal combat_started(session: CombatSession, controller: CombatWheelController)
signal run_finished(outcome: String)

const Generator = preload("res://scripts/crypt/crypt_floor_generator.gd")
const Content = preload("res://scripts/crypt/crypt_gauntlet_content.gd")
const CryptState = preload("res://scripts/state/crypt_run_state.gd")
const Loadout = preload("res://scripts/inventory/loadout.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")

## Placeholder: HP restored (percent of max) when passing a terminal fork (D-094).
const FORK_RESPITE_PCT: float = 30.0
const CHARACTER_DECK: Array[StringName] = [&"gw_strike", &"gw_guard", &"gw_requiem", &"gw_headstone", &"gw_grave_dirt", &"gw_exhume"]

## Phases inside a room.
const PHASE_FORK: String = "fork"
const PHASE_CHOICE: String = "choice"
const PHASE_COMBAT: String = "combat"
const PHASE_EXIT: String = "exit"
const PHASE_DEAD: String = "dead"
const PHASE_WON: String = "won"

var state: RefCounted = null
var coordinator: RefCounted = null
var registry: ContentRegistry = null
var phase: String = ""
var outcome: String = ""
var last_result: String = ""
var revealed_fork: bool = false
var combat: CombatSession = null
var combat_controller: CombatWheelController = null
var save_count: int = 0
var last_save_ok: bool = true
var _floors: Dictionary = {}
var _entry_snapshot: Dictionary = {}
var _pending_ambush: Array = []


func _init(p_registry: ContentRegistry, p_coordinator: RefCounted = null) -> void:
	registry = p_registry
	coordinator = p_coordinator


# --- Lifecycle ----------------------------------------------------------------------------

## Fresh run from the profile's collection (D01: inventory and strip start empty).
func start_new(seed_text: String, profile: RefCounted) -> bool:
	var fresh: RefCounted = null
	if coordinator != null:
		fresh = coordinator.start_new_crypt(seed_text, profile)
	else:
		fresh = CryptState.new_run(seed_text, profile)
	if fresh == null:
		return false
	state = fresh
	state.room_id = "f1_gate"
	state.floor_index = 1
	_sync_max_hp(true)
	_reset_room_flags()
	_floors.clear()
	_enter_current_room()
	return true


## Resume a saved run. Returns false when the route does not replay to room_id
## (treated like a corrupt save: the caller offers the D01 recovery choices).
func resume(saved: RefCounted) -> bool:
	if saved == null or not saved.is_resumable():
		return false
	var replay: Dictionary = replay_route(saved)
	if not replay["ok"]:
		return false
	state = saved
	_floors.clear()
	_reset_room_flags()
	revealed_fork = replay["revealed_fork"]
	_enter_current_room()
	return true


## D01 Save and quit: writes the room-entry snapshot (resume restarts the room).
func save_and_quit() -> bool:
	if coordinator == null or _entry_snapshot.is_empty():
		return false
	var snapshot: RefCounted = CryptState.from_dict(_entry_snapshot)
	return coordinator.save_crypt(snapshot)["ok"]


func abandon() -> void:
	if state == null:
		return
	state.end_run()
	_save()
	outcome = "abandoned"
	phase = PHASE_DEAD
	run_finished.emit(outcome)


# --- Views (what the player may see) --------------------------------------------------------

func floor_layout(floor_index: int) -> Dictionary:
	if not _floors.has(floor_index):
		_floors[floor_index] = Generator.generate(state.run_seed, floor_index, state.generation_version)
	return _floors[floor_index]


func current_room() -> Dictionary:
	return floor_layout(state.floor_index)["rooms"].get(state.room_id, {})


## Room as shown to the player after entering it (content is revealed on entry).
func room_view() -> Dictionary:
	var room: Dictionary = current_room()
	var view: Dictionary = {"room_id": state.room_id, "floor_index": state.floor_index, "kind": room.get("kind", ""), "phase": phase, "name": "", "text": "", "choices": [], "result": last_result}
	match room.get("kind", ""):
		"fork":
			view["name"] = "The Crypt gate" if state.room_id == "f1_gate" else "Terminal fork, floor %d" % state.floor_index
			view["text"] = "Three mouths open ahead. You cannot see where they lead."
		"combat", "boss":
			var names: PackedStringArray = []
			for enemy_id: String in room["content"]:
				names.append(Content.ENEMIES[enemy_id]["name"])
			view["name"] = ", ".join(names)
			view["text"] = "The Crypt boss blocks the way out." if room["kind"] == "boss" else "Enemies stir."
		"event":
			var event: Dictionary = Content.EVENTS[room["content"]]
			view["name"] = event["name"]
			view["text"] = event["text"]
			for index: int in event["choices"].size():
				view["choices"].append({"index": index, "label": event["choices"][index]["label"]})
		"mystery":
			var mystery: Dictionary = Content.MYSTERIES[room["content"]]
			view["name"] = mystery["name"]
			view["text"] = mystery["text"]
			for index: int in mystery["choices"].size():
				view["choices"].append({"index": index, "label": mystery["choices"][index]["label"]})
		"shop":
			view["name"] = Content.SHOP["name"]
			view["text"] = Content.SHOP["text"]
	return view


## Hidden-information rule H1: a fork shows one omen per mouth, never the room.
## `revealed_kind` is filled only after the Bell Rope mystery reveals this fork.
func fork_view() -> Dictionary:
	if phase != PHASE_FORK:
		return {}
	var next_floor_index: int = 1 if state.room_id == "f1_gate" else state.floor_index + 1
	var omens: Array[Dictionary] = Generator.mouth_omens(state.run_seed, floor_layout(next_floor_index), state.generation_version)
	var mouths: Array[Dictionary] = []
	for entry: Dictionary in omens:
		mouths.append({
			"index": entry["mouth"],
			"omen": entry["omen"],
			"omen_text": entry["text"],
			"possible_kinds": Generator.OMENS[entry["omen"]]["kinds"].duplicate(),
			"revealed_kind": entry["kind"] if revealed_fork and state.room_id != "f1_gate" else "",
		})
	return {"room_id": state.room_id, "from_floor": state.floor_index, "to_floor": next_floor_index, "mouths": mouths}


## Hidden-information rule H2: inside a floor, each exit shows the next room's
## kind (mystery shows "?"), never its contents. Boss and fork are always named.
func exit_options() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if phase != PHASE_EXIT:
		return result
	var rooms: Dictionary = floor_layout(state.floor_index)["rooms"]
	var room: Dictionary = current_room()
	for index: int in room["next"].size():
		var next_id: String = room["next"][index]
		var kind: String = rooms[next_id]["kind"]
		var direction: String = "ahead"
		if kind != "fork" and kind != "boss":
			var delta: int = int(rooms[next_id]["lane"]) - int(room["lane"])
			direction = "left" if delta < 0 else ("right" if delta > 0 else "ahead")
		result.append({"index": index, "room_id": next_id, "kind": kind, "label": _kind_label(kind), "direction": direction})
	return result


## Debug only: the whole floor with contents (breaks hidden information on purpose).
func debug_floor_dump(floor_index: int) -> Dictionary:
	return floor_layout(floor_index)


# --- Inputs -------------------------------------------------------------------------------

func choose_mouth(index: int) -> Dictionary:
	if phase != PHASE_FORK:
		return _fail("Not at a fork.")
	if index < 0 or index >= Generator.MOUTHS:
		return _fail("No such mouth.")
	var next_floor_index: int = 1 if state.room_id == "f1_gate" else state.floor_index + 1
	var respite: int = 0
	if state.room_id != "f1_gate":
		# D-094 placeholder respite: passing a terminal fork restores some HP.
		var before: int = state.hp
		state.hp = mini(state.max_hp, state.hp + int(ceil(state.max_hp * FORK_RESPITE_PCT / 100.0)))
		respite = state.hp - before
	state.choose_fork(index)
	state.floor_index = next_floor_index
	state.room_id = floor_layout(next_floor_index)["entries"][index]
	revealed_fork = false
	_enter_current_room()
	if respite > 0:
		last_result = "You catch your breath in the corridor (healed %d)." % respite
	return _ok()


func choose_exit(index: int) -> Dictionary:
	if phase != PHASE_EXIT:
		return _fail("Finish this room first.")
	var room: Dictionary = current_room()
	if index < 0 or index >= room["next"].size():
		return _fail("No such exit.")
	state.choose_fork(index)
	state.room_id = room["next"][index]
	_enter_current_room()
	return _ok()


func choose_option(index: int) -> Dictionary:
	if phase != PHASE_CHOICE:
		return _fail("Nothing to choose here.")
	var room: Dictionary = current_room()
	var effects: Array = []
	var text: String = ""
	match room["kind"]:
		"event":
			var choices: Array = Content.EVENTS[room["content"]]["choices"]
			if index < 0 or index >= choices.size():
				return _fail("No such choice.")
			effects = choices[index]["effects"]
			text = choices[index]["label"]
		"mystery":
			var choices: Array = Content.MYSTERIES[room["content"]]["choices"]
			if index < 0 or index >= choices.size():
				return _fail("No such choice.")
			var picked: Dictionary = _mystery_outcome(room, index)
			effects = picked["effects"]
			text = picked["text"]
		_:
			return _fail("Nothing to choose here.")
	state.choose_fork(index)
	var lines: PackedStringArray = [text]
	lines.append_array(_apply_effects(effects))
	last_result = "\n".join(lines)
	if not _pending_ambush.is_empty():
		_begin_combat(_pending_ambush)
		_pending_ambush = []
	else:
		phase = PHASE_EXIT
	return _ok()


## Call after the combat controller reaches ENDED.
func finish_combat() -> Dictionary:
	if phase != PHASE_COMBAT or combat == null or combat.outcome == &"":
		return _fail("The fight is not over.")
	var player: CombatantState = combat.party.members[0]
	state.hp = maxi(0, int(ceil(player.hp)))
	var was_boss: bool = current_room().get("kind", "") == "boss"
	var result: StringName = combat.outcome
	combat = null
	combat_controller = null
	if result == &"victory":
		if was_boss:
			last_result = "The Crypt boss falls. The Crypt is cleared. Nothing carries over (the Crypt unlocks nothing)."
			_finish("victory")
		else:
			var prefix: String = last_result + "\n" if last_result != "" else ""
			last_result = prefix + "Victory. HP %d/%d." % [state.hp, state.max_hp]
			phase = PHASE_EXIT
	else:
		state.hp = 0
		last_result = "You fall in the Crypt. The run is over; start a new one from the menu."
		_finish("defeat")
	return _ok()


# --- Debug shortcuts ----------------------------------------------------------------------

## Debug: a fresh run placed at the start of `floor_index` (the route is filled with
## first choices so it replays), full HP, empty strip. Mouth picks the entry lane.
func debug_jump_to_floor(seed_text: String, profile: RefCounted, floor_index: int, mouth: int = 0) -> bool:
	if not start_new(seed_text, profile):
		return false
	floor_index = clampi(floor_index, 1, Generator.FLOOR_COUNT)
	while state.floor_index < floor_index or (state.floor_index == floor_index and phase == PHASE_FORK):
		if phase == PHASE_FORK:
			var next_floor: int = 1 if state.room_id == "f1_gate" else state.floor_index + 1
			var last_hop: bool = next_floor == floor_index
			choose_mouth(mouth if last_hop else 0)
		else:
			_debug_skip_room()
	_sync_max_hp(true)
	_save()
	_entry_snapshot = state.to_dict()
	return true


## Debug: like jump_to_floor(10) and then walk straight to the boss room.
func debug_jump_to_boss(seed_text: String, profile: RefCounted) -> bool:
	if not debug_jump_to_floor(seed_text, profile, Generator.FLOOR_COUNT):
		return false
	while current_room().get("kind", "") != "boss":
		_debug_skip_room()
	_sync_max_hp(true)
	_save()
	_entry_snapshot = state.to_dict()
	return true


## Debug: resolve the current non-combat room with its first choice and take exit 0.
func _debug_skip_room() -> void:
	if phase == PHASE_CHOICE:
		state.choose_fork(0)
		phase = PHASE_EXIT
	if phase == PHASE_COMBAT:
		combat = null
		combat_controller = null
		phase = PHASE_EXIT
	if phase == PHASE_EXIT:
		var room: Dictionary = current_room()
		state.choose_fork(0)
		state.room_id = room["next"][0]
		_enter_current_room(false)


# --- Route replay (save validation) ---------------------------------------------------------

## Walks the route over the seeded floors. ok = the walk ends at saved.room_id.
func replay_route(saved: RefCounted) -> Dictionary:
	var floor_index: int = 1
	var room: String = "f1_gate"
	var awaiting_choice: bool = false
	var fork_revealed: bool = false
	var layouts: Dictionary = {}
	for step: Dictionary in saved.route:
		if int(step["floor_index"]) != floor_index:
			return {"ok": false, "revealed_fork": false}
		var choice: int = int(step["choice_index"])
		if not layouts.has(floor_index):
			layouts[floor_index] = Generator.generate(saved.run_seed, floor_index, saved.generation_version)
		var rooms: Dictionary = layouts[floor_index]["rooms"]
		if not rooms.has(room):
			return {"ok": false, "revealed_fork": false}
		var kind: String = rooms[room]["kind"]
		if awaiting_choice:
			if kind == "mystery" and rooms[room]["content"] == "ph_mystery_bell_rope":
				var picked: Dictionary = _mystery_outcome_for(saved.run_seed, rooms[room], choice)
				for effect: Dictionary in picked["effects"]:
					if effect["op"] == "reveal_fork":
						fork_revealed = true
			awaiting_choice = false
			continue
		if kind == "fork":
			if choice < 0 or choice >= Generator.MOUTHS or floor_index == Generator.FLOOR_COUNT:
				return {"ok": false, "revealed_fork": false}
			floor_index = 1 if room == "f1_gate" else floor_index + 1
			if not layouts.has(floor_index):
				layouts[floor_index] = Generator.generate(saved.run_seed, floor_index, saved.generation_version)
			room = layouts[floor_index]["entries"][choice]
			fork_revealed = false
		else:
			var next: Array = rooms[room]["next"]
			if choice < 0 or choice >= next.size():
				return {"ok": false, "revealed_fork": false}
			room = next[choice]
		var landed_kind: String = layouts[floor_index]["rooms"][room]["kind"]
		awaiting_choice = landed_kind == "event" or landed_kind == "mystery"
	var ok: bool = room == saved.room_id and floor_index == saved.floor_index
	return {"ok": ok, "revealed_fork": fork_revealed}


# --- Internals ----------------------------------------------------------------------------

func _enter_current_room(autosave: bool = true) -> void:
	last_result = ""
	var room: Dictionary = current_room()
	match room.get("kind", ""):
		"fork":
			phase = PHASE_FORK
		"event", "mystery":
			phase = PHASE_CHOICE
		"shop":
			phase = PHASE_EXIT
			last_result = "The stall stays shut. (Shops arrive after the demo.)"
		"combat", "boss":
			phase = PHASE_COMBAT
	if autosave:
		_save()
		_entry_snapshot = state.to_dict()
	room_entered.emit(room_view())
	if phase == PHASE_FORK:
		fork_presented.emit(fork_view())
	elif phase == PHASE_COMBAT:
		_begin_combat(room["content"])


func _begin_combat(enemy_ids: Array) -> void:
	var loadout: RefCounted = _loadout()
	var player: CombatantState = loadout.make_combatant()
	player.hp = clampf(float(state.hp), 1.0, player.max_hp())
	var members: Array[CombatantState] = [player]
	var enemies: Array[EnemyData] = []
	for enemy_id: String in enemy_ids:
		enemies.append(Content.enemy_data(enemy_id, state.floor_index))
	combat = CombatSession.new()
	combat.defer_enemy_turns = true
	combat.setup(registry, members, enemies, _deck(), ("crypt_d06_fight:%s:%s:%d" % [state.run_seed, state.room_id, state.route.size()]).hash(), false)
	combat_controller = CombatWheelController.new()
	combat_controller.setup(combat, CombatWheelController.MODE_CRYPT, state.consumables)
	phase = PHASE_COMBAT
	combat_started.emit(combat, combat_controller)


## Character deck (Gravewarden cards, two copies each) plus any carried-in profile
## cards that exist in the registry (D-092).
func _deck() -> Array[CardData]:
	var ids: Array[StringName] = CHARACTER_DECK.duplicate()
	for card_id: String in state.entry_collection.get("cards", []):
		ids.append(StringName(card_id))
	var cards: Array[CardData] = []
	for id: StringName in ids:
		var card: CardData = registry.get_item(id) as CardData
		if card != null:
			cards.append(card)
			if CHARACTER_DECK.has(id):
				cards.append(card)
	return cards


func _loadout() -> RefCounted:
	var loadout: RefCounted = Loadout.new()
	loadout.setup(registry, state.inventory, state.consumables, state.current_run_id(), state.floor_index)
	return loadout


func _sync_max_hp(fill: bool = false) -> void:
	var max_hp: int = int(_loadout().derived().get(&"max_hp", float(state.max_hp)))
	state.max_hp = max_hp
	state.hp = max_hp if fill else mini(state.hp, max_hp)


func _apply_effects(effects: Array) -> PackedStringArray:
	var lines: PackedStringArray = []
	var serial: int = 0
	for effect: Dictionary in effects:
		serial += 1
		match effect["op"]:
			"heal":
				var before: int = state.hp
				state.hp = mini(state.max_hp, state.hp + int(effect["amount"]))
				lines.append("Healed %d." % (state.hp - before))
			"heal_pct":
				var before_pct: int = state.hp
				state.hp = mini(state.max_hp, state.hp + int(ceil(state.max_hp * float(effect["amount"]) / 100.0)))
				lines.append("Healed %d." % (state.hp - before_pct))
			"damage":
				var loss: int = mini(int(effect["amount"]), state.hp - 1)
				state.hp -= loss
				lines.append("Lost %d HP (events never kill; HP stays at 1 or more)." % loss)
			"consumable":
				var slot: int = state.consumables.slots.find(null)
				var item_id: String = effect["item_id"]
				if slot < 0:
					lines.append("No free consumable slot; the %s is left behind." % Catalog.display_name(item_id))
				else:
					state.pick_up_consumable(slot, _instance_id(serial), item_id)
					lines.append("Gained %s (slot %d, this run only)." % [Catalog.display_name(item_id), slot + 1])
			"equipment":
				lines.append(_place_equipment(effect["item_id"], _instance_id(serial)))
			"ambush":
				_pending_ambush.append(effect["enemy_id"])
				lines.append("Ambush.")
			"reveal_fork":
				revealed_fork = true
				lines.append("This floor's fork is revealed.")
	return lines


func _place_equipment(item_id: String, instance_id: String) -> String:
	var loadout: RefCounted = _loadout()
	var data: EquipmentData = registry.get_item(StringName(item_id)) as EquipmentData
	var name: String = data.display_name if data != null and data.display_name != "" else item_id
	for y: int in loadout.Inventory.ROWS:
		for x: int in loadout.Inventory.COLUMNS:
			if loadout.place_new(instance_id, item_id, Vector2i(x, y))["ok"]:
				_sync_max_hp()
				return "Equipped %s (this run only)." % name
	return "No room in the pack; the %s is left behind." % name


func _instance_id(serial: int) -> String:
	return "crypt_%s_%s_%d_%d" % [state.run_seed, state.room_id, state.route.size(), serial]


func _mystery_outcome(room: Dictionary, choice: int) -> Dictionary:
	return _mystery_outcome_for(state.run_seed, room, choice)


static func _mystery_outcome_for(run_seed: String, room: Dictionary, choice: int) -> Dictionary:
	var outcomes: Array = Content.MYSTERIES[room["content"]]["choices"][choice]["outcomes"]
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("crypt_d06_mystery:%s:%s:%d" % [run_seed, room["id"], choice]).hash()
	return outcomes[rng.randi_range(0, outcomes.size() - 1)]


func _finish(result: String) -> void:
	outcome = result
	phase = PHASE_WON if result == "victory" else PHASE_DEAD
	state.end_run()
	_save()
	run_finished.emit(result)


func _save() -> void:
	if coordinator == null or state == null:
		return
	last_save_ok = coordinator.save_crypt(state)["ok"]
	save_count += 1


func _reset_room_flags() -> void:
	phase = ""
	outcome = ""
	last_result = ""
	revealed_fork = false
	combat = null
	combat_controller = null
	_pending_ambush = []


static func _kind_label(kind: String) -> String:
	match kind:
		"combat":
			return "Combat"
		"event":
			return "Event"
		"mystery":
			return "?"
		"shop":
			return "Shop (closed)"
		"boss":
			return "Boss"
		"fork":
			return "Terminal fork"
	return kind


func _ok() -> Dictionary:
	return {"ok": true, "message": ""}


func _fail(message: String) -> Dictionary:
	return {"ok": false, "message": message}
