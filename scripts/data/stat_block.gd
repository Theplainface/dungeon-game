@tool
class_name StatBlock
extends RefCounted

var definition: StatDefinition
var _value: float = 0.0
var _cap_bonuses: Dictionary = {}
var _cap_multipliers: Dictionary = {}


func _init(p_definition: StatDefinition) -> void:
	definition = p_definition


func set_value(new_value: float) -> void:
	_value = new_value


func get_value() -> float:
	return minf(_value, get_cap())


func set_cap_bonus(source: StringName, amount: float) -> void:
	_cap_bonuses[source] = amount


func set_cap_multiplier(source: StringName, amount: float) -> void:
	_cap_multipliers[source] = amount


func remove_source(source: StringName) -> void:
	_cap_bonuses.erase(source)
	_cap_multipliers.erase(source)


func get_cap() -> float:
	var bonus: float = 0.0
	for amount in _cap_bonuses.values():
		bonus += float(amount)
	var multiplier: float = 1.0
	for amount in _cap_multipliers.values():
		multiplier += float(amount)
	return (definition.base_cap + bonus) * multiplier
