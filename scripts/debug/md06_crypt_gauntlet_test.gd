extends SceneTree
## D06 Crypt gauntlet tests: content matrix, bounded multi-path floors, hidden
## information, seed-set completion from an empty start, autosave/resume at room
## entry, reset rules and debug jumps. All saves use user://test_fixtures/d06;
## real saves are fingerprinted before and after and must be unchanged.

const Run = preload("res://scripts/crypt/crypt_gauntlet_run.gd")
const Auto = preload("res://scripts/crypt/crypt_autopilot.gd")
const Generator = preload("res://scripts/crypt/crypt_floor_generator.gd")
const Content = preload("res://scripts/crypt/crypt_gauntlet_content.gd")
const Coordinator = preload("res://scripts/state/save_coordinator.gd")
const Profile = preload("res://scripts/state/profile_state.gd")
const Crypt = preload("res://scripts/state/crypt_run_state.gd")
const FIXTURE_ROOT: String = "user://test_fixtures/d06"
const PROTECTED: PackedStringArray = ["user://run_save.json", "user://settings.cfg", "user://saves/profile.json", "user://saves/tower.json", "user://saves/crypt_run.json"]
## The documented seed set (docs/demo-plan/D06-CRYPT-GAUNTLET.md).
const SEED_SET: PackedStringArray = ["1", "7", "42", "1234", "2026", "31337", "65535", "99991", "123456", "424242", "777777", "987654321"]

var _checks: int = 0
var _failures: int = 0
var _registry: ContentRegistry = ContentRegistry.new()


func _initialize() -> void:
	var before: Dictionary = _protected_fingerprint()
	_registry.load_all()
	_wipe(FIXTURE_ROOT)
	_test_content_matrix()
	_test_generator()
	_test_hidden_information()
	_test_seed_set()
	_test_autosave_and_resume()
	_test_resume_equivalence()
	_test_corrupt_save()
	_test_reset_rules()
	_test_shop_closed()
	_test_no_flee_and_deck()
	_test_debug_jumps()
	_test_debug_scene_builds()
	_wipe(FIXTURE_ROOT)
	_check(_protected_fingerprint() == before, "real saves/settings untouched")
	print("D06 Crypt gauntlet: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _test_content_matrix() -> void:
	var counts: Dictionary = Content.matrix_counts()
	print("CONTENT_MATRIX %s" % JSON.stringify(counts))
	_check(counts["normal_enemy_types"] == 4, "4 normal enemy types")
	_check(counts["bosses"] == 1, "1 Crypt boss")
	_check(counts["events"] == 5, "5 events")
	_check(counts["mysteries"] == 5, "5 mysteries")
	_check(counts["shops"] == 1 and counts["shop_stock_variants"] == 0, "1 closed shop, no stock (D-091)")
	for enemy_id: String in Content.ENEMY_TYPES:
		var data: EnemyData = Content.enemy_data(enemy_id, 1)
		_check(data != null and not data.actions.is_empty() and data.tier != &"boss", "enemy %s builds" % enemy_id)
		_check(Content.ENEMIES[enemy_id]["name"].begins_with("Placeholder"), "enemy %s clearly placeholder" % enemy_id)
		_check(Content.enemy_data(enemy_id, 10).base_stats[&"max_hp"] > data.base_stats[&"max_hp"], "enemy %s scales with floor" % enemy_id)
	_check(Content.enemy_data(Content.BOSS_ID, 10).tier == &"boss", "boss has boss tier")
	for event_id: String in Content.event_ids():
		var event: Dictionary = Content.EVENTS[event_id]
		_check(event["name"].begins_with("Placeholder"), "event %s clearly placeholder" % event_id)
		var signatures: Dictionary = {}
		for choice: Dictionary in event["choices"]:
			signatures[JSON.stringify(choice["effects"])] = true
		_check(event["choices"].size() >= 2 and signatures.size() == event["choices"].size(), "event %s has materially different choices" % event_id)
	for mystery_id: String in Content.mystery_ids():
		var mystery: Dictionary = Content.MYSTERIES[mystery_id]
		_check(mystery["name"].begins_with("Placeholder"), "mystery %s clearly placeholder" % mystery_id)
		_check(mystery["choices"].size() >= 2 and mystery["choices"][0]["outcomes"].size() >= 2, "mystery %s has a hidden risky outcome" % mystery_id)
	_check(Content.SHOP["name"].begins_with("Placeholder") and Content.SHOP["text"].contains("Coming later"), "shop is a placeholder that says Coming later")


func _test_generator() -> void:
	var run_signatures: Dictionary = {}
	var seen_events: Dictionary = {}
	var seen_mysteries: Dictionary = {}
	var seen_enemies: Dictionary = {}
	var all_valid: bool = true
	var deterministic: bool = true
	var min_paths: int = 1000
	for seed_text: String in SEED_SET:
		var parts: PackedStringArray = []
		for floor_index: int in range(1, 11):
			var floor: Dictionary = Generator.generate(seed_text, floor_index)
			var errors: PackedStringArray = Generator.validate(floor)
			if not errors.is_empty():
				all_valid = false
				printerr("seed %s floor %d: %s" % [seed_text, floor_index, errors])
			if Generator.signature(Generator.generate(seed_text, floor_index)) != Generator.signature(floor):
				deterministic = false
			min_paths = mini(min_paths, Generator.path_count(floor))
			parts.append(Generator.signature(floor))
			for id: String in floor["rooms"]:
				var room: Dictionary = floor["rooms"][id]
				match room["kind"]:
					"event":
						seen_events[room["content"]] = true
					"mystery":
						seen_mysteries[room["content"]] = true
					"combat":
						for enemy_id: String in room["content"]:
							seen_enemies[enemy_id] = true
			_check(floor["rooms"][floor["terminal"]]["kind"] == ("boss" if floor_index == 10 else "fork"), "seed %s floor %d terminal kind" % [seed_text, floor_index])
		run_signatures["|".join(parts).md5_text()] = seed_text
	_check(all_valid, "every floor of every seed-set seed validates")
	_check(deterministic, "floors are a pure function of seed + floor")
	_check(run_signatures.size() == SEED_SET.size(), "every seed in the set yields a different gauntlet")
	_check(min_paths >= 3, "every floor has at least 3 entry-to-terminal paths (min %d)" % min_paths)
	_check(seen_events.size() == 5 and seen_mysteries.size() == 5 and seen_enemies.size() == 4, "seed set uses all 5 events, 5 mysteries, 4 enemy types")
	var floor_one: Dictionary = Generator.generate("1", 1)
	_check(floor_one.get("gate", "") == "f1_gate", "floor 1 starts at a three-mouth gate")
	for floor_index: int in range(1, 11):
		var counts: Dictionary = Generator.kind_counts(Generator.generate("42", floor_index))
		_check(counts.get("shop", 0) == (1 if [3, 6, 9].has(floor_index) else 0), "shop room only on floors 3, 6, 9 (floor %d)" % floor_index)
	var broken: Dictionary = Generator.generate("1", 2)
	broken["rooms"].erase(broken["terminal"])
	_check(not Generator.validate(broken).is_empty(), "validator rejects a floor without its terminal fork")


func _test_hidden_information() -> void:
	var run: RefCounted = Run.new(_registry)
	run.start_new("2026", Profile.new())
	var view: Dictionary = run.fork_view()
	_check(view["mouths"].size() == 3, "gate shows three mouths")
	var next_floor: Dictionary = run.floor_layout(1)
	var omen_truthful: bool = true
	var omen_ambiguous: bool = true
	for mouth: Dictionary in view["mouths"]:
		_check(mouth.keys().size() == 5 and not mouth.has("room_id") and not mouth.has("kind") and mouth["revealed_kind"] == "", "mouth %d shows only an omen" % mouth["index"])
		var kind: String = next_floor["rooms"][next_floor["entries"][mouth["index"]]]["kind"]
		omen_truthful = omen_truthful and mouth["possible_kinds"].has(kind)
		omen_ambiguous = omen_ambiguous and mouth["possible_kinds"].size() >= 2
	_check(omen_truthful, "omens are truthful (actual kind is among the possible kinds)")
	_check(omen_ambiguous, "omens are ambiguous (each fits two or more kinds)")
	for omen: String in Generator.OMENS:
		_check(Generator.OMENS[omen]["kinds"].size() >= 2, "omen %s never names a single kind" % omen)
	_check(run.exit_options().is_empty(), "no exits shown at a fork")
	run.choose_mouth(0)
	var guard: int = 0
	while run.phase != Run.PHASE_EXIT and guard < 50:
		guard += 1
		_step(run)
	var exits: Array[Dictionary] = run.exit_options()
	_check(not exits.is_empty(), "exits are listed after a room is resolved")
	for option: Dictionary in exits:
		_check(not option.has("content") and option.keys().size() == 5, "exit shows kind, not contents")
		if option["kind"] == "mystery":
			_check(option["label"] == "?", "mystery exits show ?")
	# Bell Rope: find a run where pulling reveals the fork and check it is accurate.
	var revealed_checked: bool = false
	for seed_number: int in range(1, 400):
		if revealed_checked:
			break
		var seed_text: String = str(seed_number)
		var floor: Dictionary = Generator.generate(seed_text, 1)
		for lane: int in 3:
			var entry: Dictionary = floor["rooms"][floor["entries"][lane]]
			if entry["kind"] != "mystery" or entry["content"] != "ph_mystery_bell_rope":
				continue
			if Run._mystery_outcome_for(seed_text, entry, 0)["effects"][0]["op"] != "reveal_fork":
				continue
			var bell: RefCounted = Run.new(_registry)
			bell.start_new(seed_text, Profile.new())
			bell.choose_mouth(lane)
			bell.choose_option(0)
			_check(bell.revealed_fork, "Bell Rope reveal sets the flag")
			var walk: int = 0
			while bell.phase != Run.PHASE_FORK and bell.outcome == "" and walk < 40:
				walk += 1
				_step(bell)
			var fork: Dictionary = bell.fork_view()
			var floor_two: Dictionary = bell.floor_layout(2)
			var accurate: bool = not fork.is_empty()
			for mouth: Dictionary in fork.get("mouths", []):
				accurate = accurate and mouth["revealed_kind"] == floor_two["rooms"][floor_two["entries"][mouth["index"]]]["kind"]
			_check(accurate, "Bell Rope reveals the true kinds behind this floor's mouths")
			var saved: RefCounted = Crypt.from_dict(bell.state.to_dict())
			saved.room_id = bell.state.room_id
			_check(bell.replay_route(saved)["revealed_fork"], "the reveal survives a resume (replayed from the route)")
			bell.choose_mouth(0)
			_check(bell.fork_view().is_empty() and not bell.revealed_fork, "the reveal clears on the next floor")
			revealed_checked = true
			break
	_check(revealed_checked, "found a Bell Rope reveal case")


func _test_seed_set() -> void:
	var total_wins: int = 0
	var total_runs: int = 0
	var all_seeds_completable: bool = true
	var routes_vary: bool = true
	print("SEED_TABLE seed | wins/5 | policies won | distinct routes | rooms (first) | fights (first) | hp left (first)")
	for seed_text: String in SEED_SET:
		var wins: int = 0
		var won: PackedStringArray = []
		var routes: Dictionary = {}
		var first: Dictionary = {}
		for policy_index: int in Auto.POLICIES.size():
			var policy: String = Auto.POLICIES[policy_index]
			var profile: RefCounted = Profile.new()
			var run: RefCounted = Run.new(_registry)
			run.start_new(seed_text, profile)
			_check(run.state.inventory.placements.is_empty() and run.state.consumables.instance_ids().is_empty(), "seed %s starts empty" % seed_text)
			var result: Dictionary = Auto.play_run(run, policy, seed_text.hash() + policy_index)
			total_runs += 1
			routes["|".join(result["rooms"])] = true
			if policy == "first":
				first = result
			if result["outcome"] == "victory":
				wins += 1
				won.append(policy)
				_check(result["floor"] == 10 and run.state.status == "ended", "victory only after the floor-10 boss")
			_check(profile.to_dict() == Profile.new().to_dict(), "run never grants profile rewards")
		total_wins += wins
		all_seeds_completable = all_seeds_completable and wins >= 1
		routes_vary = routes_vary and routes.size() >= 3
		print("SEED_TABLE %s | %d/5 | %s | %d | %d | %d | %d" % [seed_text, wins, ",".join(won), routes.size(), first["rooms"].size(), first["fights"], first["hp"]])
	print("SEED_TOTAL %d/%d auto-play wins" % [total_wins, total_runs])
	_check(all_seeds_completable, "every seed in the set is completable from an empty start")
	_check(routes_vary, "route policies take at least 3 different routes per seed")
	_check(total_wins * 10 >= total_runs * 7, "simple auto-play wins at least 70%% of runs (%d/%d)" % [total_wins, total_runs])


func _test_autosave_and_resume() -> void:
	var root: String = FIXTURE_ROOT.path_join("autosave")
	var saves: RefCounted = Coordinator.new(root)
	var run: RefCounted = Run.new(_registry, saves)
	run.start_new("1234", Profile.new())
	_check(_saved_room(saves) == "f1_gate", "autosave at the gate")
	var count: int = run.save_count
	run.choose_mouth(1)
	_check(run.save_count == count + 1 and _saved_room(saves) == run.state.room_id, "autosave on room entry")
	# Walk to an event or mystery, make the choice, then Save and quit.
	var guard: int = 0
	while run.phase != Run.PHASE_CHOICE and guard < 80:
		guard += 1
		_step(run)
	_check(run.phase == Run.PHASE_CHOICE, "reached a choice room")
	var entry_room: String = run.state.room_id
	var entry_route: int = run.state.route.size()
	var entry_hp: int = run.state.hp
	var entry_strip: Dictionary = run.state.consumables.to_dict()
	run.choose_option(0)
	_check(run.state.route.size() == entry_route + 1, "room choice recorded in the route")
	_check(run.save_and_quit(), "save and quit")
	var choice: Dictionary = saves.crypt_launch_choice()
	_check(choice["action"] == "continue", "launch offers continue")
	var resumed: RefCounted = Run.new(_registry, saves)
	_check(resumed.resume(choice["state"]), "resume succeeds")
	_check(resumed.state.room_id == entry_room and resumed.phase == Run.PHASE_CHOICE, "resume restarts the room at entry")
	_check(resumed.state.route.size() == entry_route and resumed.state.hp == entry_hp and resumed.state.consumables.to_dict() == entry_strip, "resume restores the room-entry snapshot")
	# Mid-combat Save and quit also restarts the fight at entry.
	guard = 0
	while not (resumed.phase == Run.PHASE_COMBAT and resumed.current_room()["kind"] == "combat") and resumed.outcome == "" and guard < 80:
		guard += 1
		_step(resumed)
	_check(resumed.phase == Run.PHASE_COMBAT, "reached a combat room")
	if resumed.phase == Run.PHASE_COMBAT:
		var fight_hp: int = resumed.state.hp
		var fight_room: String = resumed.state.room_id
		resumed.combat_controller.select_action(&"strike")
		resumed.combat_controller.settle_all()
		_check(resumed.save_and_quit(), "save and quit mid-fight")
		var again: RefCounted = Run.new(_registry, saves)
		_check(again.resume(saves.crypt_launch_choice()["state"]), "resume mid-fight save")
		_check(again.state.room_id == fight_room and again.phase == Run.PHASE_COMBAT and again.state.hp == fight_hp and again.combat.queue.round_number == 1, "fight restarts at room entry")
	# One run at a time: a new run replaces the save.
	var other: RefCounted = Run.new(_registry, saves)
	other.start_new("5", Profile.new())
	_check(saves.crypt_launch_choice()["state"].run_seed == "5", "starting a new run replaces the single Crypt save")


## A run reloaded from disk at every room entry plays out exactly like one that never stopped.
func _test_resume_equivalence() -> void:
	var straight: RefCounted = Run.new(_registry)
	straight.start_new("424242", Profile.new())
	var straight_result: Dictionary = Auto.play_run(straight, "first")
	var saves: RefCounted = Coordinator.new(FIXTURE_ROOT.path_join("equivalence"))
	var run: RefCounted = Run.new(_registry, saves)
	run.start_new("424242", Profile.new())
	var reloads: int = 0
	var guard: int = 0
	while run.outcome == "" and guard < 400:
		guard += 1
		var before_room: String = run.state.room_id
		var before_route: int = run.state.route.size()
		_step(run, "first")
		var entered: bool = run.state.room_id != before_room or (run.state.route.size() != before_route and run.phase == Run.PHASE_FORK)
		if entered and run.outcome == "" and run.state.room_id != before_room:
			var loaded: Dictionary = saves.crypt_launch_choice()
			var next: RefCounted = Run.new(_registry, saves)
			if loaded["action"] != "continue" or not next.resume(loaded["state"]):
				_check(false, "reload at %s" % run.state.room_id)
				return
			run = next
			reloads += 1
	_check(reloads > 20, "reloaded at many room entries (%d)" % reloads)
	_check(run.outcome == straight_result["outcome"] and run.state.route == straight.state.route and run.state.hp == straight.state.hp, "reloading at every room entry gives the same run")
	_check(saves.crypt_launch_choice()["action"] == "new_run", "a finished run is not offered as continue")


func _test_corrupt_save() -> void:
	var root: String = FIXTURE_ROOT.path_join("corrupt")
	var saves: RefCounted = Coordinator.new(root)
	var run: RefCounted = Run.new(_registry, saves)
	run.start_new("31337", Profile.new())
	run.choose_mouth(2)
	var good_room: String = run.state.room_id
	_step(run)
	_step(run)
	var file: FileAccess = FileAccess.open(root.path_join("crypt_run.json"), FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	var choice: Dictionary = saves.crypt_launch_choice()
	_check(choice["action"] == "recovery_screen", "corrupt save opens recovery (Q21)")
	_check(FileAccess.file_exists(root.path_join("crypt_run.json")), "corrupt save is not deleted")
	if choice["restore_state"] != null:
		var restored: RefCounted = Run.new(_registry, saves)
		_check(restored.resume(choice["restore_state"]), "restore last checkpoint resumes")
		_check(restored.state.run_seed == "31337", "restored the same run")
	var tampered: RefCounted = Crypt.from_dict(run.state.to_dict())
	tampered.room_id = "f9_l0_d0"
	_check(not Run.new(_registry).resume(tampered), "a route that does not replay to room_id is rejected")
	_check(good_room != "", "corrupt test reached a room")


func _test_reset_rules() -> void:
	var profile: RefCounted = Profile.new()
	profile.grant_card("gw_strike", "tower")
	profile.grant_relic("relic_circle_test", "tower")
	var before: Dictionary = profile.to_dict()
	var root: String = FIXTURE_ROOT.path_join("reset")
	var saves: RefCounted = Coordinator.new(root)
	var run: RefCounted = Run.new(_registry, saves)
	run.debug_jump_to_floor("777777", profile, 4)
	run.state.pick_up_consumable(0, "test_tonic", "minor_tonic")
	run.state.hp = 20
	run.abandon()
	_check(run.state.status == "ended" and not run.state.is_resumable(), "abandon ends the run")
	_check(saves.crypt_launch_choice()["action"] == "new_run", "ended run is not resumable")
	var fresh: RefCounted = Run.new(_registry, saves)
	fresh.start_new("777777", profile)
	_check(fresh.state.floor_index == 1 and fresh.state.room_id == "f1_gate" and fresh.state.route.is_empty(), "new run resets route and floor")
	_check(fresh.state.hp == fresh.state.max_hp and fresh.state.consumables.instance_ids().is_empty() and fresh.state.inventory.placements.is_empty(), "new run resets HP, strip and inventory")
	_check(fresh.state.entry_collection == {"cards": ["gw_strike"], "relics": ["relic_circle_test"]}, "only the pre-entry cards/relics carry in")
	_check(profile.to_dict() == before, "profile unchanged by the Crypt")
	_check(not FileAccess.file_exists(root.path_join("profile.json")), "Crypt never writes the profile")
	# Defeat ends the run.
	var doomed: RefCounted = Run.new(_registry, saves)
	doomed.debug_jump_to_boss("1", Profile.new())
	doomed.combat.party.members[0].hp = 1.0
	var guard: int = 0
	while doomed.combat_controller.state != CombatWheelController.State.ENDED and guard < 200:
		guard += 1
		if doomed.combat_controller.state == CombatWheelController.State.RESOLVING:
			doomed.combat_controller.finish_resolving()
		elif doomed.combat_controller.state == CombatWheelController.State.CHOOSE_ACTION:
			doomed.combat_controller.select_action(&"guard")
		else:
			doomed.combat_controller.cancel()
	doomed.finish_combat()
	_check(doomed.outcome == "defeat" and doomed.state.status == "ended", "defeat ends the run")


func _test_shop_closed() -> void:
	for seed_text: String in SEED_SET:
		var floor: Dictionary = Generator.generate(seed_text, 3)
		for lane: int in 3:
			if floor["rooms"][floor["entries"][lane]]["kind"] != "shop":
				continue
			var run: RefCounted = Run.new(_registry)
			run.debug_jump_to_floor(seed_text, Profile.new(), 3, lane)
			var before: Dictionary = run.state.to_dict()
			var view: Dictionary = run.room_view()
			_check(view["kind"] == "shop" and view["choices"].is_empty() and run.phase == Run.PHASE_EXIT, "shop shows no stock or choices")
			_check(run.choose_option(0)["ok"] == false, "shop has nothing to buy")
			_check(run.state.inventory.to_dict() == before["inventory"] and run.state.consumables.to_dict() == before["consumables"] and run.state.hp == before["player"]["hp"], "shop grants nothing")
			_check(run.last_result.contains("after the demo"), "shop says it arrives after the demo")
			return
	_check(false, "found a shop at a floor-3 entry in the seed set")


func _test_no_flee_and_deck() -> void:
	var run: RefCounted = Run.new(_registry)
	run.debug_jump_to_boss("2026", Profile.new())
	_check(run.phase == Run.PHASE_COMBAT and run.combat_controller.mode == CombatWheelController.MODE_CRYPT, "boss fight runs in Crypt mode")
	var flee: Dictionary = run.combat_controller.action_info(&"flee")
	_check(not flee["enabled"] and flee["reason"] == &"flee_crypt", "Flee is disabled in the Crypt")
	_check(run.combat_controller.select_action(&"flee")["ok"] == false, "Flee is rejected in the Crypt")
	_check(run.combat.deck.draw_pile.size() + run.combat.deck.hand.size() == 12, "empty profile still gets the 12-card Gravewarden deck")
	_check(run.combat.enemies[0].data.tier == &"boss", "floor-10 terminal is the Crypt boss")
	var outcome: StringName = Auto.play_combat(run.combat_controller)
	run.finish_combat()
	_check(outcome == &"victory" and run.outcome == "victory" and run.phase == Run.PHASE_WON, "boss can be beaten from full HP")


func _test_debug_jumps() -> void:
	var saves: RefCounted = Coordinator.new(FIXTURE_ROOT.path_join("jump"))
	for target: int in [1, 2, 5, 10]:
		var run: RefCounted = Run.new(_registry, saves)
		_check(run.debug_jump_to_floor("99991", Profile.new(), target, 2), "jump to floor %d" % target)
		_check(run.state.floor_index == target and run.state.room_id == run.floor_layout(target)["entries"][2], "jump lands at floor %d entry through mouth 3" % target)
		_check(run.state.hp == run.state.max_hp, "jump gives full HP")
		var resumed: RefCounted = Run.new(_registry, saves)
		_check(resumed.resume(saves.crypt_launch_choice()["state"]) and resumed.state.room_id == run.state.room_id, "jumped run saves and resumes (floor %d)" % target)
	var boss: RefCounted = Run.new(_registry, saves)
	_check(boss.debug_jump_to_boss("99991", Profile.new()) and boss.state.room_id == "f10_boss" and boss.phase == Run.PHASE_COMBAT, "jump to boss")


func _test_debug_scene_builds() -> void:
	var scene: Node = load("res://scenes/debug/crypt_gauntlet_debug.tscn").instantiate()
	_check(scene != null and scene.has_method("_on_new_run"), "debug scene loads")
	scene.free()


# --- Helpers ------------------------------------------------------------------------------

func _step(run: RefCounted, policy: String = "first") -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	match run.phase:
		Run.PHASE_FORK:
			run.choose_mouth(0)
		Run.PHASE_CHOICE:
			run.choose_option(Auto._pick_choice(run, run.room_view()["choices"], rng, policy))
		Run.PHASE_COMBAT:
			Auto.play_combat(run.combat_controller)
			run.finish_combat()
		Run.PHASE_EXIT:
			run.choose_exit(0)


func _saved_room(saves: RefCounted) -> String:
	var choice: Dictionary = saves.crypt_launch_choice()
	return choice["state"].room_id if choice["state"] != null else ""


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)


func _protected_fingerprint() -> Dictionary:
	var result: Dictionary = {"saves_dir": DirAccess.dir_exists_absolute("user://saves")}
	for path: String in PROTECTED:
		result[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "<missing>"
	return result


func _wipe(path: String) -> void:
	if not path.begins_with(FIXTURE_ROOT) or not DirAccess.dir_exists_absolute(path):
		return
	var dir: DirAccess = DirAccess.open(path)
	for file_name: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file_name))
	for sub: String in dir.get_directories():
		_wipe(path.path_join(sub))
	DirAccess.remove_absolute(path)
