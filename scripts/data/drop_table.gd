@tool
class_name DropTable
extends Resource

@export var id: StringName = &""
@export var requires_curse: bool = false
@export var entries: Array[DropEntry] = []


func _weight_of(entry: DropEntry, _luck: float) -> float:
	# Luck hook: later versions will adjust weights here.
	return entry.weight


func total_weight(luck: float = 0.0) -> float:
	var total: float = 0.0
	for entry: DropEntry in entries:
		total += maxf(_weight_of(entry, luck), 0.0)
	return total


func roll(rng: RandomNumberGenerator, luck: float = 0.0) -> StringName:
	var total: float = total_weight(luck)
	if total <= 0.0:
		return &""
	var pick: float = rng.randf() * total
	var running: float = 0.0
	var last_id: StringName = &""
	for entry: DropEntry in entries:
		var weight: float = _weight_of(entry, luck)
		if weight <= 0.0:
			continue
		last_id = entry.item_id
		running += weight
		if pick < running:
			return entry.item_id
	return last_id
