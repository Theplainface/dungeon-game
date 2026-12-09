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
