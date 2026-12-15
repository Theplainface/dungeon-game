extends RefCounted

## D05 Turris Deorum floor generator. Bounded and seeded: the same (floor_index, layout_seed)
## always gives the same floor, so a floor is fully described by its D01 identity
## (TowerState.floor_identity) plus the run's progress (revealed areas, cleared encounters).
##
## Layout: the floor is a grid of REGION x REGION regions. Every region holds one rectangular
## room; rooms are linked by L-shaped corridors along a random spanning tree plus a few loops.
## Every walkable cell belongs to exactly one "area" (room "r<n>", corridor "c<n>", secret
## alcove "x<n>"). Entering a new area reveals it on the map and is a Q03a "room entry".
##
## Features (kept small on purpose and counted in D05-TOWER-LOOP.md):
##   start   arrival cell (centre of the start room)
##   slope   floors 1-9: a smooth slope that the lever turns into stairs up
##   lever   floors 1-9: in another room; stepping on it pulls it
##   boss    floor 10: the Brood Matron; the teleporter opens on her cell once she is beaten
##   enemies mobile insects (see tower_insects.gd)
##   hazards 2 kinds: spikes, ember vent
##   events  3 kinds: shrine, supply cache, map fragment
##   secrets 1 kind: cracked wall hiding a one-cell alcove with a chest
## Floors are plain Dictionaries with Vector2i cells; they are never saved (always regenerated).

const Insects = preload("res://scripts/tower/tower_insects.gd")
const Validator = preload("res://scripts/tower/tower_floor_validator.gd")

const REGION: int = 8
const MIN_ROOM: int = 3
const MAX_ROOM: int = 5
const BOSS_ROOM: int = 5
const MAX_ATTEMPTS: int = 8
const MIN_ENEMY_START_DISTANCE: int = 4
const SECRET_CHANCE: float = 0.75

## Hard limits every generated floor stays inside (checked by the validator).
const BOUNDS: Dictionary = {"max_width": 33, "max_height": 25, "min_rooms": 6, "max_rooms": 12, "max_enemies": 5, "max_hazards": 3, "max_events": 2, "max_secrets": 1}

const HAZARD_KINDS: Array[String] = ["spikes", "vent"]
const EVENT_KINDS: Array[String] = ["shrine", "cache", "map_fragment"]
const SECRET_KINDS: Array[String] = ["cracked_wall"]

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func region_grid(floor_index: int) -> Vector2i:
	if floor_index <= 2 or floor_index >= 10:
		return Vector2i(3, 2)
	if floor_index <= 5:
		return Vector2i(3, 3)
	return Vector2i(4, 3)


static func enemy_count(floor_index: int) -> int:
	if floor_index >= 10:
		return 1
	if floor_index <= 4:
		return 2
	return 3


static func hazard_count(floor_index: int) -> int:
	if floor_index <= 1:
		return 1
	if floor_index <= 5:
		return 2
	return 3


static func event_count(floor_index: int) -> int:
	return 2 if floor_index >= 5 and floor_index <= 9 else 1


static func generate(floor_index: int, layout_seed: String) -> Dictionary:
	var last: Dictionary = {}
	for attempt: int in MAX_ATTEMPTS:
		last = _generate_once(floor_index, layout_seed, attempt)
		if Validator.validate(last).is_empty():
			return last
	return last


static func _generate_once(floor_index: int, layout_seed: String, attempt: int) -> Dictionary:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([layout_seed, floor_index, attempt, "d05"])
	var grid: Vector2i = region_grid(floor_index)
	var width: int = grid.x * REGION + 1
	var height: int = grid.y * REGION + 1
	var rows: Array[String] = []
	for y: int in height:
		rows.append("#".repeat(width))
	var boss_floor: bool = floor_index >= 10
	var region_count: int = grid.x * grid.y
	var start_region: int = rng.randi_range(0, region_count - 1)

	# Spanning tree over the region grid (randomised DFS), then a few loops.
	var visited: Dictionary = {start_region: true}
	var stack: Array[int] = [start_region]
	var edges: Array[Vector2i] = []
	while not stack.is_empty():
		var current: int = stack[stack.size() - 1]
		var options: Array[int] = []
		for neighbour: int in _region_neighbours(current, grid):
			if not visited.has(neighbour):
				options.append(neighbour)
		if options.is_empty():
			stack.pop_back()
			continue
		var next: int = options[rng.randi_range(0, options.size() - 1)]
		visited[next] = true
		edges.append(Vector2i(mini(current, next), maxi(current, next)))
		stack.append(next)
	var extra: Array[Vector2i] = []
	for index: int in region_count:
		for neighbour: int in _region_neighbours(index, grid):
			var edge: Vector2i = Vector2i(mini(index, neighbour), maxi(index, neighbour))
			if not edges.has(edge) and not extra.has(edge):
				extra.append(edge)
	var loops: int = 1 if floor_index < 6 else 2
	for _i: int in loops:
		if extra.is_empty():
			break
		edges.append(extra.pop_at(rng.randi_range(0, extra.size() - 1)))

	# The boss room is the region farthest from the start (BFS over the tree).
	var region_dist: Dictionary = _graph_distances(start_region, edges, region_count)
	var far_region: int = start_region
	for index: int in region_count:
		if int(region_dist.get(index, -1)) > int(region_dist.get(far_region, -1)):
			far_region = index

	var rooms: Array[Dictionary] = []
	var areas: Dictionary = {}
	var area_ids: Array[String] = []
	for index: int in region_count:
		var origin: Vector2i = Vector2i((index % grid.x) * REGION, (index / grid.x) * REGION)
		var size: Vector2i = Vector2i(rng.randi_range(MIN_ROOM, MAX_ROOM), rng.randi_range(MIN_ROOM, MAX_ROOM))
		if boss_floor and index == far_region:
			size = Vector2i(BOSS_ROOM, BOSS_ROOM)
		var span: int = REGION - 2
		var pos: Vector2i = origin + Vector2i(1 + rng.randi_range(0, span - size.x), 1 + rng.randi_range(0, span - size.y))
		var room_id: String = "r%d" % index
		var rect: Rect2i = Rect2i(pos, size)
		rooms.append({"id": room_id, "rect": rect, "region": index})
		area_ids.append(room_id)
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				_carve(rows, Vector2i(x, y))
				areas[Vector2i(x, y)] = room_id

	var corridor_index: int = 0
	for edge: Vector2i in edges:
		var cells: Array[Vector2i] = _corridor_cells(rooms[edge.x]["rect"], rooms[edge.y]["rect"], edge.y - edge.x == 1, rng)
		var corridor_id: String = "c%d" % corridor_index
		var used: bool = false
		for cell: Vector2i in cells:
			_carve(rows, cell)
			if not areas.has(cell):
				areas[cell] = corridor_id
				used = true
		if used:
			area_ids.append(corridor_id)
			corridor_index += 1

	var floor: Dictionary = {
		"floor_index": floor_index,
		"layout_seed": layout_seed,
		"attempt": attempt,
		"width": width,
		"height": height,
		"rows": rows,
		"rooms": rooms,
		"edges": edges,
		"areas": areas,
		"area_ids": area_ids,
		"start_room": "r%d" % start_region,
		"start": _center(rooms[start_region]["rect"]),
		"slope": Vector2i(-1, -1),
		"lever": Vector2i(-1, -1),
		"boss": {},
		"teleporter": Vector2i(-1, -1),
		"enemies": [],
		"hazards": [],
		"events": [],
		"secrets": [],
	}
	var reserved: Dictionary = {floor["start"]: true}
	var room_dist: Dictionary = {}
	for index: int in region_count:
		room_dist["r%d" % index] = int(region_dist.get(index, 0))

	if boss_floor:
		var boss_cell: Vector2i = _center(rooms[far_region]["rect"])
		floor["boss"] = {"id": Insects.BOSS_ENCOUNTER_ID, "type": Insects.BOSS_TYPE, "cell": boss_cell, "room": "r%d" % far_region}
		floor["teleporter"] = boss_cell
		reserved[boss_cell] = true
	else:
		var stairs_room: Dictionary = rooms[far_region]
		floor["slope"] = _pick(_interior(floor, stairs_room, reserved), rng)
		reserved[floor["slope"]] = true
		var lever_rooms: Array[Dictionary] = []
		for room: Dictionary in rooms:
			if room["region"] != far_region and room["region"] != start_region and int(room_dist[room["id"]]) >= 1:
				lever_rooms.append(room)
		var lever_room: Dictionary = lever_rooms[rng.randi_range(0, lever_rooms.size() - 1)]
		floor["lever"] = _pick(_interior(floor, lever_room, reserved), rng)
		reserved[floor["lever"]] = true

	_place_enemies(floor, rng, reserved)
	_place_hazards(floor, rng, reserved)
	_place_events(floor, rng, reserved)
	if rng.randf() < SECRET_CHANCE:
		_place_secret(floor, rng)
	return floor


# --- Feature placement ------------------------------------------------------------------------

static func _place_enemies(floor: Dictionary, rng: RandomNumberGenerator, reserved: Dictionary) -> void:
	var floor_index: int = floor["floor_index"]
	var pool: Array[String] = Insects.types_for_floor(floor_index)
	var candidates: Array[Dictionary] = []
	for room: Dictionary in floor["rooms"]:
		if room["id"] == floor["start_room"]:
			continue
		if not floor["boss"].is_empty() and room["id"] == floor["boss"]["room"]:
			continue
		candidates.append(room)
	var occupied: Dictionary = {}
	for index: int in enemy_count(floor_index):
		for _try: int in 12:
			var room: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)]
			var cells: Array[Vector2i] = _room_cells(room, reserved, occupied)
			var far: Array[Vector2i] = []
			for cell: Vector2i in cells:
				if _manhattan(cell, floor["start"]) >= MIN_ENEMY_START_DISTANCE:
					far.append(cell)
			if far.is_empty():
				continue
			var cell: Vector2i = _pick(far, rng)
			var type_id: String = pool[rng.randi_range(0, pool.size() - 1)]
			var patrol: Array[Vector2i] = [cell]
			if Insects.behaviour(type_id) == Insects.PATROL:
				var others: Array[Vector2i] = _room_cells(room, {}, {cell: true})
				if not others.is_empty():
					patrol.append(_pick(others, rng))
			floor["enemies"].append({"id": "e%d" % index, "type": type_id, "cell": cell, "room": room["id"], "patrol": patrol, "carries": rng.randf() < 0.35})
			occupied[cell] = true
			reserved[cell] = true
			break


static func _place_hazards(floor: Dictionary, rng: RandomNumberGenerator, reserved: Dictionary) -> void:
	var kinds: Array[String] = HAZARD_KINDS.duplicate()
	if floor["floor_index"] < 3:
		kinds = ["spikes"]
	for index: int in hazard_count(floor["floor_index"]):
		for _try: int in 10:
			var room: Dictionary = floor["rooms"][rng.randi_range(0, floor["rooms"].size() - 1)]
			if room["id"] == floor["start_room"]:
				continue
			var cells: Array[Vector2i] = _interior(floor, room, reserved)
			if cells.is_empty():
				continue
			var cell: Vector2i = _pick(cells, rng)
			var hazard: Dictionary = {"id": "h%d" % index, "kind": kinds[rng.randi_range(0, kinds.size() - 1)], "cell": cell, "phase": rng.randi_range(0, 1)}
			floor["hazards"].append(hazard)
			if Validator.hazard_free_errors(floor).is_empty():
				reserved[cell] = true
				break
			floor["hazards"].pop_back()


static func _place_events(floor: Dictionary, rng: RandomNumberGenerator, reserved: Dictionary) -> void:
	var kinds: Array[String] = EVENT_KINDS.duplicate()
	if floor["floor_index"] >= 10:
		kinds.erase("map_fragment")
	for index: int in event_count(floor["floor_index"]):
		for _try: int in 10:
			var room: Dictionary = floor["rooms"][rng.randi_range(0, floor["rooms"].size() - 1)]
			var cells: Array[Vector2i] = _interior(floor, room, reserved)
			if cells.is_empty():
				continue
			var cell: Vector2i = _pick(cells, rng)
			floor["events"].append({"id": "v%d" % index, "kind": kinds[rng.randi_range(0, kinds.size() - 1)], "cell": cell})
			reserved[cell] = true
			break


static func _place_secret(floor: Dictionary, rng: RandomNumberGenerator) -> void:
	var options: Array[Dictionary] = []
	for room: Dictionary in floor["rooms"]:
		var rect: Rect2i = room["rect"]
		for y: int in range(rect.position.y, rect.end.y):
			for x: int in range(rect.position.x, rect.end.x):
				var cell: Vector2i = Vector2i(x, y)
				for dir: Vector2i in DIRS:
					var wall: Vector2i = cell + dir
					var alcove: Vector2i = wall + dir
					if _secret_fits(floor, wall, alcove, dir):
						options.append({"wall": wall, "alcove": alcove, "room": room["id"]})
	if options.is_empty():
		return
	var choice: Dictionary = options[rng.randi_range(0, options.size() - 1)]
	var secret_id: String = "x0"
	floor["secrets"].append({"id": secret_id, "kind": "cracked_wall", "wall": choice["wall"], "alcove": choice["alcove"], "room": choice["room"]})


static func _secret_fits(floor: Dictionary, wall: Vector2i, alcove: Vector2i, dir: Vector2i) -> bool:
	var width: int = floor["width"]
	var height: int = floor["height"]
	if alcove.x < 1 or alcove.y < 1 or alcove.x > width - 2 or alcove.y > height - 2:
		return false
	if is_open(floor, wall) or is_open(floor, alcove):
		return false
	var side: Vector2i = Vector2i(dir.y, dir.x)
	if is_open(floor, wall + side) or is_open(floor, wall - side):
		return false
	for step: Vector2i in DIRS:
		if alcove + step != wall and is_open(floor, alcove + step):
			return false
	return true


# --- Helpers (also used by the run and the validator) -----------------------------------------

## True for cells carved as floor at generation ('.'). Runtime blocking (slope, secrets) is the run's job.
static func is_open(floor: Dictionary, cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= int(floor["width"]) or cell.y >= int(floor["height"]):
		return false
	return floor["rows"][cell.y][cell.x] == "."


static func area_of(floor: Dictionary, cell: Vector2i) -> String:
	if floor["areas"].has(cell):
		return floor["areas"][cell]
	for secret: Dictionary in floor["secrets"]:
		if cell == secret["wall"] or cell == secret["alcove"]:
			return secret["id"]
	return ""


static func room_rect(floor: Dictionary, room_id: String) -> Rect2i:
	for room: Dictionary in floor["rooms"]:
		if room["id"] == room_id:
			return room["rect"]
	return Rect2i()


static func _carve(rows: Array[String], cell: Vector2i) -> void:
	var row: String = rows[cell.y]
	rows[cell.y] = row.substr(0, cell.x) + "." + row.substr(cell.x + 1)


static func _center(rect: Rect2i) -> Vector2i:
	return rect.position + Vector2i(rect.size.x / 2, rect.size.y / 2)


static func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


static func _pick(cells: Array[Vector2i], rng: RandomNumberGenerator) -> Vector2i:
	if cells.is_empty():
		return Vector2i(-1, -1)
	return cells[rng.randi_range(0, cells.size() - 1)]


static func _region_neighbours(index: int, grid: Vector2i) -> Array[int]:
	var result: Array[int] = []
	var x: int = index % grid.x
	var y: int = index / grid.x
	if x > 0:
		result.append(index - 1)
	if x < grid.x - 1:
		result.append(index + 1)
	if y > 0:
		result.append(index - grid.x)
	if y < grid.y - 1:
		result.append(index + grid.x)
	return result


static func _graph_distances(start: int, edges: Array[Vector2i], count: int) -> Dictionary:
	var dist: Dictionary = {start: 0}
	var queue: Array[int] = [start]
	while not queue.is_empty():
		var current: int = queue.pop_front()
		for edge: Vector2i in edges:
			var other: int = -1
			if edge.x == current:
				other = edge.y
			elif edge.y == current:
				other = edge.x
			if other >= 0 and other < count and not dist.has(other):
				dist[other] = int(dist[current]) + 1
				queue.append(other)
	return dist


## L-shaped corridor between two rooms in neighbouring regions. All cells lie in the gap
## between the two rooms, so a corridor never cuts through a third room.
static func _corridor_cells(a: Rect2i, b: Rect2i, horizontal: bool, rng: RandomNumberGenerator) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if horizontal:
		var ya: int = rng.randi_range(a.position.y, a.end.y - 1)
		var yb: int = rng.randi_range(b.position.y, b.end.y - 1)
		var xm: int = rng.randi_range(a.end.x, b.position.x - 1)
		for x: int in range(a.end.x, xm + 1):
			cells.append(Vector2i(x, ya))
		for y: int in range(mini(ya, yb), maxi(ya, yb) + 1):
			cells.append(Vector2i(xm, y))
		for x: int in range(xm, b.position.x):
			cells.append(Vector2i(x, yb))
	else:
		var xa: int = rng.randi_range(a.position.x, a.end.x - 1)
		var xb: int = rng.randi_range(b.position.x, b.end.x - 1)
		var ym: int = rng.randi_range(a.end.y, b.position.y - 1)
		for y: int in range(a.end.y, ym + 1):
			cells.append(Vector2i(xa, y))
		for x: int in range(mini(xa, xb), maxi(xa, xb) + 1):
			cells.append(Vector2i(x, ym))
		for y: int in range(ym, b.position.y):
			cells.append(Vector2i(xb, y))
	return cells


static func _room_cells(room: Dictionary, reserved: Dictionary, occupied: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var rect: Rect2i = room["rect"]
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if not reserved.has(cell) and not occupied.has(cell):
				result.append(cell)
	return result


## Room cells that do not touch a corridor (so a blocked or harmful cell never sits in a doorway).
static func _interior(floor: Dictionary, room: Dictionary, reserved: Dictionary) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var rect: Rect2i = room["rect"]
	for y: int in range(rect.position.y, rect.end.y):
		for x: int in range(rect.position.x, rect.end.x):
			var cell: Vector2i = Vector2i(x, y)
			if reserved.has(cell):
				continue
			var doorway: bool = false
			for dir: Vector2i in DIRS:
				var next: Vector2i = cell + dir
				if is_open(floor, next) and not rect.has_point(next):
					doorway = true
			if not doorway:
				result.append(cell)
	return result
