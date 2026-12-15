extends RefCounted

## D05 Tower loop logic (no UI). Owns one climb: home base -> floors 1-10 -> boss -> teleporter.
## The D01 TowerState is the single source of truth for what persists; this class adds the
## per-floor runtime (insect positions, lever, used events) that only the recovery snapshot keeps.
##
## Saves (D01 SaveCoordinator; optional so headless sims can run without disk):
##   room entry      autosave_tower(..., "room_entry") whenever the player enters a new area
##                   (and right after a fight ends, so the snapshot shows the cleared room)
##   combat turn     autosave_tower(..., "combat_turn") after every resolved turn of a fight
##   quit / death / abandon  end_tower_session (commit + shuffle; D-052 item rules)
##   boss beaten + teleporter  activate_tower_checkpoint (floor 10 checkpoint, D-048)
## There is no manual Save. A recovery snapshot is only offered as "Resume interrupted run".

signal changed
signal combat_started
signal combat_ended(outcome: String)
signal session_ended(reason: String)

const Tower = preload("res://scripts/state/tower_state.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const Loadout = preload("res://scripts/inventory/loadout.gd")
const StarterKit = preload("res://scripts/inventory/starter_kit.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")
const Gen = preload("res://scripts/tower/tower_floor_generator.gd")
const Insects = preload("res://scripts/tower/tower_insects.gd")
const Fight = preload("res://scripts/tower/tower_combat.gd")

const FLOOR_RUNTIME_KEYS: Array = ["floor_index", "layout_seed", "step", "lever_pulled", "used_events", "opened_secrets", "looted", "enemies"]
const SPIKE_DAMAGE: int = 3
const VENT_DAMAGE: int = 5
const SHRINE_HEAL: int = 20
## Placeholder (D-081): climbing the stairs restores this fraction of max HP; the landing on
## the boss floor restores all of it.
const STAIRS_HEAL_FRACTION: float = 0.35
const CACHE_ITEM: String = "minor_tonic"
const SECRET_ITEM: String = "ember_flask"
const DIR_VECTORS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]

var registry: ContentRegistry
var saves: RefCounted = null
var tower: RefCounted
var loadout: RefCounted
var cards: Array[CardData] = []
var floor: Dictionary = {}
var runtime: Dictionary = {}
var fight: RefCounted = null
var session_id: String = ""
var sequence: int = 0
var messages: Array[String] = []
var last_snapshot: Dictionary = {}
var last_end: Dictionary = {}
var autosave_failures: int = 0
## Tests set this to false to prove a climb needs nothing beyond the starter kit.
var allow_pickups: bool = true


func _init(p_registry: ContentRegistry, p_saves: RefCounted = null) -> void:
	registry = p_registry
	saves = p_saves
	# Sort by the String id: StringName order is pointer-based in Godot, so it can change
	# between launches and would break the fight replay after a crash.
	var ids: Array[StringName] = registry.item_ids()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var card: CardData = registry.get_item(id) as CardData
		if card != null:
			cards.append(card)
			cards.append(card)
	session_id = "session_%d" % Time.get_ticks_usec()


# --- Starting and loading ------------------------------------------------------------------

## New climb with the D03 starter kit. HP = the kit's derived max HP.
func start_new(seed_text: String) -> bool:
	var fresh: RefCounted = Tower.new_run(seed_text)
	_attach(fresh)
	StarterKit.apply(loadout)
	_sync_max_hp(true)
	if saves != null:
		var written: RefCounted = saves.start_new_tower(seed_text, tower.max_hp, func(state: RefCounted) -> void:
			state.inventory = tower.inventory
			state.consumables = tower.consumables)
		if written == null:
			return false
		_attach(written)
	_log("A new climb begins at the home base.")
	changed.emit()
	return true


## Loads a launch choice from SaveCoordinator.tower_launch_choice() (continue / resume_interrupted).
func load_choice(choice: Dictionary) -> Dictionary:
	if choice.get("state") == null:
		return {"ok": false, "error": "Nothing to load."}
	_attach(choice["state"])
	_sync_max_hp(false)
	fight = null
	floor = {}
	runtime = {}
	var floor_index: int = int(tower.location["floor_index"])
	if floor_index >= 1 and String(tower.location["room_id"]) != Tower.TELEPORTER_ROOM:
		_load_floor(floor_index)
		var saved: Variant = choice.get("floor")
		if saved is Dictionary:
			var errors: PackedStringArray = validate_floor_runtime(saved, floor)
			if not errors.is_empty():
				return {"ok": false, "error": "; ".join(errors)}
			runtime = runtime_from_dict(saved)
	var combat: Variant = choice.get("combat")
	if combat is Dictionary:
		var restored: Dictionary = Fight.restore(combat, registry, loadout, cards)
		if not restored["ok"]:
			return {"ok": false, "error": restored["error"]}
		fight = restored["fight"]
		fight.turn_saved_point.connect(_on_fight_save_point)
		combat_started.emit()
	_log("Interrupted run resumed." if choice.get("action") == "resume_interrupted" else "Climb continued.")
	changed.emit()
	return {"ok": true, "error": ""}


func _attach(state: RefCounted) -> void:
	tower = state
	loadout = Loadout.new()
	loadout.setup(registry, tower.inventory, tower.consumables, tower.current_run_id(), int(tower.location["floor_index"]))


## Max HP follows the loadout's derived stats (D03). New runs and shuffles start at full HP.
func _sync_max_hp(fill: bool) -> void:
	tower.max_hp = int(round(float(loadout.derived()[&"max_hp"])))
	tower.hp = tower.max_hp if fill else clampi(tower.hp, 0, tower.max_hp)


# --- Read-only views ------------------------------------------------------------------------

func mode() -> String:
	if fight != null:
		return "combat"
	if int(tower.location["floor_index"]) == 0:
		return "home"
	if String(tower.location["room_id"]) == Tower.TELEPORTER_ROOM:
		return "teleporter"
	return "floor"


func floor_index() -> int:
	return int(tower.location["floor_index"])


func player_cell() -> Vector2i:
	return Vector2i(int(tower.location["cell"][0]), int(tower.location["cell"][1]))


func revealed_areas(index: int = -1) -> Array:
	var target: int = floor_index() if index < 0 else index
	if target < 1:
		return []
	return tower.floors[target - 1]["revealed_rooms"]


func is_revealed(cell: Vector2i) -> bool:
	var area: String = Gen.area_of(floor, cell)
	return area != "" and revealed_areas().has(area)


func lever_pulled() -> bool:
	return runtime.get("lever_pulled", false)


func teleporter_open() -> bool:
	return floor_index() == Tower.BOSS_FLOOR and tower.boss_defeated


func enemy_at(cell: Vector2i) -> Dictionary:
	for enemy: Dictionary in runtime.get("enemies", []):
		if enemy["cell"] == cell:
			return enemy
	return {}


func spawn_for(enemy_id: String) -> Dictionary:
	if not floor["boss"].is_empty() and enemy_id == floor["boss"]["id"]:
		return {"id": enemy_id, "type": floor["boss"]["type"], "cell": floor["boss"]["cell"], "patrol": [floor["boss"]["cell"]], "carries": false}
	for spawn: Dictionary in floor["enemies"]:
		if spawn["id"] == enemy_id:
			return spawn
	return {}


## Passable for the player: open cells, opened secrets, the slope once it is stairs.
func is_walkable(cell: Vector2i) -> bool:
	if cell == floor.get("slope", Vector2i(-1, -1)):
		return lever_pulled()
	if Gen.is_open(floor, cell):
		return true
	for secret: Dictionary in floor["secrets"]:
		if runtime["opened_secrets"].has(secret["id"]) and (cell == secret["wall"] or cell == secret["alcove"]):
			return true
	return false


## Insects never climb the stairs or walk onto the lever.
func _insect_passable(cell: Vector2i) -> bool:
	if cell == floor.get("slope", Vector2i(-1, -1)) or cell == floor.get("lever", Vector2i(-1, -1)):
		return false
	return is_walkable(cell)


# --- Home base and floors ----------------------------------------------------------------

## Home base -> floor 1 (or the floor above the checkpoint).
func climb_from_home() -> Dictionary:
	if mode() != "home":
		return _fail("You are not at the home base.")
	return _enter_floor(tower.checkpoint_floor + 1, "You climb to floor %d.")


func _enter_floor(index: int, text: String) -> Dictionary:
	_load_floor(index)
	runtime = fresh_runtime(floor, tower.floors[index - 1]["cleared_encounters"])
	loadout.floor_index = index
	var start: Vector2i = floor["start"]
	tower.enter_room(index, Gen.area_of(floor, start), start, 0)
	_log(text % index)
	_autosave("room_entry")
	changed.emit()
	return _ok()


func _load_floor(index: int) -> void:
	floor = Gen.generate(index, tower.floors[index - 1]["layout_seed"])


static func fresh_runtime(p_floor: Dictionary, cleared: Array) -> Dictionary:
	var enemies: Array = []
	for spawn: Dictionary in p_floor["enemies"]:
		if not cleared.has(spawn["id"]):
			enemies.append(Insects.spawn_runtime(spawn))
	if not p_floor["boss"].is_empty() and not cleared.has(p_floor["boss"]["id"]):
		var boss: Dictionary = p_floor["boss"]
		enemies.append(Insects.spawn_runtime({"id": boss["id"], "type": boss["type"], "cell": boss["cell"]}))
	return {"floor_index": p_floor["floor_index"], "layout_seed": p_floor["layout_seed"], "step": 0, "lever_pulled": false, "used_events": [], "opened_secrets": [], "looted": [], "enemies": enemies}


## Player step. dir: 0 up, 1 right, 2 down, 3 left. Insects act after every successful step.
func move(dir: int) -> Dictionary:
	if mode() != "floor":
		return _fail("You cannot walk right now.")
	var facing: int = posmod(dir, 4)
	tower.location["facing"] = facing
	var target: Vector2i = player_cell() + DIR_VECTORS[facing]
	if target == floor["slope"] and not lever_pulled():
		return _fail("A smooth slope. Find the lever to raise the stairs.")
	if not is_walkable(target):
		return {"ok": false, "detail": "wall", "message": "A wall."}  # not logged: bumping walls would flood the log
	var contact: Dictionary = enemy_at(target)
	if not contact.is_empty():
		_start_fight(contact)
		return _ok("contact")
	_place_player(target)
	if target == floor["slope"]:
		return _climb_stairs()
	if teleporter_open() and target == floor["teleporter"]:
		return _use_teleporter()
	runtime["step"] = int(runtime["step"]) + 1
	var died: bool = _apply_cell(target)
	if died:
		return _ok("death")
	if mode() != "floor":
		return _ok()
	var hit: Dictionary = _insects_act()
	if not hit.is_empty():
		_start_fight(hit)
		return _ok("contact")
	changed.emit()
	return _ok()


func _place_player(target: Vector2i) -> void:
	var area: String = Gen.area_of(floor, target)
	var entering: bool = area != String(tower.location["room_id"]) and not revealed_areas().has(area)
	var new_area: bool = area != String(tower.location["room_id"])
	tower.location["cell"] = [target.x, target.y]
	if new_area:
		tower.enter_room(floor_index(), area, target, int(tower.location["facing"]))
		if entering:
			_log("Revealed: %s." % _area_label(area))
		_autosave("room_entry")


func _area_label(area: String) -> String:
	match area.left(1):
		"c":
			return "a corridor"
		"x":
			return "a hidden alcove"
	return "a room"


## Hazards, lever, events and chests on the cell the player stepped on. Returns true on death.
func _apply_cell(cell: Vector2i) -> bool:
	for hazard: Dictionary in floor["hazards"]:
		if hazard["cell"] != cell:
			continue
		var damage: int = 0
		if hazard["kind"] == "spikes":
			damage = SPIKE_DAMAGE
			_log("Spikes! You lose %d HP." % damage)
		elif vent_active(hazard):
			damage = VENT_DAMAGE
			_log("The ember vent burns you for %d HP." % damage)
		else:
			_log("The ember vent is cool for a moment.")
		tower.hp = maxi(0, tower.hp - damage)
		if tower.hp == 0:
			_die("A hazard finished you off.")
			return true
	if cell == floor["lever"] and not lever_pulled():
		runtime["lever_pulled"] = true
		_log("You pull the lever. Somewhere the slope grinds into stairs.")
	for event: Dictionary in floor["events"]:
		if event["cell"] == cell and not runtime["used_events"].has(event["id"]):
			_trigger_event(event)
	for secret: Dictionary in floor["secrets"]:
		if secret["alcove"] == cell and not runtime["looted"].has(secret["id"]):
			if _give_consumable(SECRET_ITEM, "%s_%d_%s" % [tower.current_run_id(), floor_index(), secret["id"]]):
				runtime["looted"].append(secret["id"])
				_log("Hidden chest: an Ember Flask.")
			else:
				_log("Hidden chest: an Ember Flask, but your strip is full.")
	return false


## Ember vents burn on alternate steps (phase is per vent).
func vent_active(hazard: Dictionary) -> bool:
	return (int(runtime.get("step", 0)) + int(hazard.get("phase", 0))) % 2 == 0


func _trigger_event(event: Dictionary) -> void:
	match String(event["kind"]):
		"shrine":
			var before: int = tower.hp
			tower.hp = mini(tower.max_hp, tower.hp + SHRINE_HEAL)
			runtime["used_events"].append(event["id"])
			_log("A shrine restores %d HP." % (tower.hp - before))
		"cache":
			if _give_consumable(CACHE_ITEM, "%s_%d_%s" % [tower.current_run_id(), floor_index(), event["id"]]):
				runtime["used_events"].append(event["id"])
				_log("Supply cache: a Minor Tonic.")
			else:
				_log("Supply cache: a Minor Tonic, but your strip is full. Come back later.")
		"map_fragment":
			runtime["used_events"].append(event["id"])
			var next: int = floor_index() + 1
			var shown: Array = reveal_whole_floor(next)
			_log("A map fragment shows %d areas of floor %d." % [shown.size(), next])


## Map fragment: marks every normal area of a floor as revealed in TowerState (D-050: the
## reveal belongs to that floor's identity and is dropped when the floor reshuffles).
func reveal_whole_floor(index: int) -> Array:
	if index < 1 or index > Tower.FLOOR_COUNT:
		return []
	var target: Dictionary = Gen.generate(index, tower.floors[index - 1]["layout_seed"])
	var revealed: Array = tower.floors[index - 1]["revealed_rooms"]
	for area: String in target["area_ids"]:
		if not revealed.has(area):
			revealed.append(area)
	return target["area_ids"]


## Pickups are marked with the current run id, so death drops them (D-052).
func _give_consumable(item_id: String, instance_id: String) -> bool:
	if not allow_pickups:
		return false
	for slot: int in tower.consumables.slots.size():
		if tower.consumables.slots[slot] == null:
			return tower.pick_up_consumable(slot, instance_id, item_id)
	return false


## "Search" (F): opens an adjacent cracked wall.
func search() -> Dictionary:
	if mode() != "floor":
		return _fail("Nothing to search here.")
	for secret: Dictionary in floor["secrets"]:
		if runtime["opened_secrets"].has(secret["id"]):
			continue
		for dir: Vector2i in DIR_VECTORS:
			if player_cell() + dir == secret["wall"]:
				runtime["opened_secrets"].append(secret["id"])
				var revealed: Array = revealed_areas()
				if not revealed.has(secret["id"]):
					revealed.append(secret["id"])
				_log("The cracked wall crumbles: a hidden alcove.")
				changed.emit()
				return _ok("secret")
	_log("You find nothing.")
	changed.emit()
	return _ok()


func _insects_act() -> Dictionary:
	var occupied: Dictionary = {}
	for enemy: Dictionary in runtime["enemies"]:
		occupied[enemy["cell"]] = true
	var passable: Callable = _insect_passable
	for enemy: Dictionary in runtime["enemies"]:
		if Insects.act(enemy, spawn_for(enemy["id"]), player_cell(), int(runtime["step"]), passable, occupied):
			return enemy
	return {}


func _climb_stairs() -> Dictionary:
	var next: int = floor_index() + 1
	var heal: int = int(round(tower.max_hp * STAIRS_HEAL_FRACTION))
	if next == Tower.BOSS_FLOOR:
		heal = tower.max_hp
	tower.hp = mini(tower.max_hp, tower.hp + heal)
	if next == Tower.BOSS_FLOOR:
		return _enter_floor(next, "Floor %d: a quiet landing below the nest. You rest to full HP.")
	return _enter_floor(next, "You climb the stairs to floor %d.")


# --- Fights ------------------------------------------------------------------------------------

func _start_fight(enemy: Dictionary) -> void:
	enemy["attempts"] = int(enemy["attempts"]) + 1
	var fight_seed: int = hash([floor["layout_seed"], enemy["id"], int(enemy["attempts"])]) & 0x7fffffff
	fight = Fight.begin(registry, loadout, cards, enemy["id"], enemy["type"], floor_index(), fight_seed, tower.hp)
	fight.turn_saved_point.connect(_on_fight_save_point)
	_log("%s attacks!" % Insects.display_name(enemy["type"]))
	if fight.take_save_point():
		_autosave("combat_turn")
	combat_started.emit()
	changed.emit()


func combat_input(method: String, arg: Variant = 0) -> Dictionary:
	if fight == null:
		return _fail("No fight.")
	return fight.input(method, arg)


func _on_fight_save_point() -> void:
	_autosave("combat_turn")


## Call once the fight shows ENDED (the UI's Continue button; the bot right away).
func finish_fight() -> Dictionary:
	if fight == null or not fight.is_over():
		return _fail("The fight is not over.")
	var outcome: String = String(fight.session.outcome)
	var enemy_id: String = fight.encounter_id
	var enemy: Dictionary = {}
	for entry: Dictionary in runtime["enemies"]:
		if entry["id"] == enemy_id:
			enemy = entry
	tower.hp = fight.player_hp()
	fight = null
	match outcome:
		"victory":
			tower.clear_encounter(floor_index(), enemy_id)
			runtime["enemies"].erase(enemy)
			if enemy_id == Insects.BOSS_ENCOUNTER_ID:
				tower.defeat_boss()
				_log("The Brood Matron falls. A black-void portal opens where she stood.")
			else:
				_log("Victory.")
				var spawn: Dictionary = spawn_for(enemy_id)
				if spawn.get("carries", false):
					if _give_consumable(CACHE_ITEM, "%s_%d_%s" % [tower.current_run_id(), floor_index(), enemy_id]):
						_log("It dropped a Minor Tonic.")
		"fled":
			enemy["state"] = Insects.RETURN
			enemy["cooldown"] = Insects.FLEE_COOLDOWN
			_log("You got away. The insect keeps whatever it carried.")
		"defeat":
			_die("You were defeated.")
			combat_ended.emit(outcome)
			return _ok("death")
	_autosave("room_entry")
	combat_ended.emit(outcome)
	changed.emit()
	return _ok(outcome)


func _use_teleporter() -> Dictionary:
	var ok: bool = saves.activate_tower_checkpoint(tower) if saves != null else tower.activate_teleporter()
	if not ok:
		return _fail("The teleporter did not respond.")
	floor = {}
	runtime = {}
	_log("You step into the portal. Floor 10 is now your checkpoint. Demo complete.")
	changed.emit()
	return _ok("teleporter")


# --- Ending a session --------------------------------------------------------------------------

## Intentional quit: keep every item, reshuffle floors above the checkpoint, full HP (D-052).
func quit() -> Dictionary:
	return _end("quit", "You leave the Tower. Your items stay with you; the floors above the checkpoint reshuffle.")


## Abandon = death rules (D-052): run pickups lost, durability penalty, reshuffle.
func abandon() -> Dictionary:
	return _end("abandon", "You abandon the climb. This climb's pickups are lost and gear is worn.")


func _die(text: String) -> void:
	_end("death", text + " You wake at the %s." % ("teleporter" if tower.checkpoint_floor > 0 else "home base"))


## Death writes tower.json before any defeat screen shows, so killing the game cannot dodge it.
func _end(reason: String, text: String) -> Dictionary:
	fight = null
	var before: Dictionary = {"grid": tower.inventory.to_dict(), "strip": tower.consumables.to_dict()}
	var ok: bool = saves.end_tower_session(tower, reason) if saves != null else tower.end_session(reason)
	if saves == null:
		tower.commit += 1
	if not ok:
		return _fail("Could not end the session.")
	floor = {}
	runtime = {}
	_attach(tower)
	_sync_max_hp(false)
	last_end = {"reason": reason, "before": before}
	_log(text)
	session_ended.emit(reason)
	changed.emit()
	return _ok(reason)


# --- Snapshots ---------------------------------------------------------------------------------

func _autosave(trigger: String) -> void:
	sequence += 1
	var combat: Variant = fight.export() if fight != null else null
	var floor_state: Variant = runtime_to_dict(runtime) if not runtime.is_empty() else null
	last_snapshot = {"trigger": trigger, "tower": tower.to_dict(), "combat": combat, "floor": floor_state}
	if saves != null:
		if not saves.autosave_tower(session_id, sequence, trigger, tower, combat, floor_state)["ok"]:
			autosave_failures += 1


## Everything that defines "where the player is", in JSON-ready form (tests compare these).
func snapshot() -> Dictionary:
	return {"tower": tower.to_dict(), "combat": fight.export() if fight != null else null, "floor": runtime_to_dict(runtime) if not runtime.is_empty() else null}


static func runtime_to_dict(value: Dictionary) -> Dictionary:
	var enemies: Array = []
	for enemy: Dictionary in value["enemies"]:
		var cell: Vector2i = enemy["cell"]
		enemies.append({"id": enemy["id"], "type": enemy["type"], "cell": [cell.x, cell.y], "state": enemy["state"], "patrol_index": int(enemy["patrol_index"]), "cooldown": int(enemy["cooldown"]), "attempts": int(enemy["attempts"])})
	return {
		"floor_index": int(value["floor_index"]),
		"layout_seed": String(value["layout_seed"]),
		"step": int(value["step"]),
		"lever_pulled": bool(value["lever_pulled"]),
		"used_events": (value["used_events"] as Array).duplicate(),
		"opened_secrets": (value["opened_secrets"] as Array).duplicate(),
		"looted": (value["looted"] as Array).duplicate(),
		"enemies": enemies,
	}


static func runtime_from_dict(value: Dictionary) -> Dictionary:
	var enemies: Array = []
	for enemy: Dictionary in value["enemies"]:
		enemies.append({"id": String(enemy["id"]), "type": String(enemy["type"]), "cell": Vector2i(int(enemy["cell"][0]), int(enemy["cell"][1])), "state": String(enemy["state"]), "patrol_index": int(enemy["patrol_index"]), "cooldown": int(enemy["cooldown"]), "attempts": int(enemy["attempts"])})
	return {
		"floor_index": int(value["floor_index"]),
		"layout_seed": String(value["layout_seed"]),
		"step": int(value["step"]),
		"lever_pulled": bool(value["lever_pulled"]),
		"used_events": _strings(value["used_events"]),
		"opened_secrets": _strings(value["opened_secrets"]),
		"looted": _strings(value["looted"]),
		"enemies": enemies,
	}


static func _strings(values: Array) -> Array:
	var result: Array = []
	for item: Variant in values:
		result.append(String(item))
	return result


## The floor runtime must belong to the floor the TowerState says the player is on.
static func validate_floor_runtime(value: Variant, p_floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary):
		errors.append("Floor state must be an object.")
		return errors
	for key: String in FLOOR_RUNTIME_KEYS:
		if not value.has(key):
			errors.append("Floor state is missing %s." % key)
	if not errors.is_empty():
		return errors
	if int(value["floor_index"]) != int(p_floor["floor_index"]) or String(value["layout_seed"]) != String(p_floor["layout_seed"]):
		errors.append("Floor state belongs to a different floor.")
	for enemy: Variant in value["enemies"]:
		if not (enemy is Dictionary) or not Insects.TYPES.has(String(enemy.get("type", ""))) or not Insects.STATES.has(String(enemy.get("state", ""))):
			errors.append("Floor state has a bad insect.")
			break
	return errors


# --- Debug shortcuts (D05 manual check only) ---------------------------------------------------

## Jumps straight to a floor's arrival cell. Marked DEBUG in the UI; uses normal autosaves.
func debug_jump(index: int) -> Dictionary:
	if fight != null:
		return _fail("Finish the fight first.")
	index = clampi(index, 1, Tower.FLOOR_COUNT)
	if mode() == "teleporter":
		return _fail("The demo is complete; quit to reshuffle or start a new climb.")
	return _enter_floor(index, "DEBUG: jumped to floor %d.")


## Floor 10, standing next to the boss.
func debug_jump_boss() -> Dictionary:
	var result: Dictionary = debug_jump(Tower.BOSS_FLOOR)
	if not result["ok"] or floor["boss"].is_empty():
		return result
	var boss_cell: Vector2i = floor["boss"]["cell"]
	for dir: Vector2i in DIR_VECTORS:
		var cell: Vector2i = boss_cell + dir
		if is_walkable(cell):
			_place_player(cell)
			_log("DEBUG: next to the Brood Matron. Step into her to fight.")
			_autosave("room_entry")
			changed.emit()
			break
	return result


func debug_full_heal() -> void:
	tower.hp = tower.max_hp
	_log("DEBUG: full heal.")
	changed.emit()


func _log(text: String) -> void:
	messages.append(text)
	if messages.size() > 60:
		messages.pop_front()


func _ok(detail: String = "") -> Dictionary:
	return {"ok": true, "detail": detail, "message": messages[-1] if not messages.is_empty() else ""}


func _fail(text: String) -> Dictionary:
	_log(text)
	return {"ok": false, "detail": "", "message": text}
