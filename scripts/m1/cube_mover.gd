class_name CubeMover
extends CharacterBody3D
## M1 practice cube: moves on the floor with the move_* input actions.

signal moved(distance_total: float)

const SPEED: float = 5.0
const GRAVITY: float = 20.0

var _distance_total: float = 0.0


func _physics_process(delta: float) -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	velocity.x = input_dir.x * SPEED
	velocity.z = input_dir.y * SPEED
	# Gravity only while airborne so the cube settles on the floor.
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	move_and_slide()
	var step: float = Vector2(velocity.x, velocity.z).length() * delta
	if step > 0.0:
		_distance_total += step
		moved.emit(_distance_total)
