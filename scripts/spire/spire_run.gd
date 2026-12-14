extends RefCounted

const Generator = preload("res://scripts/spire/spire_floor_generator.gd")
const Validator = preload("res://scripts/spire/spire_floor_validator.gd")
const FloorDefinition = preload("res://scripts/data/spire_floor_definition.gd")

var combat: CombatSession = null
var player: CombatantState = null
var position: Vector2i = Vector2i(-1, -1)
var checkpoint_active: bool = false
var defeated: bool = false
var last_combat_log: Array[String] = []

var _registry: ContentRegistry
var _definition: FloorDefinition
var _floor: Dictionary = {}
var _cleared: Dictionary[Vector2i, bool] = {}
var _loot: Array[StringName] = []
var _cards: Array[CardData] = []
var _active_cell: Vector2i = Vector2i(-1, -1)
var _seed: int = 0


func start(registry: ContentRegistry, run_seed: int, floor_id: StringName = &"spire_floor_1") -> bool:
	if registry == null or not registry.validate().is_empty():
		return false
	var definition: FloorDefinition = registry.get_floor(floor_id)
	if definition == null:
		return false
	definition = definition.duplicate(true) as FloorDefinition
	var generated: Dictionary = Generator.generate(definition, run_seed)
	if not Validator.validate(generated).is_empty():
		return false
	var cards: Array[CardData] = []
	for item_id: StringName in registry.item_ids():
		var card: CardData = registry.get_item(item_id) as CardData
		if card != null:
			cards.append(card)
			cards.append(card)
	if cards.is_empty():
		return false
	_registry = registry
	_definition = definition
	_floor = generated
	_seed = run_seed
	_cards = cards
	player = CombatantState.new(&"warden", "Warden", CombatantState.Team.PLAYER, registry, {&"max_hp": 60.0, &"speed": 8.0})
	position = _floor["start"]
	combat = null
	checkpoint_active = false
	defeated = false
	_cleared.clear()
	_loot.clear()
	last_combat_log.clear()
	_active_cell = Vector2i(-1, -1)
	return true


func move_to(cell: Vector2i) -> bool:
	if _floor.is_empty() or combat != null or defeated:
		return false
	var offset: Vector2i = cell - position
	if absi(offset.x) + absi(offset.y) != 1:
		return false
	var rows: PackedStringArray = _floor["rows"]
	if DungeonLayout.is_wall(rows, cell):
		return false
	position = cell
	if cell in _floor["encounters"] and not _cleared.has(cell):
		_begin_combat(cell)
	elif cell == Vector2i(_floor["teleport"]):
		checkpoint_active = true
	return true


func finish_combat() -> StringName:
	if combat == null or combat.outcome == &"":
		return &""
	var outcome: StringName = combat.outcome
	last_combat_log.assign(combat.log_lines)
	if outcome == &"victory":
		_cleared[_active_cell] = true
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = ("%d:loot:%d:%d" % [_seed, _active_cell.x, _active_cell.y]).hash()
		var table: DropTable = _registry.get_table(_definition.loot_table_id)
		_loot.append(table.roll(rng))
	elif outcome == &"fled":
		# Fleeing (D02): no loot, the encounter stays uncleared and the run continues.
		pass
	else:
		defeated = true
	combat = null
	_active_cell = Vector2i(-1, -1)
	return outcome


func return_to_checkpoint() -> bool:
	if not checkpoint_active or combat != null or defeated:
		return false
	position = _floor["teleport"]
	return true


func get_floor_data() -> Dictionary:
	return _floor.duplicate(true)


func cleared_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for cell: Vector2i in _cleared:
		cells.append(cell)
	return cells


func loot_ids() -> Array[StringName]:
	return _loot.duplicate()


func _begin_combat(cell: Vector2i) -> void:
	_active_cell = cell
	player.block = 0.0
	var members: Array[CombatantState] = [player]
	var enemies: Array[EnemyData] = [_registry.get_item(_definition.enemy_id) as EnemyData]
	var encounter_seed: int = ("%d:combat:%d:%d" % [_seed, cell.x, cell.y]).hash()
	combat = CombatSession.new()
	combat.setup(_registry, members, enemies, _cards, encounter_seed, true)


func can_save_run() -> bool:
	return combat == null and player != null and not _floor.is_empty() and _definition != null


func export_run_state() -> Dictionary:
	if not can_save_run():
		return {}
	var cleared: Array = []
	for cell: Vector2i in _cleared:
		cleared.append([cell.x, cell.y])
	var loot: Array = []
	for item_id: StringName in _loot:
		loot.append(String(item_id))
	return {"seed": str(_seed), "floor_id": String(_definition.id), "floor_number": _definition.floor_number, "position": [position.x, position.y], "player": player.export_run_state(), "cleared": cleared, "loot": loot, "checkpoint_active": checkpoint_active, "defeated": defeated}


func restore_run_state(registry: ContentRegistry, value: Variant) -> bool:
	if combat != null:
		return false
	var candidate: RefCounted = _validated_saved_run(registry, value)
	if candidate == null:
		return false
	_registry = candidate._registry
	_definition = candidate._definition
	_floor = candidate._floor
	_seed = candidate._seed
	_cards = candidate._cards
	player = candidate.player
	position = candidate.position
	checkpoint_active = candidate.checkpoint_active
	defeated = candidate.defeated
	_cleared = candidate._cleared
	_loot = candidate._loot
	combat = null
	_active_cell = Vector2i(-1, -1)
	last_combat_log.clear()
	return true


func validate_run_state(registry: ContentRegistry, value: Variant) -> PackedStringArray:
	if _validated_saved_run(registry, value) == null:
		return PackedStringArray(["Tower saved state is invalid or incompatible with current content."])
	return PackedStringArray()


func _validated_saved_run(registry: ContentRegistry, value: Variant) -> RefCounted:
	if not (value is Dictionary):
		return null
	var data: Dictionary = value
	var fields: Array[String] = ["seed", "floor_id", "floor_number", "position", "player", "cleared", "loot", "checkpoint_active", "defeated"]
	if data.size() != fields.size() or not data.has_all(fields):
		return null
	if not (data["seed"] is String) or not (data["floor_id"] is String):
		return null
	var seed_text: String = data["seed"]
	if not seed_text.is_valid_int() or str(seed_text.to_int()) != seed_text:
		return null
	if not (data["checkpoint_active"] is bool) or not (data["defeated"] is bool):
		return null
	if not (data["cleared"] is Array) or not (data["loot"] is Array):
		return null
	var candidate: RefCounted = get_script().new()
	if not candidate.start(registry, seed_text.to_int(), StringName(data["floor_id"])):
		return null
	if not _saved_integer(data["floor_number"], 1, 2147483647) or int(data["floor_number"]) != candidate._definition.floor_number:
		return null
	var floor_data: Dictionary = candidate.get_floor_data()
	var rows: PackedStringArray = floor_data["rows"]
	if not _saved_cell(data["position"], rows):
		return null
	var coordinates: Array = data["position"]
	var cell: Vector2i = Vector2i(int(coordinates[0]), int(coordinates[1]))
	if DungeonLayout.is_wall(rows, cell):
		return null
	var encounters: Array = floor_data["encounters"]
	var cleared: Array = data["cleared"]
	var loot: Array = data["loot"]
	if cleared.size() > encounters.size() or loot.size() != cleared.size():
		return null
	var table: DropTable = registry.get_table(candidate._definition.loot_table_id)
	if table == null:
		return null
	for index: int in range(cleared.size()):
		if not _saved_cell(cleared[index], rows) or not (loot[index] is String):
			return null
		var pair: Array = cleared[index]
		var encounter: Vector2i = Vector2i(int(pair[0]), int(pair[1]))
		if not encounters.has(encounter) or candidate._cleared.has(encounter):
			return null
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = ("%d:loot:%d:%d" % [seed_text.to_int(), encounter.x, encounter.y]).hash()
		var expected: StringName = table.roll(rng)
		if String(expected) != loot[index] or (expected != &"" and registry.get_item(expected) == null):
			return null
		candidate._cleared[encounter] = true
		candidate._loot.append(expected)
	if not candidate.player.restore_run_state(data["player"]):
		return null
	var is_defeated: bool = data["defeated"]
	if is_defeated == candidate.player.is_alive():
		return null
	var uncleared_encounter: bool = encounters.has(cell) and not candidate._cleared.has(cell)
	if (is_defeated and not uncleared_encounter) or (not is_defeated and uncleared_encounter):
		return null
	if cell == Vector2i(floor_data["teleport"]) and not data["checkpoint_active"]:
		return null
	candidate.position = cell
	candidate.checkpoint_active = data["checkpoint_active"]
	candidate.defeated = is_defeated
	return candidate


static func _saved_cell(value: Variant, rows: PackedStringArray) -> bool:
	if not (value is Array):
		return false
	var pair: Array = value
	return pair.size() == 2 and _saved_integer(pair[0], 0, rows[0].length() - 1) and _saved_integer(pair[1], 0, rows.size() - 1)


static func _saved_integer(value: Variant, minimum: int, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = float(value)
	return is_finite(number) and number == floorf(number) and number >= minimum and number <= maximum
