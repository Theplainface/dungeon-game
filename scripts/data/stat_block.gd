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


func export_run_state() -> Dictionary:
	var bonuses: Dictionary = {}
	var multipliers: Dictionary = {}
	for source: StringName in _cap_bonuses:
		bonuses[String(source)] = _cap_bonuses[source]
	for source: StringName in _cap_multipliers:
		multipliers[String(source)] = _cap_multipliers[source]
	return {"value": _value, "bonuses": bonuses, "multipliers": multipliers}


func validate_run_state(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary):
		errors.append("Stat state must be a dictionary.")
		return errors
	var data: Dictionary = value
	if data.size() != 3 or not data.has_all(["value", "bonuses", "multipliers"]):
		errors.append("Stat state has missing or unexpected fields.")
		return errors
	if not _save_number(data["value"]):
		errors.append("Stat value must be finite numeric data.")
	for field: String in ["bonuses", "multipliers"]:
		if not (data[field] is Dictionary):
			errors.append("Stat modifiers must be dictionaries.")
			continue
		for source: Variant in data[field]:
			if not (source is String) or not _save_number(data[field][source]):
				errors.append("Stat modifier keys must be strings and amounts finite numbers.")
	if not errors.is_empty():
		return errors
	if definition == null or not is_finite(definition.base_cap):
		errors.append("Stat definition is invalid.")
		return errors
	var bonus: float = 0.0
	var multiplier: float = 1.0
	for amount: Variant in data["bonuses"].values():
		bonus += float(amount)
	for amount: Variant in data["multipliers"].values():
		multiplier += float(amount)
	var cap: float = (definition.base_cap + bonus) * multiplier
	if not is_finite(bonus) or not is_finite(multiplier) or not is_finite(cap):
		errors.append("Stat modifier calculation overflowed.")
	return errors


func restore_run_state(value: Variant) -> bool:
	if not validate_run_state(value).is_empty():
		return false
	var data: Dictionary = value
	var bonuses: Dictionary = {}
	var multipliers: Dictionary = {}
	for source: String in data["bonuses"]:
		bonuses[StringName(source)] = float(data["bonuses"][source])
	for source: String in data["multipliers"]:
		multipliers[StringName(source)] = float(data["multipliers"][source])
	_value = float(data["value"])
	_cap_bonuses = bonuses
	_cap_multipliers = multipliers
	return true


static func _save_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))
