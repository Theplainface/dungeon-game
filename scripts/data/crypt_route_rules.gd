@tool
class_name CryptRouteRules
extends Resource

const CHOICES_PER_FORK: int = 3

# Equal weights are prototype placeholders, not final balance.
@export var room_types: Array[StringName] = [&"monster", &"trap", &"mystery", &"shop", &"event"]
@export var weights: Array[float] = [1.0, 1.0, 1.0, 1.0, 1.0]
@export var rooms_per_segment: int = 10


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if rooms_per_segment <= 0:
		problems.append("rooms_per_segment must be positive")
	if room_types.is_empty() or room_types.size() != weights.size():
		problems.append("room types and weights must be nonempty and equal in length")
		return problems
	var seen: Array[StringName] = []
	var total: float = 0.0
	for index: int in range(room_types.size()):
		var kind: StringName = room_types[index]
		if kind == &"" or kind in seen:
			problems.append("room types must be nonempty and unique")
		seen.append(kind)
		var weight: float = weights[index]
		if not is_finite(weight) or weight < 0.0:
			problems.append("weights must be finite and nonnegative")
		else:
			total += weight
	if not is_finite(total) or total <= 0.0:
		problems.append("total weight must be finite and positive")
	return problems


# route_key identifies the chosen path, so other forks need not be generated.
# Reproducibility is for unchanged rules and engine version. Repeats are allowed.
func generate_fork(run_seed: int, route_key: String = "start") -> Array[StringName]:
	var result: Array[StringName] = []
	if not validate().is_empty():
		return result
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = ("%d:%s" % [run_seed, route_key]).hash()
	var total: float = 0.0
	var fallback: StringName = &""
	for index: int in range(weights.size()):
		total += weights[index]
		if weights[index] > 0.0:
			fallback = room_types[index]
	for choice: int in range(CHOICES_PER_FORK):
		var pick: float = rng.randf() * total
		var running: float = 0.0
		var selected: StringName = fallback
		for index: int in range(weights.size()):
			running += weights[index]
			if pick < running:
				selected = room_types[index]
				break
		result.append(selected)
	return result
