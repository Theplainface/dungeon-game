extends RefCounted

## D06 bounded multi-path floor generator. A floor is a pure function of
## (run_seed, floor_index, generation_version), so it never depends on the route
## taken and a saved run regenerates exactly the same floors.
##
## Shape (bounded): 3 lanes x DEPTH columns of rooms. Every room links straight
## ahead; some rooms also link diagonally to a neighbouring lane, which creates
## internal path choices. The last column always leads to the floor's terminal
## room: the three-mouth fork (floors 1-9) or the Crypt boss (floor 10).
## Floor 1 additionally starts at a three-mouth gate ("f1_gate").
##
## Room kinds: combat, event, mystery, shop (closed, D-091), boss, fork.

const Content = preload("res://scripts/crypt/crypt_gauntlet_content.gd")

const FLOOR_COUNT: int = 10
const LANES: int = 3
const MOUTHS: int = 3
const DIAGONAL_CHANCE: float = 0.4
const MIN_DIAGONALS: int = 2
const SHOP_FLOORS: Array[int] = [3, 6, 9]
const MYSTERIES_PER_FLOOR: int = 2

## Hidden-information omens (D-093). Each mouth shows one omen for the first room
## behind it. Every omen fits at least two kinds, so an omen never names the room.
const OMENS: Dictionary = {
	"scratching": {"text": "Scratching in the dark", "kinds": ["combat", "mystery"]},
	"whispers": {"text": "Faint whispers", "kinds": ["event", "mystery"]},
	"chill": {"text": "A cold draft", "kinds": ["combat", "event"]},
	"bell": {"text": "A small bell, far off", "kinds": ["shop", "event"]},
}
const KIND_OMENS: Dictionary = {
	"combat": ["scratching", "chill"],
	"event": ["whispers", "chill", "bell"],
	"mystery": ["scratching", "whispers"],
	"shop": ["bell"],
}


static func depth_for(floor_index: int) -> int:
	return 3 if floor_index <= 4 else 4


static func combat_count_for(floor_index: int) -> int:
	if floor_index <= 4:
		return 4
	return 5


static func floor_seed(run_seed: String, floor_index: int, generation_version: int) -> int:
	return ("crypt_d06:%s:%d:%d" % [run_seed, generation_version, floor_index]).hash()


static func room_id(floor_index: int, lane: int, depth: int) -> String:
	return "f%d_l%d_d%d" % [floor_index, lane, depth]


static func terminal_id(floor_index: int) -> String:
	return "f10_boss" if floor_index == FLOOR_COUNT else "f%d_fork" % floor_index


## Returns {floor_index, depth, rooms: {id: room}, entries: [lane-0..2 entry ids], terminal}.
## room = {id, kind, lane, depth, next: [ids], content (enemy ids / event id / mystery id / shop id)}.
static func generate(run_seed: String, floor_index: int, generation_version: int = 1) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = floor_seed(run_seed, floor_index, generation_version)
	var depth: int = depth_for(floor_index)
	var kinds: Array[String] = _kind_bag(floor_index, depth, rng)
	var events: Array[String] = Content.event_ids()
	_shuffle(events, rng)
	var mysteries: Array[String] = Content.mystery_ids()
	_shuffle(mysteries, rng)
	var rooms: Dictionary = {}
	var event_cursor: int = 0
	var mystery_cursor: int = 0
	for depth_index: int in depth:
		for lane: int in LANES:
			var kind: String = kinds[depth_index * LANES + lane]
			var content: Variant = null
			match kind:
				"combat":
					content = _encounter(floor_index, rng)
				"event":
					content = events[event_cursor % events.size()]
					event_cursor += 1
				"mystery":
					content = mysteries[mystery_cursor % mysteries.size()]
					mystery_cursor += 1
				"shop":
					content = Content.SHOP_ID
			var id: String = room_id(floor_index, lane, depth_index)
			rooms[id] = {"id": id, "kind": kind, "lane": lane, "depth": depth_index, "next": [], "content": content}
	var diagonals: Array[Array] = []
	for depth_index: int in range(depth - 1):
		for lane: int in LANES:
			var links: Array[String] = []
			for target_lane: int in [lane - 1, lane, lane + 1]:
				if target_lane < 0 or target_lane >= LANES:
					continue
				if target_lane == lane:
					links.append(room_id(floor_index, target_lane, depth_index + 1))
				elif rng.randf() < DIAGONAL_CHANCE:
					links.append(room_id(floor_index, target_lane, depth_index + 1))
					diagonals.append([lane, depth_index, target_lane])
			rooms[room_id(floor_index, lane, depth_index)]["next"] = links
	# Guarantee real internal choices: add diagonals until MIN_DIAGONALS exist.
	var guard: int = 0
	while diagonals.size() < MIN_DIAGONALS and guard < 50:
		guard += 1
		var lane_pick: int = rng.randi_range(0, LANES - 1)
		var depth_pick: int = rng.randi_range(0, depth - 2)
		var target: int = lane_pick + (1 if lane_pick == 0 or (lane_pick < LANES - 1 and rng.randf() < 0.5) else -1)
		var source: Dictionary = rooms[room_id(floor_index, lane_pick, depth_pick)]
		var target_id: String = room_id(floor_index, target, depth_pick + 1)
		if not source["next"].has(target_id):
			source["next"].append(target_id)
			source["next"].sort_custom(func(a: String, b: String) -> bool: return rooms[a]["lane"] < rooms[b]["lane"])
			diagonals.append([lane_pick, depth_pick, target])
	var terminal: String = terminal_id(floor_index)
	for lane: int in LANES:
		rooms[room_id(floor_index, lane, depth - 1)]["next"] = [terminal]
	if floor_index == FLOOR_COUNT:
		rooms[terminal] = {"id": terminal, "kind": "boss", "lane": 1, "depth": depth, "next": [], "content": [Content.BOSS_ID]}
	else:
		rooms[terminal] = {"id": terminal, "kind": "fork", "lane": 1, "depth": depth, "next": [], "content": null}
	var entries: Array[String] = []
	for lane: int in LANES:
		entries.append(room_id(floor_index, lane, 0))
	var floor: Dictionary = {"floor_index": floor_index, "depth": depth, "rooms": rooms, "entries": entries, "terminal": terminal}
	if floor_index == 1:
		rooms["f1_gate"] = {"id": "f1_gate", "kind": "fork", "lane": 1, "depth": -1, "next": [], "content": null}
		floor["gate"] = "f1_gate"
	return floor


## Omens for a three-mouth fork whose mouths lead into `next_floor`'s entries.
## Picked from a seeded RNG so the same fork always shows the same omens.
static func mouth_omens(run_seed: String, next_floor: Dictionary, generation_version: int = 1) -> Array[Dictionary]:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("crypt_d06_omens:%s:%d:%d" % [run_seed, generation_version, next_floor["floor_index"]]).hash()
	var result: Array[Dictionary] = []
	for mouth: int in MOUTHS:
		var entry_id: String = next_floor["entries"][mouth]
		var kind: String = next_floor["rooms"][entry_id]["kind"]
		var choices: Array = KIND_OMENS[kind]
		var omen: String = choices[rng.randi_range(0, choices.size() - 1)]
		result.append({"mouth": mouth, "omen": omen, "text": OMENS[omen]["text"], "kind": kind, "room_id": entry_id})
	return result


## Validation used by tests and by the run before it accepts a floor.
static func validate(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	var floor_index: int = floor.get("floor_index", 0)
	var rooms: Dictionary = floor.get("rooms", {})
	var depth: int = depth_for(floor_index)
	var expected: int = LANES * depth + 1 + (1 if floor_index == 1 else 0)
	if rooms.size() != expected:
		errors.append("Floor %d has %d rooms, expected %d." % [floor_index, rooms.size(), expected])
	var counts: Dictionary = kind_counts(floor)
	if counts.get("combat", 0) != combat_count_for(floor_index):
		errors.append("Floor %d combat count %d." % [floor_index, counts.get("combat", 0)])
	if counts.get("shop", 0) != (1 if SHOP_FLOORS.has(floor_index) else 0):
		errors.append("Floor %d shop count wrong." % floor_index)
	if counts.get("mystery", 0) != MYSTERIES_PER_FLOOR:
		errors.append("Floor %d mystery count wrong." % floor_index)
	var terminal: String = floor.get("terminal", "")
	if not rooms.has(terminal):
		errors.append("Floor %d has no terminal room." % floor_index)
		return errors
	var terminal_kind: String = rooms[terminal]["kind"]
	if floor_index == FLOOR_COUNT and terminal_kind != "boss":
		errors.append("Floor 10 must end in the boss.")
	if floor_index < FLOOR_COUNT and terminal_kind != "fork":
		errors.append("Floor %d must end in a terminal fork." % floor_index)
	var diagonal_links: int = 0
	var events_seen: Dictionary = {}
	for id: String in rooms:
		var room: Dictionary = rooms[id]
		if room["next"].size() > 3:
			errors.append("Room %s has too many exits." % id)
		for next_id: String in room["next"]:
			if not rooms.has(next_id):
				errors.append("Room %s links to missing %s." % [id, next_id])
			elif rooms[next_id]["kind"] != "fork" and rooms[next_id]["kind"] != "boss" and rooms[next_id]["lane"] != room["lane"]:
				diagonal_links += 1
		if room["kind"] == "event":
			if events_seen.has(room["content"]):
				errors.append("Floor %d repeats event %s." % [floor_index, room["content"]])
			events_seen[room["content"]] = true
			if not Content.EVENTS.has(room["content"]):
				errors.append("Unknown event %s." % room["content"])
		if room["kind"] == "mystery" and not Content.MYSTERIES.has(room["content"]):
			errors.append("Unknown mystery %s." % room["content"])
		if room["kind"] == "combat":
			for enemy_id: String in room["content"]:
				if not Content.ENEMY_TYPES.has(enemy_id):
					errors.append("Unknown enemy %s." % enemy_id)
	if diagonal_links < MIN_DIAGONALS:
		errors.append("Floor %d has fewer than %d internal branches." % [floor_index, MIN_DIAGONALS])
	# Every entry reaches the terminal, and every room is reachable from an entry.
	var reached: Dictionary = {}
	var frontier: Array = floor["entries"].duplicate()
	while not frontier.is_empty():
		var current: String = frontier.pop_back()
		if reached.has(current) or not rooms.has(current):
			continue
		reached[current] = true
		frontier.append_array(rooms[current]["next"])
	for id: String in rooms:
		if id == "f1_gate":
			continue
		if not reached.has(id):
			errors.append("Room %s is unreachable." % id)
	if path_count(floor) < LANES:
		errors.append("Floor %d has too few paths." % floor_index)
	return errors


static func kind_counts(floor: Dictionary) -> Dictionary:
	var counts: Dictionary = {}
	for id: String in floor["rooms"]:
		var kind: String = floor["rooms"][id]["kind"]
		counts[kind] = counts.get(kind, 0) + 1
	return counts


## Number of distinct entry-to-terminal paths on the floor.
static func path_count(floor: Dictionary) -> int:
	var memo: Dictionary = {}
	var total: int = 0
	for entry: String in floor["entries"]:
		total += _paths_from(floor["rooms"], entry, floor["terminal"], memo)
	return total


## Compact text signature of a floor (kinds and links) to prove seeds differ.
static func signature(floor: Dictionary) -> String:
	var ids: Array = floor["rooms"].keys()
	ids.sort()
	var parts: PackedStringArray = []
	for id: String in ids:
		var room: Dictionary = floor["rooms"][id]
		parts.append("%s:%s:%s>%s" % [id, room["kind"], str(room["content"]), ",".join(PackedStringArray(room["next"]))])
	return "|".join(parts)


static func _paths_from(rooms: Dictionary, id: String, terminal: String, memo: Dictionary) -> int:
	if id == terminal:
		return 1
	if memo.has(id):
		return memo[id]
	var total: int = 0
	for next_id: String in rooms[id]["next"]:
		total += _paths_from(rooms, next_id, terminal, memo)
	memo[id] = total
	return total


static func _kind_bag(floor_index: int, depth: int, rng: RandomNumberGenerator) -> Array[String]:
	var cells: int = LANES * depth
	var bag: Array[String] = []
	for i: int in combat_count_for(floor_index):
		bag.append("combat")
	for i: int in MYSTERIES_PER_FLOOR:
		bag.append("mystery")
	if SHOP_FLOORS.has(floor_index):
		bag.append("shop")
	while bag.size() < cells:
		bag.append("event")
	# Reshuffle a few times to avoid a column (one depth) that is all combat.
	for attempt: int in 20:
		_shuffle(bag, rng)
		if not _has_all_combat_column(bag, depth):
			break
	return bag


static func _has_all_combat_column(bag: Array[String], depth: int) -> bool:
	for depth_index: int in depth:
		var all_combat: bool = true
		for lane: int in LANES:
			if bag[depth_index * LANES + lane] != "combat":
				all_combat = false
		if all_combat:
			return true
	return false


static func _encounter(floor_index: int, rng: RandomNumberGenerator) -> Array:
	var pool: Array[String] = ["crypt_ph_ghoul", "crypt_ph_bat", "crypt_ph_shade"]
	if floor_index >= 3:
		pool.append("crypt_ph_brute")
	var first: String = pool[rng.randi_range(0, pool.size() - 1)]
	var group: Array = [first]
	if floor_index >= 8 and first != "crypt_ph_brute" and rng.randf() < 0.25:
		group.append("crypt_ph_bat")
	return group


static func _shuffle(values: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(values.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = values[i]
		values[i] = values[j]
		values[j] = swap
