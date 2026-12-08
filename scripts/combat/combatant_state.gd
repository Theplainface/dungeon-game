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
