@tool
extends Resource

# Prototype generation settings, not the final floor structure.
@export var id: StringName = &"spire_floor_1"
@export var display_name: String = "Spire Floor 1"
@export var floor_number: int = 1
@export var room_columns: int = 3
@export var room_rows: int = 2
@export var region_size: int = 7
@export var minimum_room_size: int = 3
@export var maximum_room_size: int = 5
@export var encounter_count: int = 3
@export var enemy_id: StringName = &""
@export var loot_table_id: StringName = &""

const MAX_ROOM_AXIS: int = 8
const MAX_REGION_SIZE: int = 16


func validate() -> PackedStringArray:
	var problems: PackedStringArray = []
	if id == &"":
		problems.append("floor id must not be empty")
	if floor_number < 1:
		problems.append("floor number must be positive")
	if room_columns < 1 or room_columns > MAX_ROOM_AXIS or room_rows < 1 or room_rows > MAX_ROOM_AXIS:
		problems.append("room axes must each be between 1 and 8")
	if region_size < 5 or region_size > MAX_REGION_SIZE:
		problems.append("region size must be between 5 and 16")
	if minimum_room_size < 3 or maximum_room_size < minimum_room_size or maximum_room_size > region_size - 2:
		problems.append("room sizes must satisfy 3 <= minimum <= maximum <= region size minus 2")
	var room_count: int = room_columns * room_rows
	if room_count < 3:
		problems.append("floor requires at least three rooms")
	if encounter_count < 1 or encounter_count > room_count - 2:
		problems.append("encounters must fit in distinct rooms excluding start and teleport")
	if enemy_id == &"" or loot_table_id == &"":
		problems.append("enemy and loot table ids must not be empty")
	return problems
