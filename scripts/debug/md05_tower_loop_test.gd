extends SceneTree

## D05 Turris Deorum loop checks (headless). Run:
##   godot --headless --path . --script res://scripts/debug/md05_tower_loop_test.gd
## Covers: seeded generation over the documented seed set (all 10 floors valid and
## completable from the starter kit by the bot), spawn/exit/reveal invariants, insect
## states, Flee rules, boss -> teleporter checkpoint, crash restore exactness (room entry
## and mid-fight), quit/death/abandon shuffle rules, and the view's labels.
## Only user://test_fixtures/md05/* is written. Real save files are hashed before and after.

const Tower = preload("res://scripts/state/tower_state.gd")
const SaveCoordinator = preload("res://scripts/state/save_coordinator.gd")
const Recovery = preload("res://scripts/state/tower_recovery.gd")
const Run = preload("res://scripts/tower/tower_run.gd")
const Bot = preload("res://scripts/tower/tower_bot.gd")
const Gen = preload("res://scripts/tower/tower_floor_generator.gd")
const Validator = preload("res://scripts/tower/tower_floor_validator.gd")
const Insects = preload("res://scripts/tower/tower_insects.gd")
const Fight = preload("res://scripts/tower/tower_combat.gd")
const LegacyStore = preload("res://scripts/menu/menu_run_save_store.gd")
const ViewScene = preload("res://scenes/tower/tower_loop.tscn")
const S = CombatWheelController.State

const FIXTURE: String = "user://test_fixtures/md05"
const PROTECTED: PackedStringArray = ["user://run_save.json", "user://settings.cfg", "user://saves/profile.json", "user://saves/tower.json", "user://saves/crypt_run.json", "user://d05_tower_preview/tower.json", "user://d05_tower_preview/tower_recovery.json"]

## The documented D05 seed set (docs/demo-plan/D05-TOWER-LOOP.md).
const SEEDS: Array[String] = ["1001", "1002", "1003", "1004", "1005", "1006", "1007", "1008", "1009", "1010", "1011", "1012", "1013", "1014", "1015", "1016", "1017", "1018", "1019", "1020"]

var _checks: int = 0
var _failures: int = 0
var _registry: ContentRegistry


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var before: Dictionary = _fingerprint()
	_registry = ContentRegistry.new()
	_registry.load_all()
	_test_generation()
	_test_bot_climbs()
	_test_floor_entry_invariants()
	_test_reveal_tracks_visits()
	_test_map_fragment_and_secret()
	_test_exits()
	_test_insect_states()
	_test_flee_rules()
	_test_boss_teleporter()
	_test_crash_restore_mid_fight()
	_test_crash_restore_room_entry()
	_test_quit_rules()
	_test_death_and_abandon_rules()
	_test_bad_snapshots()
	await _test_view()
	_check("protected user files untouched", _fingerprint() == before)
	print("md05 tower loop: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


# --- Helpers -----------------------------------------------------------------------------------

func _check(label: String, condition: bool) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		print("FAIL: " + label)


func _fingerprint() -> Dictionary:
	var result: Dictionary = {}
	for path: String in PROTECTED:
		result[path] = FileAccess.get_md5(path) if FileAccess.file_exists(path) else "missing"
	return result


func _json(value: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(value))


func _same(left: Variant, right: Variant) -> bool:
	return LegacyStore.json_values_equal(_json(left), _json(right))


func _clear_dir(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var dir: DirAccess = DirAccess.open(path)
	for name: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(name))
	for name: String in dir.get_directories():
		_clear_dir(path.path_join(name))
		DirAccess.remove_absolute(path.path_join(name))


func _saves(name: String) -> RefCounted:
	var root: String = FIXTURE.path_join(name)
	_clear_dir(root)
	return SaveCoordinator.new(root)


func _new_run(seed_text: String, saves: RefCounted = null) -> RefCounted:
	var run: RefCounted = Run.new(_registry, saves)
	run.start_new(seed_text)
	return run


## Walks the bot until `stop` returns true (checked after every action) or the climb ends.
func _drive(run: RefCounted, stop: Callable, limit: int = 20000) -> bool:
	for index: int in limit:
		if stop.call():
			return true
		match run.mode():
			"home":
				run.climb_from_home()
			"combat":
				Bot.combat_step(run)
			"floor":
				if not Bot.floor_step(run):
					return false
			_:
				return stop.call()
		if not run.last_end.is_empty():
			return stop.call()
	return false


## Fights to the end with the bot policy (keeps the fight open at ENDED).
func _fight_until_ended(run: RefCounted) -> void:
	for index: int in 500:
		if run.fight == null or run.fight.controller.state == S.ENDED:
			return
		Bot.combat_step(run)


func _pick_up_blade(run: RefCounted, instance_id: String) -> bool:
	for y: int in 9:
		for x: int in 8:
			if run.tower.pick_up_item(instance_id, "rusted_blade", Vector2i(x, y)):
				return true
	return false


func _neighbour(run: RefCounted, target: Vector2i) -> Vector2i:
	for dir: Vector2i in Run.DIR_VECTORS:
		var cell: Vector2i = target + dir
		if run.is_walkable(cell) and cell != run.floor.get("slope", Vector2i(-1, -1)):
			return cell
	return Vector2i(-1, -1)


## Puts the player next to `target` and steps onto it. Clears insects so they do not interfere.
func _step_onto(run: RefCounted, target: Vector2i, keep_enemies: bool = false) -> Dictionary:
	if not keep_enemies:
		run.runtime["enemies"] = run.runtime["enemies"].filter(func(e: Dictionary) -> bool: return e["cell"] == target)
	var from: Vector2i = _neighbour(run, target)
	run._place_player(from)
	return run.move(Run.DIR_VECTORS.find(target - from))


# --- Generation over the seed set ----------------------------------------------------------------

func _test_generation() -> void:
	var floors_valid: int = 0
	var retries: int = 0
	var deterministic: bool = true
	var counts: Dictionary = {"hazards": {}, "events": {}, "secrets": 0, "enemies": {}}
	var differs_after_shuffle: int = 0
	for seed_text: String in SEEDS:
		var state: RefCounted = Tower.new_run(seed_text)
		var shuffled: RefCounted = Tower.new_run(seed_text)
		shuffled.shuffle()
		for index: int in range(1, 11):
			var layout_seed: String = state.floors[index - 1]["layout_seed"]
			var floor: Dictionary = Gen.generate(index, layout_seed)
			var errors: PackedStringArray = Validator.validate(floor)
			if errors.is_empty():
				floors_valid += 1
			else:
				print("seed %s floor %d: %s" % [seed_text, index, "; ".join(errors)])
			retries += int(floor["attempt"])
			if var_to_str(floor) != var_to_str(Gen.generate(index, layout_seed)):
				deterministic = false
			if var_to_str(floor["rows"]) != var_to_str(Gen.generate(index, shuffled.floors[index - 1]["layout_seed"])["rows"]):
				differs_after_shuffle += 1
			_check("floor %d bounds (seed %s)" % [index, seed_text], floor["width"] <= Gen.BOUNDS["max_width"] and floor["height"] <= Gen.BOUNDS["max_height"] and floor["rooms"].size() >= Gen.BOUNDS["min_rooms"] and floor["rooms"].size() <= Gen.BOUNDS["max_rooms"] and floor["enemies"].size() <= Gen.BOUNDS["max_enemies"] and floor["hazards"].size() <= Gen.BOUNDS["max_hazards"] and floor["events"].size() <= Gen.BOUNDS["max_events"] and floor["secrets"].size() <= Gen.BOUNDS["max_secrets"])
			if index == Tower.BOSS_FLOOR:
				_check("floor 10 has the boss and its teleporter, no stairs (seed %s)" % seed_text, not floor["boss"].is_empty() and floor["teleporter"] == floor["boss"]["cell"] and floor["slope"] == Vector2i(-1, -1))
			else:
				_check("floor %d has lever and slope, no boss (seed %s)" % [index, seed_text], floor["boss"].is_empty() and floor["lever"] != Vector2i(-1, -1) and floor["slope"] != Vector2i(-1, -1))
			for hazard: Dictionary in floor["hazards"]:
				counts["hazards"][hazard["kind"]] = int(counts["hazards"].get(hazard["kind"], 0)) + 1
			for event: Dictionary in floor["events"]:
				counts["events"][event["kind"]] = int(counts["events"].get(event["kind"], 0)) + 1
			counts["secrets"] += floor["secrets"].size()
			for enemy: Dictionary in floor["enemies"]:
				counts["enemies"][enemy["type"]] = int(counts["enemies"].get(enemy["type"], 0)) + 1
				_check("enemy type allowed on floor %d" % index, Insects.types_for_floor(index).has(enemy["type"]))
	_check("all 200 floors of the seed set validate", floors_valid == SEEDS.size() * 10)
	_check("generation is deterministic per (floor, layout seed)", deterministic)
	_check("a shuffle changes most layouts", differs_after_shuffle >= SEEDS.size() * 10 * 9 / 10)
	_check("only the counted hazard kinds appear", Gen.HAZARD_KINDS.size() == 2 and counts["hazards"].keys().all(func(k: String) -> bool: return Gen.HAZARD_KINDS.has(k)))
	_check("only the counted event kinds appear", Gen.EVENT_KINDS.size() == 3 and counts["events"].keys().all(func(k: String) -> bool: return Gen.EVENT_KINDS.has(k)))
	_check("one secret kind", Gen.SECRET_KINDS == ["cracked_wall"])
	print("D05 seed set: %d floors valid, %d generator retries, hazards %s, events %s, secrets %d, insects %s, %d/200 layouts change on shuffle" % [floors_valid, retries, counts["hazards"], counts["events"], counts["secrets"], counts["enemies"], differs_after_shuffle])


# --- Bot: every seed completable from the starter kit -------------------------------------------

func _test_bot_climbs() -> void:
	var completed: int = 0
	var lowest: int = 999
	var started: int = Time.get_ticks_msec()
	for seed_text: String in SEEDS:
		var run: RefCounted = _new_run(seed_text)
		run.allow_pickups = false
		var report: Dictionary = Bot.climb(run)
		if report["ok"] and run.tower.boss_defeated and run.tower.checkpoint_floor == 10:
			completed += 1
		else:
			print("seed %s: %s" % [seed_text, report])
		lowest = mini(lowest, int(report["min_hp"]))
		_check("only starter-kit items were held (seed %s)" % seed_text, run.tower.consumables.to_dict()["slots"].all(func(s: Variant) -> bool: return s == null or String(s["origin"]["run_id"]) == "starter"))
		print("  seed %s: ok=%s fights=%d steps=%d min_hp=%d hp_after_floors=%s" % [seed_text, report["ok"], report["fights"], report["steps"], report["min_hp"], report["hp_by_floor"]])
	_check("bot completes all 10 floors + boss + teleporter on every seed", completed == SEEDS.size())
	print("D05 bot: %d/%d seeds complete from the starter kit, lowest HP %d, %d ms" % [completed, SEEDS.size(), lowest, Time.get_ticks_msec() - started])


# --- Spawn / reveal / exit invariants -------------------------------------------------------------

func _test_floor_entry_invariants() -> void:
	for seed_text: String in ["1001", "1007", "1013"]:
		var run: RefCounted = _new_run(seed_text)
		_check("new climb starts at home base", run.mode() == "home" and run.tower.hp == run.tower.max_hp and run.tower.max_hp == 72)
		run.climb_from_home()
		for index: int in range(1, 11):
			if index > 1:
				run.debug_jump(index)
			var start: Vector2i = run.floor["start"]
			_check("arrive on the start cell (floor %d)" % index, run.player_cell() == start and run.floor_index() == index)
			_check("only the start area is revealed on arrival (floor %d)" % index, run.revealed_areas() == [Gen.area_of(run.floor, start)])
			var safe: bool = true
			for enemy: Dictionary in run.runtime["enemies"]:
				if enemy["id"] != Insects.BOSS_ENCOUNTER_ID and absi(enemy["cell"].x - start.x) + absi(enemy["cell"].y - start.y) < 4:
					safe = false
			_check("no insect within 4 steps of the arrival cell (floor %d)" % index, safe)
			_check("arrival is a room_entry autosave (floor %d)" % index, run.last_snapshot.get("trigger") == "room_entry")


func _test_reveal_tracks_visits() -> void:
	for seed_text: String in ["1002", "1011"]:
		var run: RefCounted = _new_run(seed_text)
		run.climb_from_home()
		var floor_seen: int = 1
		var visited: Dictionary = {Gen.area_of(run.floor, run.player_cell()): true}
		var ok: bool = true
		var hidden_ok: bool = true
		_drive(run, func() -> bool:
			if run.mode() != "floor" and run.mode() != "combat":
				return true
			if run.floor_index() != floor_seen:
				floor_seen = run.floor_index()
				visited = {}
			visited[Gen.area_of(run.floor, run.player_cell())] = true
			var revealed: Array = run.revealed_areas()
			for area: String in revealed:
				if not visited.has(area):
					ok = false
			for area: String in visited:
				if not revealed.has(area):
					ok = false
			for enemy: Dictionary in run.runtime["enemies"]:
				if not run.is_revealed(enemy["cell"]) and revealed.has(Gen.area_of(run.floor, enemy["cell"])):
					hidden_ok = false
			return floor_seen >= 4)
		_check("revealed areas == areas the player entered (seed %s)" % seed_text, ok)
		_check("is_revealed follows the revealed areas (seed %s)" % seed_text, hidden_ok)


func _test_map_fragment_and_secret() -> void:
	var fragment_checked: bool = false
	var secret_checked: bool = false
	for seed_text: String in SEEDS:
		var state: RefCounted = Tower.new_run(seed_text)
		for index: int in range(1, 10):
			var floor: Dictionary = Gen.generate(index, state.floors[index - 1]["layout_seed"])
			if not fragment_checked:
				for event: Dictionary in floor["events"]:
					if event["kind"] == "map_fragment":
						var run: RefCounted = _new_run(seed_text)
						run.climb_from_home()
						run.debug_jump(index)
						_step_onto(run, event["cell"])
						var next: Dictionary = Gen.generate(index + 1, run.tower.floors[index]["layout_seed"])
						_check("map fragment reveals every area of the next floor", _same(run.revealed_areas(index + 1), next["area_ids"]))
						_check("map fragment never reveals secret alcoves", not run.revealed_areas(index + 1).any(func(a: String) -> bool: return a.begins_with("x")))
						run.runtime["lever_pulled"] = true
						_step_onto(run, run.floor["slope"])
						_check("the revealed next floor is the same layout", run.floor_index() == index + 1 and _same(run.floor["area_ids"], next["area_ids"]) and run.revealed_areas().size() == next["area_ids"].size())
						var before_epoch: int = run.tower.shuffle_epoch
						run.quit()
						_check("a shuffle drops the fragment's reveal", run.tower.shuffle_epoch == before_epoch + 1 and run.revealed_areas(index + 1).is_empty())
						fragment_checked = true
						break
			if not secret_checked and not floor["secrets"].is_empty():
				var secret: Dictionary = floor["secrets"][0]
				var run: RefCounted = _new_run(seed_text)
				run.climb_from_home()
				run.debug_jump(index)
				run.runtime["enemies"] = []
				_check("cracked wall is not walkable before searching", not run.is_walkable(secret["wall"]))
				_check("alcove hidden before searching", not run.revealed_areas().has(secret["id"]) and not run.is_revealed(secret["alcove"]))
				_check("alcove is not in the area list (a map fragment cannot show it)", not floor["area_ids"].has(secret["id"]))
				run._place_player(_neighbour(run, secret["wall"]))
				_check("search opens the wall", run.search()["detail"] == "secret" and run.is_walkable(secret["wall"]) and run.revealed_areas().has(secret["id"]))
				run.tower.consumables.use(0) if run.tower.consumables.slots[0] != null else null
				_step_onto(run, secret["wall"])
				var result: Dictionary = run.move(Run.DIR_VECTORS.find(secret["alcove"] - secret["wall"]))
				_check("walk into the alcove", result["ok"] and run.player_cell() == secret["alcove"])
				var found: bool = false
				for slot: Variant in run.tower.consumables.to_dict()["slots"]:
					if slot != null and slot["item_id"] == "ember_flask":
						found = true
				_check("hidden chest gives an Ember Flask marked as a run pickup", found and run.runtime["looted"].has(secret["id"]))
				secret_checked = true
		if fragment_checked and secret_checked:
			break
	_check("seed set contains a map fragment and a secret", fragment_checked and secret_checked)


func _test_exits() -> void:
	var run: RefCounted = _new_run("1004")
	run.climb_from_home()
	run.runtime["enemies"] = []
	var slope: Vector2i = run.floor["slope"]
	run._place_player(_neighbour(run, slope))
	var blocked: Dictionary = run.move(Run.DIR_VECTORS.find(slope - run.player_cell()))
	_check("slope blocks until the lever is pulled", not blocked["ok"] and run.floor_index() == 1 and blocked["message"].contains("lever"))
	_step_onto(run, run.floor["lever"])
	_check("stepping on the lever pulls it", run.lever_pulled())
	run.tower.hp = 30
	_step_onto(run, slope)
	_check("stairs lead to floor 2 with a 35% heal", run.floor_index() == 2 and run.tower.hp == 30 + int(round(72 * Run.STAIRS_HEAL_FRACTION)) and Run.STAIRS_HEAL_FRACTION == 0.35)
	run.debug_jump(9)
	run.runtime["enemies"] = []
	run.tower.hp = 10
	run.runtime["lever_pulled"] = true
	_step_onto(run, run.floor["slope"])
	_check("floor 9 stairs reach the floor-10 landing at full HP", run.floor_index() == 10 and run.tower.hp == run.tower.max_hp)
	_check("no slope or lever on floor 10", run.floor["slope"] == Vector2i(-1, -1) and run.floor["lever"] == Vector2i(-1, -1))
	_check("teleporter closed before the boss falls", not run.teleporter_open())


# --- Insects -------------------------------------------------------------------------------------

func _test_insect_states() -> void:
	var open: Callable = func(cell: Vector2i) -> bool: return cell.x >= 0 and cell.y >= 0 and cell.x < 20 and cell.y < 20
	var spawn: Dictionary = {"id": "e0", "type": "mana_mite", "cell": Vector2i(5, 5), "patrol": [Vector2i(5, 5), Vector2i(9, 5)], "carries": false}
	var mite: Dictionary = Insects.spawn_runtime(spawn)
	_check("mites start patrolling", mite["state"] == Insects.PATROL)
	Insects.act(mite, spawn, Vector2i(19, 19), 1, open, {mite["cell"]: true})
	_check("patrol walks toward the next patrol point", mite["state"] == Insects.PATROL and mite["cell"] == Vector2i(6, 5))
	Insects.act(mite, spawn, Vector2i(6, 8), 2, open, {mite["cell"]: true})
	_check("player within sense -> chase", mite["state"] == Insects.CHASE and mite["cell"] == Vector2i(6, 6))
	var contact: bool = Insects.act(mite, spawn, Vector2i(6, 7), 3, open, {mite["cell"]: true})
	_check("chasing into the player is contact", contact and mite["cell"] == Vector2i(6, 6))
	Insects.act(mite, spawn, Vector2i(18, 18), 4, open, {mite["cell"]: true})
	_check("player far away -> return", mite["state"] == Insects.RETURN)
	for step: int in range(5, 12):
		Insects.act(mite, spawn, Vector2i(18, 18), step, open, {mite["cell"]: true})
	_check("returned home -> back to patrol", mite["state"] == Insects.PATROL)
	mite["cell"] = Vector2i(5, 5)
	mite["state"] = Insects.RETURN
	mite["cooldown"] = Insects.FLEE_COOLDOWN
	var chased_early: bool = false
	for step: int in range(1, Insects.FLEE_COOLDOWN):
		Insects.act(mite, spawn, Vector2i(5, 6), step, open, {mite["cell"]: true})
		chased_early = chased_early or mite["state"] == Insects.CHASE
	_check("after a flee the insect ignores the player while cooling down", not chased_early)
	Insects.act(mite, spawn, mite["cell"] + Vector2i(0, 2), 10, open, {mite["cell"]: true})
	_check("cooldown ends -> it can chase again", mite["state"] == Insects.CHASE)
	var bspawn: Dictionary = {"id": "e1", "type": "shell_beetle", "cell": Vector2i(5, 5), "patrol": [Vector2i(5, 5)], "carries": false}
	var beetle: Dictionary = Insects.spawn_runtime(bspawn)
	_check("beetles start idle", beetle["state"] == Insects.IDLE)
	Insects.act(beetle, bspawn, Vector2i(5, 7), 1, open, {beetle["cell"]: true})
	_check("beetle wakes but moves only every 2nd step", beetle["state"] == Insects.CHASE and beetle["cell"] == Vector2i(5, 5))
	Insects.act(beetle, bspawn, Vector2i(5, 7), 2, open, {beetle["cell"]: true})
	_check("beetle moves on the even step", beetle["cell"] == Vector2i(5, 6))
	var mspawn: Dictionary = {"id": "boss", "type": Insects.BOSS_TYPE, "cell": Vector2i(5, 5), "patrol": [Vector2i(5, 5)], "carries": false}
	var matron: Dictionary = Insects.spawn_runtime(mspawn)
	for step: int in range(1, 6):
		Insects.act(matron, mspawn, Vector2i(5, 6), step, open, {matron["cell"]: true})
	_check("the boss never leaves her cell", matron["cell"] == Vector2i(5, 5))
	var blocked: Dictionary = {Vector2i(6, 5): true}
	var other: Dictionary = Insects.spawn_runtime(spawn)
	Insects.act(other, spawn, Vector2i(19, 19), 1, func(c: Vector2i) -> bool: return open.call(c) and c.y == 5, {other["cell"]: true, Vector2i(6, 5): true})
	_check("insects never step onto another insect", other["cell"] == Vector2i(5, 5) and blocked.size() == 1)
	_check("only idle/patrol/chase/return exist", Insects.STATES == [Insects.IDLE, Insects.PATROL, Insects.CHASE, Insects.RETURN])
	_check("three insect types + boss", Insects.TYPES.size() == 4)


func _test_flee_rules() -> void:
	var fled: bool = false
	for seed_text: String in ["1001", "1002", "1003", "1004", "1005", "1006"]:
		var run: RefCounted = _new_run(seed_text)
		run.climb_from_home()
		var enemy: Dictionary = run.runtime["enemies"][0]
		var id: String = enemy["id"]
		_step_onto(run, enemy["cell"])
		_check("contact starts a fight (seed %s)" % seed_text, run.mode() == "combat" and run.fight.encounter_id == id)
		_check("flee is allowed against normal insects", run.fight.controller.action_info(&"flee")["enabled"])
		for attempt: int in 8:
			if run.fight.controller.state != S.CHOOSE_ACTION:
				break
			run.combat_input("select_action", "flee")
			run.fight.controller.settle_all()
		if run.fight.controller.state == S.ENDED and String(run.fight.session.outcome) == "fled":
			run.finish_fight()
			var after: Dictionary = run.runtime["enemies"].filter(func(e: Dictionary) -> bool: return e["id"] == id)[0]
			_check("fled insect stays on the floor, returning with a cooldown", after["state"] == Insects.RETURN and int(after["cooldown"]) == Insects.FLEE_COOLDOWN)
			_check("fled encounter is not cleared", not run.tower.floors[0]["cleared_encounters"].has(id))
			_check("a room_entry autosave follows the fight", run.last_snapshot["trigger"] == "room_entry" and run.last_snapshot["combat"] == null)
			fled = true
			break
	_check("a flee succeeded within the sample", fled)
	var boss_run: RefCounted = _new_run("1001")
	boss_run.climb_from_home()
	boss_run.debug_jump_boss()
	boss_run.move(Run.DIR_VECTORS.find(boss_run.floor["boss"]["cell"] - boss_run.player_cell()))
	_check("stepping into the boss starts the boss fight", boss_run.mode() == "combat" and boss_run.fight.boss)
	var info: Dictionary = boss_run.fight.controller.action_info(&"flee")
	_check("flee is disabled against the boss", not info["enabled"])
	boss_run.combat_input("select_action", "flee")
	_check("selecting flee on the boss does nothing", boss_run.fight.controller.state == S.CHOOSE_ACTION and boss_run.fight.inputs.is_empty())


# --- Boss -> teleporter -------------------------------------------------------------------------

func _test_boss_teleporter() -> void:
	var saves: RefCounted = _saves("boss")
	var run: RefCounted = _new_run("1005", saves)
	run.climb_from_home()
	run.debug_jump_boss()
	var boss_cell: Vector2i = run.floor["boss"]["cell"]
	run.move(Run.DIR_VECTORS.find(boss_cell - run.player_cell()))
	_fight_until_ended(run)
	_check("starter kit beats the boss from full HP", run.fight != null and String(run.fight.session.outcome) == "victory")
	run.finish_fight()
	_check("boss defeated opens the teleporter on her cell", run.tower.boss_defeated and run.teleporter_open() and run.floor["teleporter"] == boss_cell)
	_check("boss encounter recorded as cleared", run.tower.floors[9]["cleared_encounters"].has(Insects.BOSS_ENCOUNTER_ID))
	var seeds_before: Array = run.tower.floors.map(func(f: Dictionary) -> String: return f["layout_seed"])
	run.move(Run.DIR_VECTORS.find(boss_cell - run.player_cell()))
	_check("stepping into the portal reaches the teleporter", run.mode() == "teleporter" and run.tower.checkpoint_floor == 10)
	var choice: Dictionary = saves.tower_launch_choice()
	_check("teleporter checkpoint is committed to tower.json", choice["action"] == "continue" and choice["state"].checkpoint_floor == 10 and choice["state"].location["room_id"] == Tower.TELEPORTER_ROOM)
	run.quit()
	var seeds_after: Array = run.tower.floors.map(func(f: Dictionary) -> String: return f["layout_seed"])
	_check("with checkpoint 10 no floor reshuffles", _same(seeds_before, seeds_after) and run.mode() == "teleporter")
	_check("quit at the teleporter commits", saves.tower_launch_choice()["action"] == "continue")


# --- Crash restore ---------------------------------------------------------------------------------

func _test_crash_restore_mid_fight() -> void:
	var saves: RefCounted = _saves("crash_fight")
	var run: RefCounted = _new_run("1003", saves)
	var reached: bool = _drive(run, func() -> bool:
		return run.fight != null and run.fight.inputs.size() >= 4 and run.fight.controller.state == S.CHOOSE_ACTION)
	_check("bot reaches a fight with 4+ inputs", reached)
	if not reached:
		return
	_check("last autosave is a combat_turn point", run.last_snapshot["trigger"] == "combat_turn")
	_check("the autosave equals the live state at the turn boundary", _same(run.last_snapshot, run.snapshot().merged({"trigger": "combat_turn"})))
	var expected: Dictionary = _json(run.snapshot())
	var fingerprint: String = var_to_str(run.fight.fingerprint())
	run.saves = null
	var choice: Dictionary = saves.tower_launch_choice()
	_check("after a crash the launch offers Resume interrupted run", choice["action"] == "resume_interrupted" and choice["combat"] != null and choice["floor"] != null)
	var restored: RefCounted = Run.new(_registry, saves)
	var result: Dictionary = restored.load_choice(choice)
	_check("resume loads", result["ok"])
	_check("restored state is exact (tower, floor runtime, fight journal)", _same(restored.snapshot(), expected))
	_check("restored fight matches (HP, hand, wheel, intents)", restored.fight != null and var_to_str(restored.fight.fingerprint()) == fingerprint)
	restored.saves = null
	for index: int in 400:
		if run.mode() != "combat" and restored.mode() != "combat":
			break
		if run.mode() == "combat":
			Bot.combat_step(run)
		if restored.mode() == "combat":
			Bot.combat_step(restored)
	_check("original and restored finish the fight identically", _same(run.snapshot(), restored.snapshot()))


func _test_crash_restore_room_entry() -> void:
	var saves: RefCounted = _saves("crash_room")
	var run: RefCounted = _new_run("1008", saves)
	var last_sequence: int = run.sequence
	var reached: bool = _drive(run, func() -> bool:
		var fresh: bool = run.sequence != last_sequence
		last_sequence = run.sequence
		return fresh and run.fight == null and run.mode() == "floor" and run.floor_index() >= 3 and run.last_snapshot["trigger"] == "room_entry" and int(run.runtime["step"]) > 0 and _same(run.last_snapshot, run.snapshot().merged({"trigger": "room_entry"})))
	_check("bot reaches a room-entry autosave on floor 3+", reached)
	if not reached:
		return
	var expected: Dictionary = _json(run.snapshot())
	run.saves = null
	var choice: Dictionary = saves.tower_launch_choice()
	_check("room-entry crash offers resume (no fight)", choice["action"] == "resume_interrupted" and choice["combat"] == null)
	var restored: RefCounted = Run.new(_registry, saves)
	restored.load_choice(choice)
	_check("room-entry restore is exact (cell, HP, insects, lever, reveals)", _same(restored.snapshot(), expected))
	restored.saves = null
	var a: Dictionary = {"done": false}
	_drive(run, func() -> bool: return run.mode() != "floor" and run.mode() != "combat" or run.floor_index() >= 6)
	_drive(restored, func() -> bool: return restored.mode() != "floor" and restored.mode() != "combat" or restored.floor_index() >= 6)
	_check("restored run continues identically to the original", _same(run.snapshot(), restored.snapshot()) and not a["done"])


# --- Quit / death / abandon -------------------------------------------------------------------------

func _test_quit_rules() -> void:
	var saves: RefCounted = _saves("quit")
	var run: RefCounted = _new_run("1010", saves)
	run.climb_from_home()
	run.tower.consumables.use(0)
	_check("a run pickup lands in the strip", run._give_consumable("minor_tonic", "%s_1_test" % run.tower.current_run_id()))
	_check("equipment pickup placed", _pick_up_blade(run, "pick_1"))
	var items_before: Dictionary = {"grid": run.tower.inventory.to_dict(), "strip": run.tower.consumables.to_dict()}
	var seeds_before: Array = run.tower.floors.map(func(f: Dictionary) -> String: return f["layout_seed"])
	run.tower.hp = 20
	var commit: int = run.tower.commit
	run.quit()
	_check("quit keeps every item (pickups too, no wear)", _same(items_before, {"grid": run.tower.inventory.to_dict(), "strip": run.tower.consumables.to_dict()}))
	var seeds_after: Array = run.tower.floors.map(func(f: Dictionary) -> String: return f["layout_seed"])
	var changed: int = 0
	for index: int in 10:
		if seeds_before[index] != seeds_after[index]:
			changed += 1
	_check("quit reshuffles all 10 floors above checkpoint 0", changed == 10)
	_check("quit: full HP, home base, reveals cleared", run.tower.hp == run.tower.max_hp and run.mode() == "home" and run.tower.floors.all(func(f: Dictionary) -> bool: return f["revealed_rooms"].is_empty()))
	var choice: Dictionary = saves.tower_launch_choice()
	_check("quit commits tower.json; the old recovery is not offered", choice["action"] == "continue" and choice["state"].commit == commit + 1 and _same(choice["state"].to_dict(), run.tower.to_dict()))


func _test_death_and_abandon_rules() -> void:
	for reason: String in ["death", "abandon"]:
		var saves: RefCounted = _saves(reason)
		var run: RefCounted = _new_run("1012", saves)
		run.climb_from_home()
		run.tower.consumables.use(0)
		run._give_consumable("minor_tonic", "%s_1_kept" % run.tower.current_run_id())
		run.quit()
		run.climb_from_home()
		run.tower.consumables.use(1)
		run._give_consumable("minor_tonic", "%s_1_lost" % run.tower.current_run_id())
		_check("equipment pickup placed", _pick_up_blade(run, "pick_lost"))
		var starter_ids: Array = []
		var max_by_id: Dictionary = {}
		for placement: Dictionary in run.tower.inventory.to_dict()["grid"]:
			if String(placement["origin"]["run_id"]) == "starter":
				starter_ids.append(placement["instance_id"])
				max_by_id[placement["instance_id"]] = int(placement["max_durability"])
		var commit: int = run.tower.commit
		if reason == "death":
			var spikes: Dictionary = {}
			for index: int in range(1, 10):
				run.debug_jump(index)
				for hazard: Dictionary in run.floor["hazards"]:
					if hazard["kind"] == "spikes":
						spikes = hazard
				if not spikes.is_empty():
					break
			run.tower.hp = 1
			var result: Dictionary = _step_onto(run, spikes["cell"])
			_check("spikes at 1 HP kill", result["detail"] == "death")
			_check("death is written to tower.json at once", saves.tower_launch_choice()["action"] == "continue" and saves.tower_launch_choice()["state"].commit == run.tower.commit)
		else:
			run.abandon()
		_check("%s commits once" % reason, run.tower.commit == commit + 1)
		var strip_ids: Array = []
		for slot: Variant in run.tower.consumables.to_dict()["slots"]:
			if slot != null:
				strip_ids.append(slot["instance_id"])
		var grid: Array = run.tower.inventory.to_dict()["grid"]
		_check("%s drops this climb's pickups" % reason, not strip_ids.any(func(i: String) -> bool: return i.ends_with("_lost")) and not grid.any(func(p: Dictionary) -> bool: return p["instance_id"] == "pick_lost"))
		_check("%s keeps items from earlier climbs" % reason, strip_ids.any(func(i: String) -> bool: return i.ends_with("_kept")))
		var worn: bool = true
		for placement: Dictionary in grid:
			if max_by_id.has(placement["instance_id"]) and int(placement["durability"]) != maxi(0, int(max_by_id[placement["instance_id"]]) - ceili(float(max_by_id[placement["instance_id"]]) * 0.5)):
				worn = false
		_check("%s applies the durability penalty to kept gear" % reason, worn and grid.size() == starter_ids.size())
		_check("%s: home base, full HP, reshuffled" % reason, run.mode() == "home" and run.tower.hp == run.tower.max_hp and run.tower.shuffle_epoch == 2)
		_check("%s: the stale recovery is never offered" % reason, saves.tower_launch_choice()["action"] == "continue")


func _test_bad_snapshots() -> void:
	var run: RefCounted = _new_run("1001")
	run.climb_from_home()
	var enemy: Dictionary = run.runtime["enemies"][0]
	_step_onto(run, enemy["cell"])
	run.combat_input("select_action", "strike")
	run.fight.controller.settle_all()
	var names: Array = run.cards.map(func(c: CardData) -> String: return String(c.id))
	var sorted_names: Array = names.duplicate()
	sorted_names.sort()
	_check("fight deck order is alphabetical (same in every launch, so replays match)", names == sorted_names)
	var exported: Dictionary = _json(run.fight.export())
	_check("fight export validates", Fight.validate(exported).is_empty())
	var tampered: Dictionary = exported.duplicate(true)
	tampered["log_hash"] = "0"
	_check("a tampered fight journal is rejected, not half-loaded", not Fight.restore(tampered, _registry, run.loadout, run.cards)["ok"])
	var bad_input: Dictionary = exported.duplicate(true)
	bad_input["inputs"] = [["explode", 0]]
	_check("unknown journal inputs are rejected", not Fight.validate(bad_input).is_empty())
	var other: Dictionary = Gen.generate(2, run.tower.floors[1]["layout_seed"])
	_check("floor runtime from another floor is rejected", not Run.validate_floor_runtime(Run.runtime_to_dict(run.runtime), other).is_empty())
	var record: Dictionary = _json(Recovery.make("s", 1, "room_entry", run.tower, null, Run.runtime_to_dict(run.runtime)))
	_check("recovery with a floor object validates", Recovery.validate(record).is_empty())
	record["floor"] = "not a dict"
	_check("recovery floor field must be an object or null", not Recovery.validate(record).is_empty())


# --- View ---------------------------------------------------------------------------------------

func _buttons(node: Node, into: Array) -> Array:
	if node is Button and node.is_visible_in_tree():
		into.append(node)
	for child: Node in node.get_children():
		_buttons(child, into)
	return into


func _button(view: Node, text_value: String) -> Button:
	for button: Button in _buttons(view, []):
		if button.text == text_value:
			return button
	return null


func _no_save_buttons(view: Node) -> bool:
	for button: Button in _buttons(view, []):
		if button.text.to_lower().contains("save"):
			return false
	return true


func _test_view() -> void:
	var root: String = FIXTURE.path_join("view")
	_clear_dir(root)
	var view: Control = ViewScene.instantiate()
	view.save_root = root
	get_root().add_child(view)
	await process_frame
	_check("first launch offers a new climb", _button(view, "Start new climb") != null and _no_save_buttons(view))
	_button(view, "Start new climb").pressed.emit()
	await process_frame
	_check("new climb shows the home base", view.run != null and view.run.mode() == "home" and _no_save_buttons(view))
	view.run.climb_from_home()
	view.run.debug_jump_boss()
	var expected: Dictionary = _json(view.run.snapshot())
	await process_frame
	_check("no button anywhere is labelled Save", _no_save_buttons(view))
	view._on_simulate_crash()
	await process_frame
	_check("simulated crash -> Resume interrupted run screen", view._launch_title.text == "Resume interrupted run" and _button(view, "Resume interrupted run") != null and _no_save_buttons(view))
	_button(view, "Resume interrupted run").pressed.emit()
	await process_frame
	_check("resume from the view restores exactly", view.run != null and _same(view.run.snapshot(), expected))
	view.run.move(Run.DIR_VECTORS.find(view.run.floor["boss"]["cell"] - view.run.player_cell()))
	await process_frame
	_check("boss contact opens the combat overlay and hides the map", view._combat_panel != null and not view._game.visible)
	await process_frame
	var flee: Button = null
	for button: Button in _buttons(view, []):
		if button.text.contains("Flee"):
			flee = button
	_check("the overlay's Flee button is disabled for the boss", flee != null and flee.disabled)
	view._on_simulate_crash()
	var path: String = root.path_join("tower_recovery.json")
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string("{ not json")
	file.close()
	view.show_launch()
	await process_frame
	_check("unreadable recovery -> recovery screen, nothing deleted", view.launch_choice["action"] == "recovery_screen" and _button(view, "Restore last checkpoint") != null and FileAccess.file_exists(path))
	_button(view, "Restore last checkpoint").pressed.emit()
	await process_frame
	_check("restore last checkpoint -> launch offers the committed climb", view.launch_choice["action"] == "continue" or view.launch_choice["action"] == "resume_interrupted")
	_check("recovery screen buttons are restore/new, not Save", _no_save_buttons(view))
	view.queue_free()
	await process_frame
