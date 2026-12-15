extends RefCounted

## D05 headless bot: proves a climb is completable from the starter kit (no drops needed).
## It ignores events, secrets and loot, never flees, walks the shortest hazard-free route
## (lever, then stairs; on floor 10 the boss, then the teleporter) and fights every insect
## that reaches it. Combat policy: drink a Minor Tonic below 40% HP, else play a damage card
## from the hand (preferring one that matches the wheel tile), else Strike. Against a
## telegraphed hit of 8+ it plays Headstone (block 10) if it holds one.

const Insects = preload("res://scripts/tower/tower_insects.gd")
const MAX_ACTIONS: int = 20000


static func climb(run: RefCounted, use_items: bool = true) -> Dictionary:
	var report: Dictionary = {"ok": false, "floors": 0, "fights": 0, "steps": 0, "min_hp": run.tower.hp, "reason": "", "hp_by_floor": []}
	var actions: int = 0
	var fights_seen: int = 0
	while actions < MAX_ACTIONS:
		actions += 1
		var mode: String = run.mode()
		if not run.last_end.is_empty() and run.last_end["reason"] == "death":
			report["reason"] = "died on floor %d" % (report["floors"] + 1)
			report["fights"] = fights_seen
			return report
		match mode:
			"home":
				if not run.climb_from_home()["ok"]:
					report["reason"] = "could not leave home"
					return report
			"teleporter":
				report["ok"] = true
				report["floors"] = 10
				report["fights"] = fights_seen
				return report
			"combat":
				if run.fight.inputs.is_empty() and run.fight.controller.state != CombatWheelController.State.RESOLVING:
					fights_seen += 1
				combat_step(run, use_items)
				report["min_hp"] = mini(report["min_hp"], run.fight.player_hp() if run.fight != null else run.tower.hp)
			"floor":
				var before: int = run.floor_index()
				if not floor_step(run):
					report["reason"] = "stuck on floor %d" % run.floor_index()
					return report
				report["steps"] += 1
				if run.mode() == "floor" and run.floor_index() != before:
					report["floors"] = run.floor_index() - 1
					report["hp_by_floor"].append(run.tower.hp)
		report["min_hp"] = mini(report["min_hp"], run.tower.hp)
	report["fights"] = fights_seen
	report["reason"] = "too many actions"
	return report


static func goal(run: RefCounted) -> Vector2i:
	var floor: Dictionary = run.floor
	if not floor["boss"].is_empty():
		if run.teleporter_open():
			return floor["teleporter"]
		return floor["boss"]["cell"]
	return floor["slope"] if run.lever_pulled() else floor["lever"]


static func floor_step(run: RefCounted) -> bool:
	var target: Vector2i = goal(run)
	var hazards: Dictionary = {}
	for hazard: Dictionary in run.floor["hazards"]:
		hazards[hazard["cell"]] = true
	var passable: Callable = func(cell: Vector2i) -> bool:
		return run.is_walkable(cell) and not hazards.has(cell)
	var route: Array[Vector2i] = Insects.path(run.player_cell(), target, passable, {}, 400)
	if route.is_empty():
		return false
	var delta: Vector2i = route[0] - run.player_cell()
	var dir: int = run.DIR_VECTORS.find(delta)
	return run.move(dir)["ok"]


static func combat_step(run: RefCounted, use_items: bool = true) -> void:
	var controller: CombatWheelController = run.fight.controller
	match controller.state:
		CombatWheelController.State.RESOLVING:
			controller.settle_all()
		CombatWheelController.State.ENDED:
			run.finish_fight()
		CombatWheelController.State.DISCARD_OVERFLOW:
			run.combat_input("discard_overflow", 0)
		CombatWheelController.State.CHOOSE_ACTION:
			_choose(run, use_items)
		_:
			run.combat_input("cancel")
	if run.fight != null:
		run.fight.controller.settle_all()


static func _choose(run: RefCounted, use_items: bool) -> void:
	var player: CombatantState = run.fight.player()
	if use_items and player.hp < player.max_hp() * 0.4:
		for option: Dictionary in run.fight.controller.item_options():
			if option["usable"] and option["item_id"] == "minor_tonic":
				run.combat_input("select_action", "item")
				return _item(run, option["slot"])
	var threat: float = 0.0
	for intent: Dictionary in run.fight.controller.enemy_intents():
		if intent["alive"] and intent["kind"] == "damage":
			threat += float(intent["amount"])
	if threat >= 8.0:
		for option: Dictionary in run.fight.controller.hand_options():
			if option["playable"] and option["card_id"] == "gw_headstone":
				run.combat_input("select_action", "hand")
				run.combat_input("select_card", option["index"])
				return
	var best: int = -1
	for option: Dictionary in run.fight.controller.hand_options():
		if option["playable"] and option["needs_target"]:
			if best < 0 or option["matches_tile"]:
				best = option["index"]
	if best >= 0:
		run.combat_input("select_action", "hand")
		run.combat_input("select_card", best)
		return
	run.combat_input("select_action", "strike")


static func _item(run: RefCounted, slot: int) -> void:
	run.combat_input("select_item", slot)
