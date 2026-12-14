extends SceneTree
## D03 stats, equipment and bounded inventory tests (headless).
## Covers derived stats, grid placement/move/rotate with reasons, equip bonuses and broken
## items, the consumable strip and D02's Item action, tooltips, the inert Aquarium, the
## starter kit, Tower/Crypt boundaries and the inventory debug scene's drag and drop.
## Touches no user:// files; protected files are fingerprinted before and after anyway.

const Tower = preload("res://scripts/state/tower_state.gd")
const Crypt = preload("res://scripts/state/crypt_run_state.gd")
const Profile = preload("res://scripts/state/profile_state.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Loadout = preload("res://scripts/inventory/loadout.gd")
const StarterKit = preload("res://scripts/inventory/starter_kit.gd")
const Stats = preload("res://scripts/stats/derived_stats.gd")
const PROTECTED: PackedStringArray = ["user://run_save.json", "user://settings.cfg"]
const S = CombatWheelController.State

var _checks: int = 0
var _failures: int = 0
var _registry: ContentRegistry


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var before: Dictionary = _fingerprint()
	_registry = ContentRegistry.new()
	_registry.load_all()
	_test_equipment_content()
	_test_derived_formulas()
	_test_starter_kit()
	_test_placement_reasons()
	_test_move_and_rotate()
	_test_bonuses_and_durability()
	_test_random_edits_stay_consistent()
	_test_strip()
	_test_item_action_uses_loadout_strip()
	_test_combat_reads_derived_stats()
	_test_starter_kit_wins_demo_fights()
	_test_flee_chance()
	_test_tooltips_and_aquarium()
	_test_mode_boundaries()
	_test_round_trip()
	await _test_debug_scene()
	_check("protected user files untouched", _fingerprint() == before)
	print("D03 inventory: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)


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


func _empty_loadout() -> RefCounted:
	var loadout: RefCounted = Loadout.new()
	loadout.setup(_registry, Inventory.new(), Strip.new(), "run-test", 1)
	return loadout


func _starter_loadout() -> RefCounted:
	var loadout: RefCounted = _empty_loadout()
	StarterKit.apply(loadout)
	return loadout


func _totals(loadout: RefCounted) -> Array:
	var t: Dictionary = loadout.attribute_totals()
	return [t[&"endurance"], t[&"agility"], t[&"luck"]]


func _test_equipment_content() -> void:
	var ids: Array[String] = ["rusted_blade", "grave_shield", "bone_charm", "warden_lantern", "heavy_coat", "swift_boots"]
	for id: String in ids:
		var data: EquipmentData = _registry.get_item(StringName(id)) as EquipmentData
		_check("equipment %s loads as EquipmentData" % id, data != null)
		if data == null:
			continue
		_check("%s has a valid rectangle that fits the grid" % id, data.is_shape_valid() and data.size.x <= Inventory.COLUMNS and data.size.y <= Inventory.ROWS)
		_check("%s is flagged placeholder in its name" % id, data.display_name.begins_with("Placeholder"))
		_check("%s only boosts known attributes" % id, data.attribute_bonuses.keys().all(func(k: Variant) -> bool: return Stats.ATTRIBUTES.has(StringName(k))))
		_check("%s footprint rotates by swapping" % id, data.footprint(true) == Vector2i(data.size.y, data.size.x) and data.footprint(false) == data.size)


func _test_derived_formulas() -> void:
	var base: Dictionary = Stats.derive(Stats.BASE_ATTRIBUTES)
	_check("base attributes reproduce the old 60 HP", is_equal_approx(base[&"max_hp"], 60.0))
	_check("base attributes reproduce the old speed 8", is_equal_approx(base[&"speed"], 8.0))
	_check("base Luck gives 5% crit", is_equal_approx(base[&"crit_rate"], 0.05))
	var d: Dictionary = Stats.derive({&"endurance": 10, &"agility": 2, &"luck": 0})
	_check("Endurance -> max HP = 40 + 4 x End", is_equal_approx(d[&"max_hp"], 80.0))
	_check("Agility -> speed = 3 + Agi", is_equal_approx(d[&"speed"], 5.0))
	_check("Luck 0 -> 0 crit", is_equal_approx(d[&"crit_rate"], 0.0))
	var neg: Dictionary = Stats.derive({&"endurance": -5, &"agility": -9, &"luck": -2})
	_check("negative attributes clamp at 0", is_equal_approx(neg[&"max_hp"], 40.0) and is_equal_approx(neg[&"speed"], 3.0) and is_equal_approx(neg[&"crit_rate"], 0.0))
	for stat: StringName in Stats.DERIVED:
		_check("%s formula text is flagged placeholder" % stat, String(Stats.DERIVED_INFO[stat]["formula"]) != "" and Stats.DERIVED_INFO.has(stat))
	var rows: Array[Dictionary] = _empty_loadout().stat_rows()
	_check("stat rows: 3 attributes + 4 derived", rows.size() == 7)
	_check("derived rows are marked placeholder", rows.slice(3).all(func(r: Dictionary) -> bool: return r["placeholder"] == true))
	_check("crit marked as not used in combat yet", rows[5]["id"] == &"crit_rate" and rows[5]["in_combat"] == false)
	_check("flee chance row is used in combat", rows[6]["id"] == &"flee_chance" and rows[6]["in_combat"] == true)
	_check("combatant gets only its stat ids (no flee_chance)", Stats.combat_base_values(Stats.BASE_ATTRIBUTES).keys() == Stats.COMBATANT_STATS)


func _test_starter_kit() -> void:
	var loadout: RefCounted = _empty_loadout()
	var failures: Array[Dictionary] = StarterKit.apply(loadout)
	_check("starter kit applies with no failures", failures.is_empty())
	_check("starter kit equips 4 items", loadout.inventory.placements.size() == 4)
	_check("starter kit fills the strip", loadout.strip.instance_ids().size() == 3)
	_check("starter kit is valid inventory data", Inventory.validate(loadout.inventory.to_dict()).is_empty())
	_check("starter items are marked starter origin", loadout.inventory.placements.all(func(p: Dictionary) -> bool: return p["origin"]["run_id"] == Inventory.STARTER_RUN_ID))
	_check("starter attributes 8/6/8", _totals(loadout) == [8, 6, 8])
	var d: Dictionary = loadout.derived()
	_check("starter derived: 72 HP, speed 9, 8% crit", is_equal_approx(d[&"max_hp"], 72.0) and is_equal_approx(d[&"speed"], 9.0) and is_equal_approx(d[&"crit_rate"], 0.08))
	_check("applying twice fails cleanly (duplicates)", StarterKit.apply(loadout).size() == 7 and loadout.inventory.placements.size() == 4)


func _test_placement_reasons() -> void:
	var l: RefCounted = _starter_loadout()
	var snapshot: Dictionary = l.inventory.to_dict()
	_check("unknown item rejected", l.place_new("x1", "no_such_item", Vector2i(6, 6))["reason"] == &"unknown_item")
	_check("consumable cannot go in the grid", l.place_new("x2", "minor_tonic", Vector2i(6, 6))["reason"] == &"not_equipment")
	_check("off the left edge", l.place_new("x3", "bone_charm", Vector2i(-1, 5))["reason"] == &"out_of_bounds")
	_check("off the top edge", l.place_new("x3", "bone_charm", Vector2i(5, -1))["reason"] == &"out_of_bounds")
	_check("past the right edge (2 wide at column 7)", l.place_new("x3", "swift_boots", Vector2i(7, 8))["reason"] == &"out_of_bounds")
	_check("past the bottom edge (3 tall at row 7)", l.place_new("x3", "rusted_blade", Vector2i(7, 7))["reason"] == &"out_of_bounds")
	var overlap: Dictionary = l.place_new("x4", "heavy_coat", Vector2i(1, 1))
	_check("overlap rejected with the blocking item", overlap["reason"] == &"overlap" and overlap["blocked_by"] == "starter_shield")
	_check("overlap message names the item", String(overlap["message"]).contains("Placeholder"))
	_check("duplicate instance id rejected", l.place_new("starter_blade", "bone_charm", Vector2i(7, 8))["reason"] == &"duplicate_id")
	_check("rejected placements change nothing", l.inventory.to_dict() == snapshot)
	_check("every reason has a message", Loadout.REASONS.values().all(func(m: Variant) -> bool: return String(m) != ""))
	_check("fits in the bottom-right corner", l.place_new("x5", "bone_charm", Vector2i(7, 8))["ok"])
	_check("rotated fits where unrotated does not", l.place_new("x6", "swift_boots", Vector2i(7, 3), true)["ok"] and l.inventory.get_placement("x6")["size"] == [1, 2])


func _test_move_and_rotate() -> void:
	var l: RefCounted = _starter_loadout()
	var stats_before: Dictionary = l.derived()
	_check("move to empty space", l.move("starter_shield", Vector2i(5, 5), false)["ok"] and l.inventory.get_placement("starter_shield")["cell"] == [5, 5])
	_check("moving doesn't change stats", l.derived() == stats_before)
	_check("move onto itself (overlapping own old cells) is fine", l.move("starter_shield", Vector2i(5, 6), false)["ok"])
	var snapshot: Dictionary = l.inventory.to_dict()
	var bad: Dictionary = l.move("starter_shield", Vector2i(0, 0), false)
	_check("move onto another item is rejected", bad["reason"] == &"overlap" and bad["blocked_by"] == "starter_blade")
	_check("move out of bounds is rejected", l.move("starter_shield", Vector2i(7, 8), false)["reason"] == &"out_of_bounds")
	_check("move of an unknown id is rejected", l.move("ghost", Vector2i(0, 8), false)["reason"] == &"not_found")
	_check("failed moves leave state unchanged", l.inventory.to_dict() == snapshot)
	_check("blade rotates in place (1x3 -> 3x1)", l.rotate("starter_blade")["ok"] and l.inventory.get_placement("starter_blade")["size"] == [3, 1] and l.is_rotated("starter_blade"))
	_check("rotating doesn't change stats", l.derived() == stats_before)
	_check("rotate back", l.rotate("starter_blade")["ok"] and not l.is_rotated("starter_blade"))
	# The lantern (1x2 at 4,0) rotated would cover (5,0), so place something there first.
	l.place_new("blocker", "bone_charm", Vector2i(5, 0))
	snapshot = l.inventory.to_dict()
	var blocked: Dictionary = l.rotate("starter_lantern")
	_check("blocked rotate reports the blocker", blocked["reason"] == &"overlap" and blocked["blocked_by"] == "blocker")
	_check("blocked rotate changes nothing", l.inventory.to_dict() == snapshot)
	l.move("starter_blade", Vector2i(7, 0), false)
	_check("rotate at the right edge is out of bounds", l.rotate("starter_blade")["reason"] == &"out_of_bounds")
	_check("square item rotates trivially", l.rotate("starter_shield")["ok"] and not l.is_rotated("starter_shield"))
	_check("grid still valid after edits", Inventory.validate(l.inventory.to_dict()).is_empty())


func _test_bonuses_and_durability() -> void:
	var l: RefCounted = _starter_loadout()
	_check("heavy coat equips", l.place_new("coat", "heavy_coat", Vector2i(0, 4))["ok"])
	_check("coat adds End +3, Agi -4", _totals(l) == [11, 2, 8])
	var view: Dictionary = l.attributes()
	_check("attribute view splits base and bonus", view[&"endurance"]["base"] == 5 and view[&"endurance"]["bonus"] == 6 and view[&"agility"]["bonus"] == -3)
	_check("coat: speed 5 and 84 HP", is_equal_approx(l.derived()[&"speed"], 5.0) and is_equal_approx(l.derived()[&"max_hp"], 84.0))
	var removed: Dictionary = l.remove("coat")
	_check("remove returns the record", removed["ok"] and removed["record"]["item_id"] == "heavy_coat")
	_check("removing clears the bonus", _totals(l) == [8, 6, 8])
	_check("remove of missing id", l.remove("coat")["reason"] == &"not_found")
	l.inventory.set_durability("starter_charm", 0)
	_check("0-durability item stays equipped", l.inventory.has_instance("starter_charm"))
	_check("0-durability item gives no bonus", _totals(l) == [8, 6, 5])
	_check("broken item still blocks its cell", l.place_new("x", "bone_charm", Vector2i(3, 0))["reason"] == &"overlap")
	var charm: Dictionary = l.remove("starter_charm")["record"]
	_check("re-placing a broken record keeps durability 0", l.place_record(charm, Vector2i(6, 6), false)["ok"] and l.inventory.get_placement("starter_charm")["durability"] == 0 and _totals(l) == [8, 6, 5])
	l.inventory.set_durability("starter_charm", 1)
	_check("durability 1 restores the bonus", _totals(l) == [8, 6, 8])
	_check("set_durability rejects out of range", not l.inventory.set_durability("starter_charm", 101) and not l.inventory.set_durability("starter_charm", -1))
	var blade: Dictionary = l.remove("starter_blade")["record"]
	_check("re-placing a record rotated", l.place_record(blade, Vector2i(0, 8), true)["ok"] and l.is_rotated("starter_blade") and _totals(l) == [8, 6, 8])
	_check("place_record rejects duplicates", l.place_record(blade, Vector2i(5, 0), false)["reason"] == &"duplicate_id")


func _expected(l: RefCounted) -> Array:
	var sums: Array = [5, 5, 5]
	for p: Dictionary in l.inventory.placements:
		if int(p["durability"]) <= 0:
			continue
		var data: EquipmentData = _registry.get_item(StringName(p["item_id"])) as EquipmentData
		for i: int in 3:
			sums[i] += int(data.attribute_bonuses.get(Stats.ATTRIBUTES[i], 0))
	return sums


func _test_random_edits_stay_consistent() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 3003
	var l: RefCounted = _starter_loadout()
	var items: Array[String] = ["rusted_blade", "grave_shield", "bone_charm", "warden_lantern", "heavy_coat", "swift_boots"]
	var consistent: bool = true
	var valid: bool = true
	var accepted: int = 0
	for step: int in 400:
		var ids: PackedStringArray = l.inventory.instance_ids()
		var roll: int = rng.randi_range(0, 4)
		var result: Dictionary = {}
		var cell: Vector2i = Vector2i(rng.randi_range(-1, 8), rng.randi_range(-1, 9))
		if roll == 0 or ids.is_empty():
			result = l.place_new("r%d" % step, items[rng.randi_range(0, items.size() - 1)], cell, rng.randi_range(0, 1) == 1)
		elif roll == 1:
			result = l.move(ids[rng.randi_range(0, ids.size() - 1)], cell, rng.randi_range(0, 1) == 1)
		elif roll == 2:
			result = l.rotate(ids[rng.randi_range(0, ids.size() - 1)])
		elif roll == 3:
			result = l.remove(ids[rng.randi_range(0, ids.size() - 1)])
		else:
			var id: String = ids[rng.randi_range(0, ids.size() - 1)]
			result = {"ok": l.inventory.set_durability(id, rng.randi_range(0, 2) * 50)}
		if result["ok"]:
			accepted += 1
		if _totals(l) != _expected(l):
			consistent = false
		if not Inventory.validate(l.inventory.to_dict()).is_empty():
			valid = false
	_check("400 random edits: stats always match a from-scratch sum", consistent)
	_check("400 random edits: grid never invalid", valid)
	_check("random edits exercised both outcomes", accepted > 50 and accepted < 400)


func _test_strip() -> void:
	var l: RefCounted = _empty_loadout()
	_check("strip has 3 slots at bottom-left", Strip.SLOT_COUNT == 3 and Strip.HUD_ANCHOR == "bottom_left")
	_check("add consumable", l.add_consumable(0, "c1", "ember_flask")["ok"] and l.strip.slots[0]["item_id"] == "ember_flask")
	_check("occupied slot rejected", l.add_consumable(0, "c2", "minor_tonic")["reason"] == &"slot_occupied")
	_check("bad slot rejected", l.add_consumable(3, "c2", "minor_tonic")["reason"] == &"bad_slot" and l.add_consumable(-1, "c2", "minor_tonic")["reason"] == &"bad_slot")
	_check("equipment cannot go in the strip", l.add_consumable(1, "c2", "bone_charm")["reason"] == &"not_consumable")
	_check("unknown item cannot go in the strip", l.add_consumable(1, "c2", "mystery_rock")["reason"] == &"unknown_item")
	_check("duplicate id rejected", l.add_consumable(1, "c1", "minor_tonic")["reason"] == &"duplicate_id")
	_check("move into empty slot", l.move_consumable(0, 2)["ok"] and l.strip.slots[0] == null and l.strip.slots[2]["instance_id"] == "c1")
	l.add_consumable(0, "c3", "minor_tonic")
	_check("move swaps two full slots", l.move_consumable(0, 2)["ok"] and l.strip.slots[0]["instance_id"] == "c1" and l.strip.slots[2]["instance_id"] == "c3")
	_check("moving an empty slot rejected", l.move_consumable(1, 0)["reason"] == &"slot_empty")
	_check("strip edits don't touch attributes", _totals(l) == [5, 5, 5])
	_check("pickup in the strip is marked with the run", l.strip.slots[0]["origin"]["run_id"] == "run-test")


func _wheel(l: RefCounted, enemy_id: StringName = &"enemy_light_test", seed_value: int = 7, mode: StringName = CombatWheelController.MODE_TOWER) -> CombatWheelController:
	var members: Array[CombatantState] = [l.make_combatant()]
	var enemies: Array[EnemyData] = [_registry.get_item(enemy_id) as EnemyData]
	var cards: Array[CardData] = []
	for i: int in 10:
		cards.append(_registry.get_item(&"gw_strike") as CardData)
	var session: CombatSession = CombatSession.new()
	session.defer_enemy_turns = true
	session.setup(_registry, members, enemies, cards, seed_value, mode == CombatWheelController.MODE_TOWER)
	var c: CombatWheelController = CombatWheelController.new()
	c.setup(session, mode, l.strip)
	return c


func _test_item_action_uses_loadout_strip() -> void:
	var l: RefCounted = _starter_loadout()
	var c: CombatWheelController = _wheel(l)
	var warden: CombatantState = c.session.party.members[0]
	warden.take_damage(30.0)
	var hp: float = warden.hp
	_check("Item action available with the starter strip", c.action_info(&"item")["enabled"])
	_check("item menu lists the loadout's consumables", c.select_action(&"item")["ok"] and c.item_options()[0]["usable"] and c.item_options()[2]["usable"])
	_check("Minor Tonic heals 12", c.select_item(0)["ok"] and is_equal_approx(warden.hp, hp + 12.0))
	_check("used consumable is gone from the loadout strip", l.strip.slots[0] == null and l.strip.instance_ids().size() == 2)
	c.settle_all()
	c.select_action(&"item")
	_check("empty slot rejected in combat", c.select_item(0)["reason"] == &"slot_empty")
	var empty: RefCounted = _empty_loadout()
	_check("empty strip: Item disabled", _wheel(empty).select_action(&"item")["reason"] == &"no_consumables")


func _test_combat_reads_derived_stats() -> void:
	var l: RefCounted = _starter_loadout()
	var warden: CombatantState = l.make_combatant()
	_check("combatant max HP comes from Endurance", is_equal_approx(warden.max_hp(), 72.0) and is_equal_approx(warden.hp, 72.0))
	_check("combatant speed comes from Agility", is_equal_approx(warden.speed(), 9.0))
	_check("combatant crit carried from Luck", is_equal_approx(warden.get_stat(&"crit_rate"), 0.08))
	var c: CombatWheelController = _wheel(l)
	_check("speed 9 vs enemy 6: Warden acts first", c.session.is_player_turn() and c.session.log_lines.size() == 1)
	l.place_new("coat", "heavy_coat", Vector2i(0, 4))
	var slow: CombatWheelController = _wheel(l)
	_check("heavy coat -> speed 5: enemy acts first", slow.session.log_lines.size() > 1 and String(slow.session.log_lines[1]).begins_with("Placeholder Light Enemy") and is_equal_approx(slow.session.party.members[0].speed(), 5.0))
	_check("heavy coat -> 84 HP in combat", is_equal_approx(slow.session.party.members[0].max_hp(), 84.0))
	l.inventory.set_durability("coat", 0)
	_check("broken coat gives back speed 9", _wheel(l).session.log_lines.size() == 1)
	_check("each fight gets a fresh combatant", l.make_combatant() != l.make_combatant())


func _test_starter_kit_wins_demo_fights() -> void:
	var enemy_ids: Array[StringName] = []
	for floor_path: String in DirAccess.get_files_at("res://content/floors"):
		if floor_path.ends_with(".tres") or floor_path.ends_with(".tres.remap"):
			var floor_data: Resource = load("res://content/floors/" + floor_path.trim_suffix(".remap"))
			if floor_data != null and "enemy_id" in floor_data and not enemy_ids.has(floor_data.enemy_id):
				enemy_ids.append(floor_data.enemy_id)
	_check("found at least one demo floor enemy", not enemy_ids.is_empty())
	for enemy_id: StringName in enemy_ids:
		var c: CombatWheelController = _wheel(_starter_loadout(), enemy_id)
		for turn: int in 60:
			if c.session.outcome != &"":
				break
			c.settle_all()
			if c.state != S.CHOOSE_ACTION:
				continue
			var warden: CombatantState = c.session.party.members[0]
			if warden.hp < warden.max_hp() * 0.3:
				c.select_action(&"guard")
			else:
				c.select_action(&"strike")
			c.settle_all()
		_check("starter kit beats %s with Strike/Guard only (no drops, no items)" % enemy_id, c.session.outcome == &"victory")


func _test_flee_chance() -> void:
	_check("flee: baseline Agility 5 -> 50%", is_equal_approx(Stats.flee_chance(5), 0.5))
	_check("flee: +3% per Agility above 5", is_equal_approx(Stats.flee_chance(6), 0.53) and is_equal_approx(Stats.flee_chance(10), 0.65))
	_check("flee: below baseline lowers it (Agility 0 -> 35%)", is_equal_approx(Stats.flee_chance(0), 0.35) and is_equal_approx(Stats.flee_chance(-20), 0.35))
	_check("flee: clamped at 90%", is_equal_approx(Stats.flee_chance(50), 0.9) and is_equal_approx(Stats.flee_chance(19), 0.9))
	var within: bool = true
	for agility: int in range(-50, 51):
		var chance: float = Stats.flee_chance(agility)
		within = within and chance >= Stats.FLEE_MIN_CHANCE and chance <= Stats.FLEE_MAX_CHANCE
	_check("flee: always within 10-90%", within)
	_check("flee: speed 8 -> 50%, speed 9 -> 53%", is_equal_approx(Stats.flee_chance_for_speed(8.0), 0.5) and is_equal_approx(Stats.flee_chance_for_speed(9.0), 0.53))
	_check("flee: derived stats include the chance", is_equal_approx(_starter_loadout().derived()[&"flee_chance"], 0.53))
	var starter: CombatWheelController = _wheel(_starter_loadout())
	_check("wheel shows the starter flee chance (53%)", is_equal_approx(float(starter.action_info(&"flee")["chance"]), 0.53))
	var fast: RefCounted = _starter_loadout()
	fast.place_new("boots", "swift_boots", Vector2i(6, 8))
	_check("swift boots raise it to 59%", is_equal_approx(float(_wheel(fast).action_info(&"flee")["chance"]), 0.59))
	# Both outcomes, deterministic per seed.
	var fail_seed: int = -1
	var success_seed: int = -1
	var successes: int = 0
	for seed_value: int in range(1, 201):
		var c: CombatWheelController = _wheel(_starter_loadout(), &"enemy_light_test", seed_value)
		c.select_action(&"flee")
		if c.session.outcome == &"fled":
			successes += 1
			if success_seed < 0:
				success_seed = seed_value
		elif fail_seed < 0:
			fail_seed = seed_value
	_check("flee: some seeds fail and some succeed", fail_seed > 0 and success_seed > 0)
	_check("flee: success rate over 200 seeds is near 53%", successes > 80 and successes < 132)
	var a: CombatWheelController = _wheel(_starter_loadout(), &"enemy_light_test", 42)
	var b: CombatWheelController = _wheel(_starter_loadout(), &"enemy_light_test", 42)
	a.select_action(&"flee")
	b.select_action(&"flee")
	_check("flee: same seed gives the same roll", a.session.last_flee == b.session.last_flee and a.session.outcome == b.session.outcome)
	if fail_seed > 0:
		var f: CombatWheelController = _wheel(_starter_loadout(), &"enemy_light_test", fail_seed)
		var hp: float = f.session.party.members[0].hp
		_check("failed flee is accepted as an action", f.select_action(&"flee")["ok"])
		_check("failed flee logs 'Flee failed (53%).'", f.session.log_lines.has("Flee failed (53%).") and f.current_event["label"] == "Flee failed")
		_check("failed flee keeps the fight going, no forfeit", f.session.outcome == &"" and not f.session.rewards_forfeited and not f.session.last_flee["success"])
		f.settle_all()
		_check("failed flee uses the turn: the enemy acts", f.session.party.members[0].hp < hp and f.state == S.CHOOSE_ACTION)
	if success_seed > 0:
		var w: CombatWheelController = _wheel(_starter_loadout(), &"enemy_light_test", success_seed)
		w.select_action(&"flee")
		w.settle_all()
		_check("successful flee: fled, rewards forfeited, fight ended", w.session.outcome == &"fled" and w.session.rewards_forfeited and w.state == S.ENDED)
		_check("successful flee logs its chance", w.session.log_lines.any(func(line: String) -> bool: return line.contains("flees (53%)")))
	var crypt: CombatWheelController = _wheel(_empty_loadout(), &"enemy_light_test", 7, CombatWheelController.MODE_CRYPT)
	_check("flee still rejected in the Crypt", crypt.select_action(&"flee")["reason"] == &"flee_crypt" and crypt.session.last_flee.is_empty())


func _test_tooltips_and_aquarium() -> void:
	var l: RefCounted = _starter_loadout()
	l.place_new("boots", "swift_boots", Vector2i(6, 8))
	var t: Dictionary = l.tooltip("starter_blade")
	_check("tooltip has the core fields", t["title"] == "Placeholder Rusted Blade" and t["kind"] == "equipment" and t["size"] == Vector2i(1, 3) and t["placeholder"])
	_check("tooltip lists bonuses", t["bonuses"].size() == 1 and t["bonuses"][0]["attribute"] == &"agility" and t["bonuses"][0]["amount"] == 1)
	_check("tooltip durability and status", t["durability"] == 100 and t["max_durability"] == 100 and t["bonus_active"] and t["status"] == "Equipped")
	_check("tooltip origin: starter kit", t["origin"] == "starter kit")
	_check("tooltip origin: pickup this run", l.tooltip("boots")["origin"] == "picked up this run")
	l.move("starter_blade", Vector2i(5, 4), true)
	_check("tooltip shows rotation", l.tooltip("starter_blade")["rotated"] and l.tooltip("starter_blade")["size"] == Vector2i(3, 1))
	l.inventory.set_durability("starter_shield", 0)
	var broken: Dictionary = l.tooltip("starter_shield")
	_check("broken tooltip says no bonus", not broken["bonus_active"] and String(broken["status"]).begins_with("Broken"))
	_check("tooltip of a missing id is empty", l.tooltip("nope").is_empty())
	var st: Dictionary = l.strip_tooltip(2)
	_check("strip tooltip", st["title"] == "Smoke Vial" and st["kind"] == "consumable" and st["effect"] == "block 8")
	_check("empty strip tooltip", l.strip_tooltip(5).is_empty())
	var snapshot: Dictionary = l.inventory.to_dict()
	_check("Aquarium rejects equipment", l.place_in_aquarium("bone_charm")["reason"] == &"aquarium_inert")
	_check("Aquarium rejects consumables", l.place_in_aquarium("minor_tonic")["reason"] == &"aquarium_inert")
	_check("Aquarium message says no function", String(l.place_in_aquarium("x")["message"]).contains("no function"))
	_check("Aquarium tooltip", l.aquarium_tooltip()["kind"] == "aquarium" and l.aquarium_tooltip()["placeholder"])
	_check("Aquarium holds no data", l.inventory.to_dict() == snapshot and not l.inventory.to_dict().has("aquarium"))


func _test_mode_boundaries() -> void:
	var tower: RefCounted = Tower.new_run("3003")
	var tl: RefCounted = Loadout.new()
	tl.setup(_registry, tower.inventory, tower.consumables, tower.current_run_id(), 1)
	_check("tower starter kit fits", StarterKit.apply(tl).is_empty())
	_check("loadout edits write into TowerState", tower.inventory.placements.size() == 4 and tower.consumables.instance_ids().size() == 3)
	tl.place_new("coat", "heavy_coat", Vector2i(0, 4))
	tl.add_consumable(0, "flask", "ember_flask") # slot 0 occupied by tonic -> rejected
	tower.consumables.use(0)
	_check("pickup consumable into freed slot", tl.add_consumable(0, "flask", "ember_flask")["ok"])
	_check("tower state stays valid", Tower.validate(tower.to_dict()).is_empty())
	var crypt: RefCounted = Crypt.new_run("3005", Profile.new())
	var cl: RefCounted = Loadout.new()
	cl.setup(_registry, crypt.inventory, crypt.consumables, crypt.current_run_id(), 1)
	_check("crypt state valid", Crypt.validate(crypt.to_dict()).is_empty())
	_check("Crypt run starts with an empty grid", crypt.inventory.placements.is_empty())
	_check("Crypt run starts with an empty strip", crypt.consumables.instance_ids().is_empty())
	_check("Crypt stats are the base 5/5/5", _totals(cl) == [5, 5, 5] and is_equal_approx(cl.derived()[&"max_hp"], 60.0))
	cl.place_new("crypt_boots", "swift_boots", Vector2i(0, 0))
	_check("Crypt edits don't touch the Tower", tower.inventory.placements.size() == 5 and not tower.inventory.has_instance("crypt_boots"))
	_check("Tower stats unaffected by Crypt", _totals(tl) == [11, 2, 8])
	tower.end_session("death")
	_check("death drops this run's pickups", not tower.inventory.has_instance("coat") and not tower.consumables.instance_ids().has("flask"))
	_check("death keeps the starter kit", tower.inventory.placements.size() == 4)
	_check("death durability penalty keeps bonuses (50 > 0)", tower.inventory.placements.all(func(p: Dictionary) -> bool: return int(p["durability"]) == 50))
	_check("stats recompute after death", _totals(tl) == [8, 6, 8])
	cl.place_new("crypt_boots2", "swift_boots", Vector2i(0, 2))
	_check("crypt state valid after edits", Crypt.validate(crypt.to_dict()).is_empty())


func _test_round_trip() -> void:
	var tower: RefCounted = Tower.new_run("3004")
	var l: RefCounted = Loadout.new()
	l.setup(_registry, tower.inventory, tower.consumables, tower.current_run_id(), 1)
	StarterKit.apply(l)
	l.move("starter_shield", Vector2i(5, 6), false)
	l.rotate("starter_blade")
	l.place_new("boots", "swift_boots", Vector2i(0, 8))
	l.inventory.set_durability("starter_charm", 0)
	var data: Dictionary = tower.to_dict()
	var restored: RefCounted = Tower.from_dict(JSON.parse_string(JSON.stringify(data)))
	_check("tower round-trips through JSON", restored != null)
	if restored == null:
		return
	var rl: RefCounted = Loadout.new()
	rl.setup(_registry, restored.inventory, restored.consumables, restored.current_run_id(), 1)
	_check("restored placements match", restored.inventory.to_dict() == tower.inventory.to_dict())
	_check("restored stats match", rl.derived() == l.derived() and _totals(rl) == _totals(l))
	_check("restored rotation is still detected", rl.is_rotated("starter_blade"))
	_check("restored broken item still gives no bonus", _totals(rl)[2] == 5)


func _point(scene: Node, cell: Vector2i) -> Vector2:
	return scene.GRID_ORIGIN + (Vector2(cell) + Vector2(0.5, 0.5)) * scene.CELL


func _test_debug_scene() -> void:
	var scene: Node = (load("res://scenes/debug/inventory_debug.tscn") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	_check("debug scene starts in the Tower with the starter kit", scene.mode == "tower" and scene.loadout.inventory.placements.size() == 4)
	_check("debug stash has pickups", scene.stash.size() == 4)
	# Drag the heavy coat from the stash into the grid.
	var coat_index: int = scene.stash.find_custom(func(e: Dictionary) -> bool: return e["item_id"] == "heavy_coat")
	var coat_rect: Rect2 = scene.stash_layout()[coat_index]
	_check("begin drag on a stash item", scene.begin_drag(coat_rect.position + Vector2(4, 4)))
	var target: Vector2 = _point(scene, Vector2i(0, 4))
	_check("preview says it fits", scene.preview_result(target)["ok"])
	_check("drop equips the coat", scene.end_drag(target)["ok"] and scene.loadout.inventory.get_placement(scene.loadout.item_at(Vector2i(0, 4)))["item_id"] == "heavy_coat")
	_check("stats change after the drop", _totals(scene.loadout) == [11, 2, 8])
	_check("stash shrinks", scene.stash.size() == 3)
	var coat_id: String = scene.loadout.item_at(Vector2i(0, 4))
	# Drag it onto the shield: overlap.
	scene.begin_drag(_point(scene, Vector2i(0, 4)))
	var overlap: Dictionary = scene.end_drag(_point(scene, Vector2i(1, 0)))
	_check("drag onto another item is rejected with a reason", overlap["reason"] == &"overlap")
	_check("rejected drag leaves the coat in place", scene.loadout.item_at(Vector2i(0, 4)) == coat_id)
	# Drag near the right edge: out of bounds.
	scene.begin_drag(_point(scene, Vector2i(0, 4)))
	_check("out of bounds drop rejected", scene.end_drag(_point(scene, Vector2i(7, 8)))["reason"] == &"out_of_bounds")
	# Rotate while dragging (2x3 -> 3x2), then drop.
	scene.begin_drag(_point(scene, Vector2i(0, 4)))
	scene.rotate_drag()
	_check("rotated drag drops", scene.end_drag(_point(scene, Vector2i(3, 6)))["ok"] and scene.loadout.is_rotated(coat_id))
	_check("rotation keeps stats", _totals(scene.loadout) == [11, 2, 8])
	# R on a hovered item.
	var p: Dictionary = scene.loadout.inventory.get_placement(coat_id)
	var coat_point: Vector2 = _point(scene, Vector2i(int(p["cell"][0]), int(p["cell"][1])))
	_check("R on the hovered coat rotates it back", scene.rotate_hovered(coat_point)["ok"] and not scene.loadout.is_rotated(coat_id))
	# B breaks and repairs.
	scene.toggle_broken_hovered(coat_point)
	_check("B breaks the hovered item: bonus gone", _totals(scene.loadout) == [8, 6, 8])
	scene.toggle_broken_hovered(coat_point)
	_check("B again repairs it", _totals(scene.loadout) == [11, 2, 8])
	# Aquarium.
	scene.begin_drag(coat_point)
	_check("drop on the Aquarium is rejected", scene.end_drag(scene.AQUARIUM_ORIGIN + Vector2(10, 10))["reason"] == &"aquarium_inert" and scene.loadout.inventory.has_instance(coat_id))
	# Drop outside everything snaps back.
	scene.begin_drag(coat_point)
	_check("drop outside the grid snaps back", scene.end_drag(Vector2(620, 620))["reason"] == &"cancelled" and scene.loadout.inventory.has_instance(coat_id))
	# Cancel.
	scene.begin_drag(coat_point)
	scene.cancel_drag()
	_check("cancel ends the drag", not scene.is_dragging())
	# Unequip to the stash.
	scene.begin_drag(coat_point)
	_check("drop on the stash unequips", scene.end_drag(scene.STASH_ORIGIN + Vector2(170, 250))["ok"] and not scene.loadout.inventory.has_instance(coat_id))
	_check("unequip removes the bonus", _totals(scene.loadout) == [8, 6, 8] and scene.stash.size() == 4)
	# Consumables.
	var strip_point: Vector2 = scene._strip_rect(0).get_center()
	var strip_point_2: Vector2 = scene._strip_rect(2).get_center()
	scene.begin_drag(strip_point)
	_check("consumable dropped on the grid is rejected", scene.end_drag(_point(scene, Vector2i(6, 6)))["reason"] == &"not_equipment")
	var first: String = scene.loadout.strip.slots[0]["instance_id"]
	scene.begin_drag(strip_point)
	_check("consumable drags between strip slots (swap)", scene.end_drag(strip_point_2)["ok"] and scene.loadout.strip.slots[2]["instance_id"] == first)
	var boot_index: int = scene.stash.find_custom(func(e: Dictionary) -> bool: return e["item_id"] == "swift_boots")
	scene.begin_drag(scene.stash_layout()[boot_index].position + Vector2(4, 4))
	_check("equipment dropped on the strip is rejected", scene.end_drag(strip_point)["reason"] == &"not_consumable")
	# Crypt mode.
	scene.new_crypt_run()
	_check("Crypt mode: empty grid and strip", scene.mode == "crypt" and scene.loadout.inventory.placements.is_empty() and scene.loadout.strip.instance_ids().is_empty())
	_check("Crypt mode: Tower kept its kit", scene.tower.inventory.placements.size() == 4)
	scene.reset_tower()
	_check("reset Tower restores the starter kit", scene.mode == "tower" and _totals(scene.loadout) == [8, 6, 8])
	# Test fight.
	scene.open_test_fight()
	await process_frame
	var panel: Control = scene.combat_panel()
	_check("test fight panel opens", panel != null)
	if panel != null:
		var warden: CombatantState = panel._session.party.members[0]
		_check("test fight uses loadout max HP", is_equal_approx(warden.max_hp(), 72.0))
		_check("test fight uses the loadout strip", panel._controller.strip == scene.loadout.strip)
		var flee_button: Array = panel._action_row.get_children().filter(func(n: Node) -> bool: return n is Button and (n as Button).text.begins_with("6 Flee"))
		_check("debug wheel label shows '6 Flee (53%)'", flee_button.size() == 1 and (flee_button[0] as Button).text.begins_with("6 Flee (53%)"))
		warden.take_damage(20.0)
		panel._controller.select_action(&"item")
		panel._controller.select_item(0)
		_check("consumable used in the fight leaves the inventory strip", scene.loadout.strip.slots[0] == null)
	scene.close_test_fight()
	await process_frame
	_check("test fight closes", scene.combat_panel() == null)
	scene.queue_free()
	await process_frame
