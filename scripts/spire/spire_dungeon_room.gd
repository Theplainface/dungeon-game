extends DungeonRoom

const Validator = preload("res://scripts/spire/spire_floor_validator.gd")
const ENCOUNTER_COLOR: Color = Color(0.9, 0.2, 0.15)
const TELEPORT_COLOR: Color = Color(0.2, 0.6, 1.0)

signal encounter_entered(cell: Vector2i)
signal teleport_entered

# Assigned by the controller before this scene enters the tree.
var floor_data: Dictionary = {}
var _encounter_markers: Dictionary[Vector2i, MeshInstance3D] = {}
var _teleport_marker: MeshInstance3D


func _ready() -> void:
	var problems: PackedStringArray = Validator.validate(floor_data)
	if not problems.is_empty():
		_player.set_process(false)
		push_error("Spire floor rejected: %s" % "; ".join(problems))
		return
	floor_data = floor_data.duplicate(true)
	_rows = floor_data["rows"]
	super._ready()
	var encounters: Array = floor_data["encounters"]
	for cell: Vector2i in encounters:
		_encounter_markers[cell] = _make_marker(cell, ENCOUNTER_COLOR)
	_teleport_marker = _make_marker(floor_data["teleport"], TELEPORT_COLOR)
	_player.stepped.connect(_on_player_stepped)


func set_exploration_enabled(enabled: bool) -> void:
	_player.set_process(enabled)


func clear_encounter_marker(cell: Vector2i) -> void:
	if _encounter_markers.has(cell):
		_encounter_markers[cell].visible = false


func set_teleport_active() -> void:
	if _teleport_marker != null:
		_teleport_marker.scale = Vector3(1.5, 1.0, 1.5)


func return_to_teleport() -> void:
	var cell: Vector2i = floor_data["teleport"]
	_player.place(cell, cell_to_world(cell), GridPlayer.Facing.NORTH)
	# place() is instantaneous and does not emit the movement signals.
	_player.turned.emit(_player.facing)


func get_player_cell() -> Vector2i:
	return _player.cell


func _on_player_stepped(cell: Vector2i) -> void:
	if _encounter_markers.has(cell) and _encounter_markers[cell].visible:
		encounter_entered.emit(cell)
	elif cell == Vector2i(floor_data["teleport"]):
		teleport_entered.emit()


func _make_marker(cell: Vector2i, color: Color) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = 0.4
	mesh.bottom_radius = 0.4
	mesh.height = 0.08
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	var marker: MeshInstance3D = MeshInstance3D.new()
	marker.mesh = mesh
	marker.position = cell_to_world(cell) + Vector3(0.0, 0.06, 0.0)
	add_child(marker)
	return marker
