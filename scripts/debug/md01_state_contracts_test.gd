extends SceneTree
## D01 state/persistence contract tests. Every file lives under an isolated fixture
## root (user://test_fixtures/d01/...). Real user://run_save.json, user://settings.cfg
## and user://saves are hashed before and after and must be unchanged.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const Store = preload("res://scripts/state/state_store.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Profile = preload("res://scripts/state/profile_state.gd")
const Tower = preload("res://scripts/state/tower_state.gd")
const Crypt = preload("res://scripts/state/crypt_run_state.gd")
const Recovery = preload("res://scripts/state/tower_recovery.gd")
const Coordinator = preload("res://scripts/state/save_coordinator.gd")
const LegacyStore = preload("res://scripts/menu/menu_run_save_store.gd")
const FIXTURE_ROOT: String = "user://test_fixtures/d01"
const PROTECTED: PackedStringArray = ["user://run_save.json", "user://settings.cfg", "user://saves/profile.json", "user://saves/tower.json", "user://saves/crypt_run.json"]

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	var before: Dictionary = _protected_fingerprint()
	_wipe(FIXTURE_ROOT)
	_test_envelope_and_schema()
	_test_inventory()
	_test_consumable_strip()
	_test_profile_grants()
	_test_crypt_round_trip()
	_test_tower_checkpoint_and_crash_restore()
	_test_shuffle_paths()
	_test_death_rule()
	_test_new_run_reset()
	_test_corrupt_fallback()
	_test_recovery_corruption()
	_wipe(FIXTURE_ROOT)
	_check(_protected_fingerprint() == before, "real saves/settings untouched")
	_check(not DirAccess.dir_exists_absolute("user://saves") or before.get("saves_dir", false), "no production save directory created")
	print("D01 state contracts: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


func _test_envelope_and_schema() -> void:
	var envelope: Dictionary = Envelope.make("profile", 1, Profile.new().to_dict())
	_check(Envelope.check(envelope)["ok"], "envelope valid")
	_check(Envelope.check(JSON.parse_string(JSON.stringify(envelope)))["ok"], "envelope survives JSON (floats)")
	var newer: Dictionary = envelope.duplicate(true)
	newer["schema"] = Envelope.SCHEMA_VERSION + 1
	_check(Envelope.check(newer)["code"] == "newer_schema", "newer schema rejected")
	var older: Dictionary = envelope.duplicate(true)
	older["schema"] = 0
	_check(Envelope.check(older)["code"] == "older_schema", "older schema without migration rejected")
	var wrong: Dictionary = envelope.duplicate(true)
	wrong["format"] = "dungeon-game-run"
	_check(Envelope.check(wrong)["code"] == "wrong_format", "M9 format is not a D01 save")
	_check(Envelope.check(envelope, "tower")["code"] == "wrong_kind", "kind mismatch rejected")
	var extra: Dictionary = envelope.duplicate(true)
	extra["x"] = 1
	_check(Envelope.check(extra)["code"] == "not_envelope", "unexpected field rejected")
	# A newer-schema file on disk is reported, never overwritten or deleted.
	var root: String = FIXTURE_ROOT.path_join("schema")
	DirAccess.make_dir_recursive_absolute(root)
	var path: String = root.path_join("profile.json")
	_write_text(path, JSON.stringify(newer))
	var bytes: String = _read_text(path)
	var store = Store.new(path, "profile", Callable(Profile, "validate"))
	var result: Dictionary = store.read()
	_check(result["code"] == "recovery_needed" and result["primary_code"] == "newer_schema", "newer-schema file reported")
	_check(store.write(Profile.new().to_dict())["code"] == "recovery_required", "write refused over newer-schema file")
	_check(_read_text(path) == bytes, "newer-schema file bytes unchanged")


func _test_inventory() -> void:
	var inventory = Inventory.new()
	_check(Inventory.COLUMNS == 8 and Inventory.ROWS == 9, "8 x 9 grid")
	_check(not inventory.to_dict().has("consumables"), "consumables are not part of the grid record")
	_check(inventory.place("i1", "rusted_blade", Vector2i(0, 0), Vector2i(1, 3)), "place 1x3 item")
	_check(inventory.place("i2", "buckler", Vector2i(6, 7), Vector2i(2, 2), "tower:1:0", 3, 40), "place at bottom-right corner with origin")
	_check(not inventory.place("i3", "buckler", Vector2i(7, 8), Vector2i(2, 2)), "out of bounds rejected")
	_check(not inventory.place("i4", "ring", Vector2i(0, 2)), "overlap rejected")
	_check(not inventory.place("i1", "ring", Vector2i(4, 4)), "duplicate instance rejected")
	_check(inventory.equipped_item_ids() == PackedStringArray(["rusted_blade", "buckler"]), "placed items count as equipped")
	var placed: Dictionary = inventory.get_placement("i2")
	_check(placed["durability"] == 40 and placed["max_durability"] == 40 and placed["origin"] == {"run_id": "tower:1:0", "floor_index": 3}, "durability and origin recorded")
	var restored = Inventory.from_dict(JSON.parse_string(JSON.stringify(inventory.to_dict())))
	_check(restored != null and restored.to_dict() == inventory.to_dict(), "inventory JSON round trip")
	var over: Dictionary = inventory.to_dict()
	over["grid"][0]["durability"] = 101
	_check(not Inventory.validate(over).is_empty(), "durability above max rejected")
	var hooked: Dictionary = inventory.to_dict()
	hooked["grid"][0]["upgrade_level"] = 2
	_check(not Inventory.validate(hooked).is_empty(), "upgrade hook reserved (null only)")
	var no_origin: Dictionary = inventory.to_dict()
	no_origin["grid"][0]["origin"] = {"run_id": "", "floor_index": 0}
	_check(not Inventory.validate(no_origin).is_empty(), "empty origin rejected")
	var big: Dictionary = inventory.to_dict()
	big["rows"] = 10
	_check(not Inventory.validate(big).is_empty(), "wrong grid size rejected")
	inventory.apply_durability_penalty(1.0)
	_check(inventory.is_broken("i1") and inventory.has_instance("i1"), "0 durability: item stays, marked broken")
	_check(inventory.bonus_item_ids().is_empty(), "broken items give no stat bonus (proposed)")


func _test_consumable_strip() -> void:
	var strip = Strip.new()
	_check(Strip.SLOT_COUNT == 3 and Strip.HUD_ANCHOR == "bottom_left", "3-slot strip, bottom-left HUD")
	_check(strip.set_slot(0, "c1", "minor_tonic"), "strip slot 0")
	_check(strip.set_slot(2, "c2", "smoke_vial", "tower:1:0", 2), "strip slot 2 with origin")
	_check(not strip.set_slot(0, "c3", "minor_tonic"), "occupied slot rejected")
	_check(not strip.set_slot(3, "c4", "minor_tonic"), "fourth slot does not exist")
	_check(not strip.set_slot(1, "c1", "minor_tonic"), "duplicate instance rejected")
	var restored = Strip.from_dict(JSON.parse_string(JSON.stringify(strip.to_dict())))
	_check(restored != null and restored.to_dict() == strip.to_dict(), "strip JSON round trip")
	_check(strip.use(0) == "minor_tonic" and strip.slots[0] == null, "consumable removed after one use")
	_check(strip.use(0) == "", "empty slot cannot be used")
	var four: Dictionary = {"slots": [null, null, null, null]}
	_check(not Strip.validate(four).is_empty(), "strip must have exactly 3 slots")
	# Grid and strip are separate records with one instance-id space.
	var tower = Tower.new_run("3")
	_check(tower.pick_up_item("shared", "rusted_blade", Vector2i(0, 0)), "grid pickup")
	_check(not tower.pick_up_consumable(0, "shared", "minor_tonic"), "same id refused in strip")
	var clash: Dictionary = tower.to_dict()
	clash["consumables"]["slots"][1] = {"instance_id": "shared", "item_id": "minor_tonic", "origin": {"run_id": "starter", "floor_index": 0}}
	_check(not Tower.validate(clash).is_empty(), "saved id clash between grid and strip rejected")
	_check(tower.pick_up_consumable(1, "tonic", "minor_tonic") and tower.to_dict()["consumables"]["slots"][1]["item_id"] == "minor_tonic", "strip saved beside inventory")


func _test_profile_grants() -> void:
	var profile = Profile.new()
	_check(profile.grant_card("grave_strike", "tower"), "Tower grants card")
	_check(profile.grant_relic("bone_charm", "tower"), "Tower grants relic")
	_check(not profile.grant_card("crypt_card", "crypt"), "Crypt cannot grant cards")
	_check(not profile.grant_relic("crypt_relic", "crypt"), "Crypt cannot grant relics")
	_check(not profile.grant_card("adv", "adventure"), "Adventure cannot grant cards")
	_check(profile.owned_cards == PackedStringArray(["grave_strike"]) and profile.owned_relics == PackedStringArray(["bone_charm"]), "only Tower grants recorded")
	var restored = Profile.from_dict(JSON.parse_string(JSON.stringify(profile.to_dict())))
	_check(restored != null and restored.to_dict() == profile.to_dict(), "profile JSON round trip")
	var hooked: Dictionary = profile.to_dict()
	hooked["reserved"]["economy"] = {"gold": 5}
	_check(not Profile.validate(hooked).is_empty(), "economy hook reserved (null only)")


func _test_crypt_round_trip() -> void:
	var root: String = FIXTURE_ROOT.path_join("crypt")
	var saves = Coordinator.new(root)
	var profile = Profile.new()
	profile.grant_card("grave_strike", "tower")
	profile.grant_relic("bone_charm", "tower")
	_check(saves.save_profile(profile), "profile saved")
	_check(saves.crypt_launch_choice()["action"] == "new_run", "no Crypt save -> new run")
	var run = saves.start_new_crypt("12345678901234567", profile)
	_check(run != null and run.entry_collection == {"cards": ["grave_strike"], "relics": ["bone_charm"]}, "entry collection frozen from profile")
	_check(run.inventory.to_dict()["grid"].is_empty() and run.consumables.instance_ids().is_empty() and run.route.is_empty(), "fresh Crypt starts with empty inventory and strip")
	run.choose_fork(2)
	run.floor_index = 2
	run.room_id = "f2_r3"
	run.choose_fork(0)
	run.hp = 37
	run.pick_up_item("loot1", "crypt_dagger", Vector2i(3, 3))
	run.pick_up_consumable(1, "c9", "minor_tonic")
	_check(saves.save_crypt(run)["ok"], "Crypt autosave on room entry")
	var expected: Dictionary = run.to_dict()
	# Tower unlocks a card while the Crypt run is suspended.
	profile.grant_card("late_card", "tower")
	saves.save_profile(profile)
	var relaunch = Coordinator.new(root)
	var choice: Dictionary = relaunch.crypt_launch_choice()
	_check(choice["action"] == "continue", "active Crypt run offered to continue")
	_check(choice["state"] != null and choice["state"].to_dict() == expected, "Crypt resume restores exact run")
	_check(choice["state"].entry_collection["cards"] == ["grave_strike"], "resumed run keeps pre-entry collection only")
	_check(relaunch.load_profile().owned_cards.has("late_card"), "profile keeps Tower unlock")
	_check(not relaunch.load_profile().grant_card("crypt_drop", "crypt"), "Crypt still cannot grant")
	choice["state"].end_run()
	relaunch.save_crypt(choice["state"])
	_check(relaunch.crypt_launch_choice()["action"] == "new_run", "ended Crypt run not resumable")
	_check(FileAccess.file_exists(root.path_join("crypt_run.json")), "ended run file kept, not deleted")
	var fresh = relaunch.start_new_crypt("99", relaunch.load_profile())
	_check(fresh.entry_collection["cards"] == ["grave_strike", "late_card"] and fresh.inventory.to_dict()["grid"].is_empty() and fresh.consumables.instance_ids().is_empty() and fresh.hp == fresh.max_hp, "new Crypt run: collection only, temp state reset")


func _test_death_rule() -> void:
	var root: String = FIXTURE_ROOT.path_join("death_rule")
	var saves = Coordinator.new(root)
	var profile = Profile.new()
	profile.grant_card("grave_strike", "tower")
	profile.grant_relic("bone_charm", "tower")
	saves.save_profile(profile)
	var tower = saves.start_new_tower("901")
	# Entry kit (starter) plus items carried over from an earlier climb.
	tower.inventory.place("kit_blade", "rusted_blade", Vector2i(0, 0), Vector2i(1, 3), Inventory.STARTER_RUN_ID, 0, 80)
	tower.consumables.set_slot(0, "kit_tonic", "minor_tonic")
	tower.enter_room(1, "f1_r1", Vector2i(1, 1), 0)
	tower.pick_up_item("old_ring", "iron_ring", Vector2i(4, 0))
	_check(saves.end_tower_session(tower, "quit"), "quit commits")
	var climb = Coordinator.new(root).tower_launch_choice()["state"]
	_check(climb.inventory.get_placement("old_ring")["origin"]["run_id"] != climb.current_run_id(), "last climb's pickup now counts as entered-with")
	# This climb: pick things up, take a little wear, then die.
	climb.enter_room(4, "f4_r2", Vector2i(2, 3), 1)
	_check(climb.pick_up_item("new_shield", "buckler", Vector2i(5, 5), Vector2i(2, 2), 60), "run pickup in grid")
	_check(climb.pick_up_consumable(1, "new_vial", "smoke_vial"), "run pickup in strip")
	_check(climb.inventory.get_placement("new_shield")["origin"] == {"run_id": climb.current_run_id(), "floor_index": 4}, "pickup tagged with run id and floor")
	climb.inventory.placements[0]["durability"] = 30
	_check(Coordinator.new(root).end_tower_session(climb, "death"), "death commits")
	var after = Coordinator.new(root).tower_launch_choice()
	_check(after["action"] == "continue", "death is not resumable as an interrupted run")
	var state = after["state"]
	_check(not state.inventory.has_instance("new_shield") and not state.consumables.instance_ids().has("new_vial"), "death drops grid and strip pickups")
	_check(state.inventory.has_instance("kit_blade") and state.inventory.has_instance("old_ring") and state.consumables.instance_ids().has("kit_tonic"), "death keeps entered-with items")
	var penalty: float = Tower.DEATH_DURABILITY_PENALTY_FRACTION
	_check(penalty == 0.5, "placeholder penalty is 50% of max")
	_check(state.inventory.get_placement("kit_blade")["durability"] == 0, "worn entry item floors at 0 (30 - 40)")
	_check(state.inventory.get_placement("old_ring")["durability"] == 50, "entry item loses 50% of max (100 -> 50)")
	_check(state.inventory.is_broken("kit_blade") and not state.inventory.bonus_item_ids().has("rusted_blade") and state.inventory.bonus_item_ids().has("iron_ring"), "0-durability item kept but bonus disabled")
	var kept_profile = Coordinator.new(root).load_profile()
	_check(kept_profile.owned_cards == PackedStringArray(["grave_strike"]) and kept_profile.owned_relics == PackedStringArray(["bone_charm"]), "death leaves profile cards/relics untouched")
	_check(state.hp == state.max_hp and state.location["room_id"] == Tower.HOME_ROOM, "death: HP full, back at home base")
	# Abandon follows the death rule by default; quit keeps everything.
	_check(Tower.END_RULES["abandon"] == Tower.END_RULES["death"] and not Tower.END_RULES["quit"]["drop_run_pickups"] and not Tower.END_RULES["quit"]["durability_penalty"], "abandon = death, quit keeps all (defaults)")
	var quit_state = Tower.new_run("902")
	quit_state.inventory.place("kit", "rusted_blade", Vector2i(0, 0))
	quit_state.end_session("quit")
	_check(quit_state.inventory.get_placement("kit")["durability"] == 100, "quit costs no durability")


func _play_to_boss(saves: RefCounted, tower: RefCounted, session_id: String) -> int:
	var sequence: int = 0
	for floor_index: int in range(1, Tower.FLOOR_COUNT + 1):
		tower.enter_room(floor_index, "f%d_entry" % floor_index, Vector2i(1, floor_index), floor_index % 4)
		sequence += 1
		saves.autosave_tower(session_id, sequence, "room_entry", tower)
		tower.clear_encounter(floor_index, "f%d_enc" % floor_index)
	return sequence


func _test_tower_checkpoint_and_crash_restore() -> void:
	var root: String = FIXTURE_ROOT.path_join("tower_crash")
	var saves = Coordinator.new(root)
	_check(saves.tower_launch_choice()["action"] == "new_run", "no Tower save -> new run")
	var tower = saves.start_new_tower("4242")
	_check(tower != null and saves.tower_launch_choice()["action"] == "continue", "fresh Tower continues")
	tower.inventory.place("sword", "rusted_blade", Vector2i(0, 0), Vector2i(1, 3))
	var sequence: int = _play_to_boss(saves, tower, "s1")
	_check(not saves.activate_tower_checkpoint(tower), "teleporter locked before boss")
	tower.defeat_boss()
	_check(saves.activate_tower_checkpoint(tower), "teleporter checkpoint after boss")
	var checkpoint_dict: Dictionary = tower.to_dict()
	var stored: Dictionary = saves.checkpoint_store.read()
	_check(stored["ok"] and Tower.from_dict(stored["envelope"]["payload"]).to_dict() == checkpoint_dict, "post-boss backup written")
	_check(tower.checkpoint_floor == 10, "checkpoint floor is boss floor")
	# Keep playing after the checkpoint, including a combat turn.
	tower.hp = 23
	tower.enter_room(10, "after_boss_hall", Vector2i(5, 6), 2)
	sequence += 1
	saves.autosave_tower("s1", sequence, "room_entry", tower)
	var combat: Dictionary = {"turn": 3, "enemy_hp": [12, 0], "hand": ["grave_strike"]}
	sequence += 1
	_check(saves.autosave_tower("s1", sequence, "combat_turn", tower, combat)["ok"], "combat-turn autosave")
	_check(not saves.autosave_tower("s1", sequence + 1, "combat_turn", tower, null)["ok"], "combat-turn snapshot needs combat state")
	var exact: Dictionary = tower.to_dict()
	# Crash: drop everything without end_tower_session.
	saves = null
	tower = null
	var relaunch = Coordinator.new(root)
	var choice: Dictionary = relaunch.tower_launch_choice()
	_check(choice["action"] == "resume_interrupted", "unclean exit offers Resume interrupted run")
	_check(choice["state"] != null and choice["state"].to_dict() == exact, "crash restore is exact (not the checkpoint)")
	_check(LegacyStore.json_values_equal(choice["combat"], combat) and choice["session_id"] == "s1", "in-combat state restored")
	# Crash between backup rotation and install: primary recovery missing, .bak valid.
	DirAccess.rename_absolute(root.path_join("tower_recovery.json"), root.path_join("moved.json"))
	var mid_write: Dictionary = relaunch.tower_launch_choice()
	_check(mid_write["action"] == "resume_interrupted" and mid_write["state"].location["room_id"] == "after_boss_hall", "mid-write crash resumes previous exact snapshot")
	DirAccess.rename_absolute(root.path_join("moved.json"), root.path_join("tower_recovery.json"))


func _test_shuffle_paths() -> void:
	for reason: String in ["quit", "death", "abandon"]:
		var keeps_pickups: bool = reason == "quit"
		var root: String = FIXTURE_ROOT.path_join("shuffle_" + reason)
		var saves = Coordinator.new(root)
		var profile = Profile.new()
		profile.grant_card("grave_strike", "tower")
		saves.save_profile(profile)
		var tower = saves.start_new_tower("777")
		tower.enter_room(2, "f2_r1", Vector2i(1, 1), 0)
		tower.pick_up_item("sword", "rusted_blade", Vector2i(2, 2), Vector2i(1, 2))
		tower.pick_up_consumable(0, "tonic", "minor_tonic")
		var seeds_before: Array = []
		for f: int in range(1, 11):
			seeds_before.append(tower.floor_identity(f)["layout_seed"])
		tower.enter_room(3, "f3_r2", Vector2i(4, 4), 1)
		saves.autosave_tower("sA", 1, "room_entry", tower)
		tower.clear_encounter(3, "f3_enc")
		tower.hp = 5
		var inventory_before: Dictionary = tower.inventory.to_dict()
		var strip_before: Dictionary = tower.consumables.to_dict()
		_check(saves.end_tower_session(tower, reason), "%s commits shuffle" % reason)
		var after = Coordinator.new(root)
		var choice: Dictionary = after.tower_launch_choice()
		_check(choice["action"] == "continue", "%s: stale recovery not offered" % reason)
		var state = choice["state"]
		var all_changed: bool = true
		for f: int in range(1, 11):
			if state.floor_identity(f)["layout_seed"] == seeds_before[f - 1]:
				all_changed = false
		_check(all_changed, "%s: floors above checkpoint regenerated" % reason)
		_check(state.floors[2]["cleared_encounters"].is_empty() and state.floors[2]["revealed_rooms"].is_empty(), "%s: floor progress reset" % reason)
		_check(state.hp == state.max_hp, "%s: HP full" % reason)
		_check(state.location["room_id"] == Tower.HOME_ROOM, "%s: back at home base" % reason)
		if keeps_pickups:
			_check(state.inventory.to_dict() == inventory_before and state.consumables.to_dict() == strip_before, "quit: run pickups kept unchanged")
		else:
			_check(state.inventory.to_dict()["grid"].is_empty() and state.consumables.instance_ids().is_empty(), "%s: run pickups dropped" % reason)
		_check(after.load_profile().owned_cards == PackedStringArray(["grave_strike"]), "%s: profile cards kept" % reason)
		_check(state.tower_seed == "777", "%s: same Tower, new epoch" % reason)
	# Shuffle after the post-boss checkpoint keeps floors at or below it.
	var root2: String = FIXTURE_ROOT.path_join("shuffle_checkpoint")
	var saves2 = Coordinator.new(root2)
	var tower2 = saves2.start_new_tower("888")
	_play_to_boss(saves2, tower2, "sB")
	tower2.defeat_boss()
	saves2.activate_tower_checkpoint(tower2)
	var kept: Array = []
	for f: int in range(1, 11):
		kept.append(tower2.floor_identity(f)["layout_seed"])
	tower2.hp = 1
	saves2.end_tower_session(tower2, "quit")
	var state2 = Coordinator.new(root2).tower_launch_choice()["state"]
	var unchanged: bool = true
	for f: int in range(1, 11):
		if state2.floor_identity(f)["layout_seed"] != kept[f - 1]:
			unchanged = false
	_check(unchanged and state2.floors[9]["cleared_encounters"] == ["f10_enc"], "floors at/below checkpoint kept")
	_check(state2.location["room_id"] == Tower.TELEPORTER_ROOM and state2.hp == state2.max_hp, "returns to teleporter with full HP")
	_check(not tower2.end_session("crash"), "crash is not a shuffle reason")


func _test_new_run_reset() -> void:
	var root: String = FIXTURE_ROOT.path_join("new_run")
	var saves = Coordinator.new(root)
	var profile = Profile.new()
	profile.grant_relic("bone_charm", "tower")
	saves.save_profile(profile)
	var tower = saves.start_new_tower("1")
	tower.inventory.place("sword", "rusted_blade", Vector2i(0, 0))
	tower.enter_room(4, "f4", Vector2i(1, 1), 0)
	tower.hp = 9
	saves.autosave_tower("old", 1, "room_entry", tower)
	var fresh = saves.start_new_tower("2")
	var choice: Dictionary = Coordinator.new(root).tower_launch_choice()
	_check(choice["action"] == "continue", "new run makes old recovery stale")
	var state = choice["state"]
	_check(state.tower_seed == "2" and state.shuffle_epoch == 0 and state.checkpoint_floor == 0 and not state.boss_defeated, "new run: fresh Tower identity")
	_check(state.inventory.to_dict()["grid"].is_empty() and state.consumables.instance_ids().is_empty() and state.hp == state.max_hp, "new run: inventory, strip and HP reset")
	_check(state.location["room_id"] == Tower.HOME_ROOM, "new run starts at home base")
	_check(Coordinator.new(root).load_profile().owned_relics == PackedStringArray(["bone_charm"]), "new run keeps profile")
	_check(fresh.floor_identity(1)["layout_seed"] == Tower.derive_layout_seed("2", 0, 1), "floor identity = seed + index + epoch")
	_check(Tower.derive_layout_seed("2", 0, 1) == Tower.derive_layout_seed("2", 0, 1) and Tower.derive_layout_seed("2", 0, 1) != Tower.derive_layout_seed("2", 1, 1), "layout seed deterministic, changes with epoch")


func _test_corrupt_fallback() -> void:
	var root: String = FIXTURE_ROOT.path_join("corrupt")
	var saves = Coordinator.new(root)
	var tower = saves.start_new_tower("31")
	_play_to_boss(saves, tower, "sC")
	tower.defeat_boss()
	saves.activate_tower_checkpoint(tower)
	var checkpoint_dict: Dictionary = tower.to_dict()
	saves.end_tower_session(tower, "quit")
	var tower_path: String = root.path_join("tower.json")
	_write_text(tower_path, "{ not json")
	var choice: Dictionary = Coordinator.new(root).tower_launch_choice()
	_check(choice["action"] == "recovery_screen", "corrupt tower.json -> recovery screen")
	_check(choice["restore_state"] != null and choice["restore_state"].checkpoint_floor == 10 and choice["restore_state"].boss_defeated, "fallback is last valid checkpoint")
	_check(_read_text(tower_path) == "{ not json", "corrupt file not deleted or overwritten by reading")
	_check(not Coordinator.new(root).end_tower_session(Tower.new_run("x"), "quit"), "writes refused while corrupt")
	_check(_read_text(tower_path) == "{ not json", "corrupt file intact after refused write")
	var restorer = Coordinator.new(root)
	_check(restorer.restore_tower_checkpoint(choice["restore_state"]), "Restore last checkpoint")
	_check(_read_text(tower_path + ".invalid-1") == "{ not json", "corrupt bytes preserved as .invalid-1")
	var after: Dictionary = Coordinator.new(root).tower_launch_choice()
	_check(after["action"] == "continue" and after["state"].boss_defeated and after["state"].checkpoint_floor == 10, "restored checkpoint continues")
	var restored_dict: Dictionary = after["state"].to_dict()
	_check(restored_dict["commit"] > checkpoint_dict["commit"], "restore bumps commit past old snapshots")
	restored_dict.erase("commit")
	checkpoint_dict.erase("commit")
	_check(restored_dict == checkpoint_dict, "restored state equals the post-boss backup")
	# Payload-level invalid data counts as corrupt too; "Start new run" keeps the file.
	var bad: Dictionary = Envelope.make("tower", 9, Tower.new_run("5").to_dict())
	bad["payload"]["player"]["hp"] = 999
	_write_text(tower_path, JSON.stringify(bad))
	_check(Coordinator.new(root).tower_launch_choice()["action"] == "recovery_screen", "out-of-range payload -> recovery screen")
	var fresh = Coordinator.new(root).discard_to_new_tower("6")
	_check(fresh != null and FileAccess.file_exists(tower_path + ".invalid-2"), "Start new run keeps invalid file aside")
	# Crypt: corrupt active run falls back to the previous room autosave.
	var crypt_root: String = FIXTURE_ROOT.path_join("corrupt_crypt")
	var crypt_saves = Coordinator.new(crypt_root)
	var run = crypt_saves.start_new_crypt("8", Profile.new())
	run.room_id = "f1_r2"
	crypt_saves.save_crypt(run)
	var previous: Dictionary = run.to_dict()
	run.room_id = "f1_r3"
	crypt_saves.save_crypt(run)
	var crypt_path: String = crypt_root.path_join("crypt_run.json")
	_write_text(crypt_path, "")
	var crypt_choice: Dictionary = Coordinator.new(crypt_root).crypt_launch_choice()
	_check(crypt_choice["action"] == "recovery_screen" and crypt_choice["restore_state"].to_dict() == previous, "corrupt Crypt save -> previous autosave offered")
	var crypt_store = Coordinator.new(crypt_root).crypt_store
	_check(crypt_store.restore_backup()["ok"] and FileAccess.file_exists(crypt_path + ".invalid-1"), "Crypt restore keeps corrupt file")
	_check(Coordinator.new(crypt_root).crypt_launch_choice()["state"].to_dict() == previous, "Crypt restored run continues")


func _test_recovery_corruption() -> void:
	var root: String = FIXTURE_ROOT.path_join("recovery_corrupt")
	var saves = Coordinator.new(root)
	var tower = saves.start_new_tower("55")
	tower.enter_room(1, "a", Vector2i(1, 1), 0)
	saves.autosave_tower("sD", 1, "room_entry", tower)
	var first: Dictionary = tower.to_dict()
	tower.enter_room(1, "b", Vector2i(2, 1), 1)
	saves.autosave_tower("sD", 2, "room_entry", tower)
	_write_text(root.path_join("tower_recovery.json"), "garbage")
	var choice: Dictionary = Coordinator.new(root).tower_launch_choice()
	_check(choice["action"] == "recovery_screen" and choice["restore_state"].to_dict() == first, "corrupt recovery -> previous autosave offered")
	var restorer = Coordinator.new(root)
	_check(restorer.restore_tower_checkpoint(choice["restore_state"]), "restore from previous autosave")
	_check(FileAccess.file_exists(root.path_join("tower_recovery.json.invalid-1")), "corrupt recovery kept aside")
	_check(restorer.autosave_tower("sD", 3, "room_entry", tower)["ok"], "autosave works after recovery")


# ---- helpers -------------------------------------------------------------------

func _check(condition: bool, label: String) -> void:
	_checks += 1
	if not condition:
		_failures += 1
		printerr("FAIL: " + label)


func _write_text(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _read_text(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "<missing>"


func _protected_fingerprint() -> Dictionary:
	var result: Dictionary = {"saves_dir": DirAccess.dir_exists_absolute("user://saves")}
	for path: String in PROTECTED:
		result[path] = FileAccess.get_sha256(path) if FileAccess.file_exists(path) else "<missing>"
	return result


## Recursively removes the fixture directory only; refuses anything else.
func _wipe(path: String) -> void:
	if not path.begins_with(FIXTURE_ROOT) or not DirAccess.dir_exists_absolute(path):
		return
	var dir: DirAccess = DirAccess.open(path)
	for file_name: String in dir.get_files():
		DirAccess.remove_absolute(path.path_join(file_name))
	for sub: String in dir.get_directories():
		_wipe(path.path_join(sub))
	DirAccess.remove_absolute(path)
