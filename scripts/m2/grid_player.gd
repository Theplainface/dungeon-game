class_name GridPlayer
extends Node3D
## First-person player on a grid. Knows its cell and which way it faces,
## and moves one cell or turns 90 degrees at a time with a short tween.

signal stepped(new_cell: Vector2i)
signal turned(new_facing: Facing)

enum Facing { NORTH, EAST, SOUTH, WEST }

const STEP_SECONDS: float = 0.25
const TURN_SECONDS: float = 0.2
const QUARTER_TURN: float = PI / 2.0
const FACING_COUNT: int = 4
## Offsets added to the facing to pick the step direction.
const OFFSET_FORWARD: int = 0
const OFFSET_RIGHT: int = 1
const OFFSET_BACK: int = 2
const OFFSET_LEFT: int = 3

var cell: Vector2i = Vector2i.ZERO
var facing: Facing = Facing.NORTH
## Set by the room: func(cell: Vector2i) -> bool, true if the cell blocks movement.
var is_blocked: Callable = Callable()
## Set by the room: func(cell: Vector2i) -> Vector3, world position of a cell.
var cell_to_world: Callable = Callable()

var _is_busy: bool = false


func _process(_delta: float) -> void:
	if _is_busy:
		return
	if Input.is_action_pressed("turn_left"):
		turn(-1)
	elif Input.is_action_pressed("turn_right"):
		turn(1)
	elif Input.is_action_pressed("move_forward"):
		try_step(OFFSET_FORWARD)
	elif Input.is_action_pressed("move_back"):
		try_step(OFFSET_BACK)
	elif Input.is_action_pressed("move_left"):
		try_step(OFFSET_LEFT)
	elif Input.is_action_pressed("move_right"):
		try_step(OFFSET_RIGHT)


## Puts the player on a cell. The caller (the room) supplies the world position.
func place(new_cell: Vector2i, world_position: Vector3, new_facing: Facing) -> void:
	cell = new_cell
	facing = new_facing
	position = world_position
	rotation.y = _facing_to_yaw(new_facing)


## Steps one cell relative to the facing (see the OFFSET_ constants). Walls stop the step.
func try_step(relative_offset: int) -> void:
	if _is_busy or not cell_to_world.is_valid():
		return
	var heading: Facing = ((facing + relative_offset) % FACING_COUNT) as Facing
	var target: Vector2i = cell + _facing_to_direction(heading)
	if is_blocked.is_valid():
		var blocked: bool = is_blocked.call(target)
		if blocked:
			return
	_is_busy = true
	cell = target
	var destination: Vector3 = cell_to_world.call(target)
	var tween: Tween = create_tween()
	tween.tween_property(self, "position", destination, STEP_SECONDS)
	await tween.finished
	_is_busy = false
	stepped.emit(cell)


## Turns 90 degrees: +1 is right, -1 is left.
func turn(direction: int) -> void:
	if _is_busy:
		return
	_is_busy = true
	facing = ((facing + direction + FACING_COUNT) % FACING_COUNT) as Facing
	var target_yaw: float = rotation.y - direction * QUARTER_TURN
	var tween: Tween = create_tween()
	tween.tween_property(self, "rotation:y", target_yaw, TURN_SECONDS)
	await tween.finished
	_is_busy = false
	turned.emit(facing)


func _facing_to_direction(value: Facing) -> Vector2i:
	match value:
		Facing.EAST:
			return Vector2i(1, 0)
		Facing.SOUTH:
			return Vector2i(0, 1)
		Facing.WEST:
			return Vector2i(-1, 0)
		_:
			return Vector2i(0, -1)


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


func is_busy() -> bool:
	return _is_busy
