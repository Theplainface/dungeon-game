class_name CombatantState
extends RefCounted

enum Team { PLAYER, ENEMY }

var id: StringName
var display_name: String
var team: Team
var hp: float = 0.0
var block: float = 0.0
var _stats: Dictionary = {}


func _init(p_id: StringName, p_name: String, p_team: Team, registry: ContentRegistry, base_values: Dictionary) -> void:
	id = p_id
	display_name = p_name
	team = p_team
	for stat_id: StringName in base_values.keys():
		var definition: StatDefinition = registry.get_stat(stat_id)
		if definition == null:
			push_error("Combatant %s: unknown stat '%s'" % [p_id, stat_id])
			continue
		var stat: StatBlock = StatBlock.new(definition)
		stat.set_value(float(base_values[stat_id]))
		_stats[stat_id] = stat
	hp = max_hp()


func get_stat(stat_id: StringName) -> float:
	var stat: StatBlock = _stats.get(stat_id) as StatBlock
	if stat == null:
		return 0.0
	return stat.get_value()


func get_stat_block(stat_id: StringName) -> StatBlock:
	return _stats.get(stat_id) as StatBlock


func max_hp() -> float:
	return get_stat(&"max_hp")


func speed() -> float:
	return get_stat(&"speed")


func is_alive() -> bool:
	return hp > 0.0


func add_block(amount: float) -> void:
	block += maxf(amount, 0.0)


# Block soaks damage first. Returns the HP actually lost.
func take_damage(amount: float) -> float:
	var remaining: float = maxf(amount, 0.0)
	var absorbed: float = minf(block, remaining)
	block -= absorbed
	remaining -= absorbed
	var lost: float = minf(hp, remaining)
	hp -= lost
	return lost


# Dead units cannot be healed. Returns the HP actually restored.
func heal(amount: float) -> float:
	if not is_alive():
		return 0.0
	var before: float = hp
	hp = minf(hp + maxf(amount, 0.0), max_hp())
	return hp - before


func export_run_state() -> Dictionary:
	var stats: Dictionary = {}
	for stat_id: StringName in _stats:
		var stat: StatBlock = _stats[stat_id] as StatBlock
		stats[String(stat_id)] = stat.export_run_state()
	return {"hp": hp, "block": block, "stats": stats}


func validate_run_state(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary):
		errors.append("Player state must be a dictionary.")
		return errors
	var data: Dictionary = value
	if data.size() != 3 or not data.has_all(["hp", "block", "stats"]):
		errors.append("Player state has missing or unexpected fields.")
		return errors
	if not StatBlock._save_number(data["hp"]) or not StatBlock._save_number(data["block"]):
		errors.append("HP and block must be finite numbers.")
		return errors
	if float(data["hp"]) < 0.0 or float(data["block"]) < 0.0:
		errors.append("HP and block must not be negative.")
	if not (data["stats"] is Dictionary):
		errors.append("Player stats must be a dictionary.")
		return errors
	var stats: Dictionary = data["stats"]
	if stats.size() != _stats.size():
		errors.append("Player stat set does not match.")
	for key: Variant in stats:
		if not (key is String):
			errors.append("Player stat IDs must be strings.")
			continue
		var stat_id: StringName = StringName(key)
		if not _stats.has(stat_id):
			errors.append("Unknown player stat.")
			continue
		var original: StatBlock = _stats[stat_id] as StatBlock
		var candidate: StatBlock = StatBlock.new(original.definition)
		if not candidate.restore_run_state(stats[key]):
			errors.append("Invalid player stat state.")
		elif stat_id == &"max_hp" and (candidate.get_value() <= 0.0 or float(data["hp"]) > candidate.get_value()):
			errors.append("HP is inconsistent with restored maximum HP.")
		elif stat_id == &"speed" and candidate.get_value() <= 0.0:
			errors.append("Player speed must be positive.")
	return errors


func restore_run_state(value: Variant) -> bool:
	if not validate_run_state(value).is_empty():
		return false
	var data: Dictionary = value
	var restored: Dictionary = {}
	var stats: Dictionary = data["stats"]
	for stat_id: StringName in _stats:
		var original: StatBlock = _stats[stat_id] as StatBlock
		var candidate: StatBlock = StatBlock.new(original.definition)
		if not candidate.restore_run_state(stats[String(stat_id)]):
			return false
		restored[stat_id] = candidate
	_stats = restored
	hp = float(data["hp"])
	block = float(data["block"])
	return true
