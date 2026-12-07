extends Node3D
## M1 playground: wires the cube, the goal zone and the HUD together.

const START_MESSAGE: String = "Move with WASD or the arrow keys"
const GOAL_MESSAGE: String = "Goal reached!"

var _goal_reached: bool = false

@onready var _cube: CubeMover = $Cube
@onready var _goal: Area3D = $Goal
@onready var _status_label: Label = $Hud/StatusLabel


func _ready() -> void:
	_cube.moved.connect(_on_cube_moved)
	_goal.body_entered.connect(_on_goal_body_entered)
	_status_label.text = START_MESSAGE


func _on_cube_moved(distance_total: float) -> void:
	if _goal_reached:
		return
	_status_label.text = "Distance: %.1f m" % distance_total


func _on_goal_body_entered(body: Node3D) -> void:
	if body == _cube:
		_goal_reached = true
		_status_label.text = GOAL_MESSAGE
