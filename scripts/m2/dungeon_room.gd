class_name DungeonRoom
extends Node3D
## Builds the floor, ceiling and walls of a room from a DungeonLayout at runtime,
## then places the player on the start cell.

const CELL_SIZE: float = 2.0
const WALL_HEIGHT: float = 2.5
const SLAB_THICKNESS: float = 0.2
const FLOOR_COLOR: Color = Color(0.18, 0.17, 0.16)
const WALL_COLOR: Color = Color(0.32, 0.30, 0.28)
const CEILING_COLOR: Color = Color(0.12, 0.11, 0.11)
const NO_START_CELL: Vector2i = Vector2i(-1, -1)

var _rows: PackedStringArray = DungeonLayout.TEST_FLOOR

@onready var _player: GridPlayer = $GridPlayer


func _ready() -> void:
	_build_room()
	_place_player()


## Returns the world position of the center of a cell, at floor level.
func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * CELL_SIZE, 0.0, cell.y * CELL_SIZE)


func is_wall(cell: Vector2i) -> bool:
	return DungeonLayout.is_wall(_rows, cell)


func get_start_cell() -> Vector2i:
	return DungeonLayout.find_start(_rows)


func _place_player() -> void:
	var start: Vector2i = get_start_cell()
	if start == NO_START_CELL:
		push_error("DungeonRoom: the layout has no start cell (S).")
		return
	_player.is_blocked = is_wall
	_player.cell_to_world = cell_to_world
	_player.place(start, cell_to_world(start), GridPlayer.Facing.NORTH)
	var hud: DungeonHud = DungeonHud.new()
	add_child(hud)
	hud.bind(_player)


func _build_room() -> void:
	var slab_size: Vector3 = Vector3(CELL_SIZE, SLAB_THICKNESS, CELL_SIZE)
	var wall_size: Vector3 = Vector3(CELL_SIZE, WALL_HEIGHT, CELL_SIZE)
	for y: int in range(DungeonLayout.get_height(_rows)):
		for x: int in range(DungeonLayout.get_width(_rows)):
			var cell: Vector2i = Vector2i(x, y)
			var base: Vector3 = cell_to_world(cell)
			if is_wall(cell):
				_add_box(base + Vector3(0.0, WALL_HEIGHT / 2.0, 0.0), wall_size, WALL_COLOR)
			else:
				_add_box(base + Vector3(0.0, -SLAB_THICKNESS / 2.0, 0.0), slab_size, FLOOR_COLOR)
				_add_box(base + Vector3(0.0, WALL_HEIGHT + SLAB_THICKNESS / 2.0, 0.0), slab_size, CEILING_COLOR)


func _add_box(center: Vector3, size: Vector3, color: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = center
	add_child(instance)
