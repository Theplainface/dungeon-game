class_name GridPlayer
extends Node3D
## First-person player on a grid. Knows its cell and which way it faces.
## Movement and turning are added in Step 2.3.

enum Facing { NORTH, EAST, SOUTH, WEST }

var cell: Vector2i = Vector2i.ZERO
var facing: Facing = Facing.NORTH


## Puts the player on a cell. The caller (the room) supplies the world position.
func place(new_cell: Vector2i, world_position: Vector3, new_facing: Facing) -> void:
	cell = new_cell
	facing = new_facing
	position = world_position
	rotation.y = _facing_to_yaw(new_facing)


## Godot's forward is -Z, so north is a yaw of 0 and east is a quarter turn clockwise.
func _facing_to_yaw(value: Facing) -> float:
	match value:
		Facing.EAST:
			return deg_to_rad(-90.0)
		Facing.SOUTH:
			return deg_to_rad(180.0)
		Facing.WEST:
			return deg_to_rad(90.0)
		_:
			return 0.0
