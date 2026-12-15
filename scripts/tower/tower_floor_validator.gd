extends RefCounted

## D05 floor invariants. Every generated floor must pass these; md05 checks them across the
## documented seed set. Returns a list of readable errors (empty = valid).
##   bounds        size, room/enemy/hazard/event/secret counts inside the generator's BOUNDS
##   areas         every walkable cell belongs to exactly one known area; no empty areas
##   connectivity  every walkable cell is reachable from the start (slope blocked, secrets shut)
##   spawn         start is a free cell in the start room; no enemy or hazard in the start room;
##                 enemies at least MIN_ENEMY_START_DISTANCE away, on distinct free cells
##   exit          floors 1-9: lever and slope exist in other rooms and can be reached without
##                 stepping on a hazard; the slope has a walkable neighbour. Floor 10: no
##                 lever/slope; the boss and teleporter cell are reachable without hazards
##   secrets       an alcove is reachable only through its cracked wall

const Gen = preload("res://scripts/tower/tower_floor_generator.gd")

const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


static func validate(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	var bounds: Dictionary = Gen.BOUNDS
	if int(floor["width"]) > bounds["max_width"] or int(floor["height"]) > bounds["max_height"]:
		errors.append("Floor is larger than the bounds.")
	var room_count: int = floor["rooms"].size()
	if room_count < bounds["min_rooms"] or room_count > bounds["max_rooms"]:
		errors.append("Room count %d outside bounds." % room_count)
	if floor["enemies"].size() > bounds["max_enemies"] or floor["hazards"].size() > bounds["max_hazards"]:
		errors.append("Too many enemies or hazards.")
	if floor["events"].size() > bounds["max_events"] or floor["secrets"].size() > bounds["max_secrets"]:
		errors.append("Too many events or secrets.")
	errors.append_array(_area_errors(floor))
	var start: Vector2i = floor["start"]
	var reach: Dictionary = reachable(floor, start, false)
	for y: int in int(floor["height"]):
		for x: int in int(floor["width"]):
			var cell: Vector2i = Vector2i(x, y)
			if Gen.is_open(floor, cell) and cell != floor["slope"] and not reach.has(cell):
				errors.append("Cell %s is not connected to the start." % cell)
				return errors
	errors.append_array(_spawn_errors(floor))
	errors.append_array(_exit_errors(floor))
	errors.append_array(hazard_free_errors(floor))
	errors.append_array(_secret_errors(floor))
	return errors


## Cells reachable from `from` on foot. Slope is blocked (lever not pulled); secrets are shut.
## avoid_hazards also treats hazard cells as walls.
static func reachable(floor: Dictionary, from: Vector2i, avoid_hazards: bool) -> Dictionary:
	var blocked: Dictionary = {floor["slope"]: true}
	if avoid_hazards:
		for hazard: Dictionary in floor["hazards"]:
			blocked[hazard["cell"]] = true
	var seen: Dictionary = {from: true}
	var queue: Array[Vector2i] = [from]
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_front()
		for dir: Vector2i in DIRS:
			var next: Vector2i = cell + dir
			if seen.has(next) or blocked.has(next) or not Gen.is_open(floor, next):
				continue
			seen[next] = true
			queue.append(next)
	return seen


## The required route (start -> lever -> stairs, or start -> boss) exists without hazards.
static func hazard_free_errors(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	var safe: Dictionary = reachable(floor, floor["start"], true)
	if floor["boss"].is_empty():
		if not safe.has(floor["lever"]):
			errors.append("Lever needs a hazard-free route.")
		var slope_ok: bool = false
		for dir: Vector2i in DIRS:
			if safe.has(floor["slope"] + dir):
				slope_ok = true
		if not slope_ok:
			errors.append("Stairs need a hazard-free route.")
	elif not safe.has(floor["boss"]["cell"]):
		errors.append("Boss needs a hazard-free route.")
	return errors


static func _area_errors(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	var used: Dictionary = {}
	for y: int in int(floor["height"]):
		for x: int in int(floor["width"]):
			var cell: Vector2i = Vector2i(x, y)
			if not Gen.is_open(floor, cell):
				continue
			var area: String = floor["areas"].get(cell, "")
			if area == "" or not floor["area_ids"].has(area):
				errors.append("Cell %s has no area." % cell)
				return errors
			used[area] = true
	for area: String in floor["area_ids"]:
		if not used.has(area):
			errors.append("Area %s is empty." % area)
	return errors


static func _spawn_errors(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	var start: Vector2i = floor["start"]
	var start_rect: Rect2i = Gen.room_rect(floor, floor["start_room"])
	if not start_rect.has_point(start) or not Gen.is_open(floor, start):
		errors.append("Start is not inside the start room.")
	var cells: Dictionary = {}
	for list_name: String in ["enemies", "hazards", "events"]:
		for entry: Dictionary in floor[list_name]:
			var cell: Vector2i = entry["cell"]
			if cells.has(cell) or cell == start or cell == floor["slope"] or cell == floor["lever"]:
				errors.append("%s %s shares a cell." % [list_name, entry["id"]])
			cells[cell] = true
			if not Gen.is_open(floor, cell):
				errors.append("%s %s is in a wall." % [list_name, entry["id"]])
			if list_name != "events" and start_rect.has_point(cell):
				errors.append("%s %s is in the start room." % [list_name, entry["id"]])
	for enemy: Dictionary in floor["enemies"]:
		if Gen._manhattan(enemy["cell"], start) < Gen.MIN_ENEMY_START_DISTANCE:
			errors.append("Enemy %s spawns too close to the start." % enemy["id"])
		var rect: Rect2i = Gen.room_rect(floor, enemy["room"])
		for point: Vector2i in enemy["patrol"]:
			if not rect.has_point(point):
				errors.append("Enemy %s patrols outside its room." % enemy["id"])
	if floor["enemies"].is_empty():
		errors.append("Floor has no enemies.")
	return errors


static func _exit_errors(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	if floor["floor_index"] >= 10:
		if floor["boss"].is_empty() or floor["slope"] != Vector2i(-1, -1) or floor["lever"] != Vector2i(-1, -1):
			errors.append("Floor 10 must have the boss and no stairs.")
		elif floor["teleporter"] != floor["boss"]["cell"]:
			errors.append("Teleporter must open where the boss stands.")
		return errors
	if not floor["boss"].is_empty():
		errors.append("Only floor 10 has a boss.")
	for key: String in ["slope", "lever"]:
		if not Gen.is_open(floor, floor[key]):
			errors.append("%s is missing." % key)
	var start_rect: Rect2i = Gen.room_rect(floor, floor["start_room"])
	if start_rect.has_point(floor["lever"]) or start_rect.has_point(floor["slope"]):
		errors.append("Lever and stairs must be outside the start room.")
	if Gen.area_of(floor, floor["lever"]) == Gen.area_of(floor, floor["slope"]):
		errors.append("Lever and stairs must be in different rooms.")
	return errors


static func _secret_errors(floor: Dictionary) -> PackedStringArray:
	var errors: PackedStringArray = []
	for secret: Dictionary in floor["secrets"]:
		var wall: Vector2i = secret["wall"]
		var alcove: Vector2i = secret["alcove"]
		if Gen.is_open(floor, wall) or Gen.is_open(floor, alcove):
			errors.append("Secret %s is not hidden." % secret["id"])
		for dir: Vector2i in DIRS:
			if alcove + dir != wall and Gen.is_open(floor, alcove + dir):
				errors.append("Secret %s alcove leaks." % secret["id"])
		var touches_room: bool = false
		for dir: Vector2i in DIRS:
			if Gen.room_rect(floor, secret["room"]).has_point(wall + dir):
				touches_room = true
		if not touches_room:
			errors.append("Secret %s wall does not face its room." % secret["id"])
	return errors
