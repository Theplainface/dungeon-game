extends RefCounted

## D05 mana-mutated insects: the Tower's mobile enemies (placeholder stats, not balance).
##
## Movement is turn-based on the floor grid: insects act once after every player step, so
## nothing moves while the game is paused, a menu is open or a fight is running.
## Scoped state list (D-076). There is no stalking, calling for help or fleeing:
##   idle    stands on its home cell (beetles; the boss always)
##   patrol  walks back and forth between two cells of its room (mites, wasps)
##   chase   saw the player: steps toward them along the shortest path
##   return  lost the player (or the player fled from it): walks home, then idles/patrols
## Perception: the player is within `sense` steps (Manhattan) and reachable in sense + 2 steps.
## Disengage: chase stops when the player is more than sense + 3 steps away, or the insect is
## more than LEASH steps from home. After a successful Flee the insect returns home and
## ignores the player for FLEE_COOLDOWN steps.
## Contact: when an insect steps onto the player (or the player onto it) a D02 fight starts.

const IDLE: String = "idle"
const PATROL: String = "patrol"
const CHASE: String = "chase"
const RETURN: String = "return"
const STATES: Array[String] = [IDLE, PATROL, CHASE, RETURN]

const LEASH: int = 8
const FLEE_COOLDOWN: int = 4
const BOSS_TYPE: String = "brood_matron"
const BOSS_ENCOUNTER_ID: String = "boss"

## move_every: 1 = moves every player step, 2 = every other step.
const TYPES: Dictionary = {
	"mana_mite": {"name": "Mana Mite", "behaviour": PATROL, "sense": 3, "move_every": 1, "hp": 14.0, "speed": 7.0,
		"actions": [["bite", "Bite", "damage", 4.0], ["skitter", "Skitter", "block", 3.0]]},
	"shell_beetle": {"name": "Shell Beetle", "behaviour": IDLE, "sense": 2, "move_every": 2, "hp": 24.0, "speed": 4.0,
		"actions": [["ram", "Ram", "damage", 6.0], ["harden", "Harden", "block", 6.0]]},
	"glass_wasp": {"name": "Glass Wasp", "behaviour": PATROL, "sense": 4, "move_every": 1, "hp": 12.0, "speed": 10.0,
		"actions": [["sting", "Sting", "damage", 5.0], ["hover", "Hover", "block", 2.0]]},
	"brood_matron": {"name": "Brood Matron", "behaviour": IDLE, "sense": 0, "move_every": 0, "hp": 46.0, "speed": 6.0, "boss": true,
		"actions": [["lash", "Lash", "damage", 6.0], ["carapace", "Carapace", "block", 6.0], ["rend", "Rend", "damage", 9.0]]},
}

## Extra max HP per floor above 1 (placeholder difficulty curve).
const HP_PER_FLOOR: float = 1.0


static func types_for_floor(floor_index: int) -> Array[String]:
	if floor_index >= 10:
		return ["mana_mite", "glass_wasp"]
	if floor_index <= 2:
		return ["mana_mite"]
	if floor_index <= 4:
		return ["mana_mite", "shell_beetle"]
	return ["mana_mite", "shell_beetle", "glass_wasp"]


static func behaviour(type_id: String) -> String:
	return TYPES[type_id]["behaviour"]


static func display_name(type_id: String) -> String:
	return TYPES[type_id]["name"]


## Builds the D02 EnemyData in code (placeholder; D07 may move these to content/enemies).
static func make_enemy_data(type_id: String, floor_index: int) -> EnemyData:
	var info: Dictionary = TYPES[type_id]
	var data: EnemyData = EnemyData.new()
	data.id = StringName("tower_" + type_id)
	data.display_name = info["name"]
	data.tier = &"boss" if info.get("boss", false) else &"light"
	var hp: float = float(info["hp"])
	if not info.get("boss", false):
		hp += HP_PER_FLOOR * float(maxi(floor_index - 1, 0))
	data.base_stats = {&"max_hp": hp, &"speed": float(info["speed"])}
	var actions: Array[EnemyAction] = []
	for entry: Array in info["actions"]:
		var action: EnemyAction = EnemyAction.new()
		action.id = StringName(entry[0])
		action.display_name = entry[1]
		action.target = &"self" if entry[2] == "block" else &"opponent"
		var effect: EffectData = EffectData.new()
		effect.kind = StringName(entry[2])
		effect.amount = entry[3]
		action.effect = effect
		actions.append(action)
	data.actions = actions
	return data


## Fresh runtime record for a generated spawn (saved inside the recovery snapshot's "floor").
static func spawn_runtime(spawn: Dictionary) -> Dictionary:
	return {"id": spawn["id"], "type": spawn["type"], "cell": spawn["cell"], "state": behaviour(spawn["type"]), "patrol_index": 0, "cooldown": 0, "attempts": 0}


## One insect turn. `passable` decides which cells it may stand on; `occupied` holds other
## insects' cells. Returns true when it stepped onto the player (contact).
static func act(enemy: Dictionary, spawn: Dictionary, player: Vector2i, step: int, passable: Callable, occupied: Dictionary) -> bool:
	var info: Dictionary = TYPES[enemy["type"]]
	var cell: Vector2i = enemy["cell"]
	var home: Vector2i = spawn["patrol"][0]
	var sense: int = int(info["sense"])
	if int(enemy["cooldown"]) > 0:
		enemy["cooldown"] = int(enemy["cooldown"]) - 1
	var to_player: Array[Vector2i] = []
	var sees: bool = false
	if sense > 0 and int(enemy["cooldown"]) == 0 and _manhattan(cell, player) <= sense:
		to_player = path(cell, player, passable, occupied, sense + 2)
		sees = not to_player.is_empty()
	match String(enemy["state"]):
		IDLE, PATROL:
			if sees:
				enemy["state"] = CHASE
		CHASE:
			if int(enemy["cooldown"]) > 0 or _manhattan(cell, player) > sense + 3 or _manhattan(cell, home) > LEASH:
				enemy["state"] = RETURN
			elif to_player.is_empty():
				to_player = path(cell, player, passable, occupied, sense + 4)
				if to_player.is_empty():
					enemy["state"] = RETURN
		RETURN:
			if sees:
				enemy["state"] = CHASE
			elif cell == home:
				enemy["state"] = behaviour(enemy["type"])
	var move_every: int = int(info["move_every"])
	if move_every <= 0 or step % move_every != 0:
		return false
	var target: Vector2i = cell
	match String(enemy["state"]):
		CHASE:
			target = player
		RETURN:
			target = home
		PATROL:
			var points: Array = spawn["patrol"]
			if points.size() > 1:
				var goal: Vector2i = points[int(enemy["patrol_index"])]
				if cell == goal:
					enemy["patrol_index"] = (int(enemy["patrol_index"]) + 1) % points.size()
					goal = points[int(enemy["patrol_index"])]
				target = goal
	if target == cell:
		return false
	var route: Array[Vector2i] = path(cell, target, passable, occupied, 40)
	if route.is_empty():
		return false
	var next: Vector2i = route[0]
	if next == player:
		return true
	if occupied.has(next):
		return false
	occupied.erase(cell)
	occupied[next] = true
	enemy["cell"] = next
	return false


## Shortest path (excluding `from`, including `to`) of at most `limit` steps, or [] if none.
## `to` may be an occupied cell (the player); other occupied cells are avoided.
static func path(from: Vector2i, to: Vector2i, passable: Callable, occupied: Dictionary, limit: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if from == to:
		return result
	var came: Dictionary = {from: from}
	var frontier: Array[Vector2i] = [from]
	var depth: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not frontier.is_empty() and depth < limit:
		depth += 1
		var next_frontier: Array[Vector2i] = []
		for cell: Vector2i in frontier:
			for dir: Vector2i in dirs:
				var next: Vector2i = cell + dir
				if came.has(next):
					continue
				if next != to and (occupied.has(next) or not passable.call(next)):
					continue
				if next == to and not passable.call(next):
					continue
				came[next] = cell
				if next == to:
					var walk: Vector2i = to
					while walk != from:
						result.push_front(walk)
						walk = came[walk]
					return result
				next_frontier.append(next)
		frontier = next_frontier
	return result


static func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)
