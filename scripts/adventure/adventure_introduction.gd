extends Node3D
## Standalone demo introduction. No Adventure combat or player fishing.

const Layout = preload("res://scripts/adventure/adventure_introduction_layout.gd")
const PLAYER_SCENE: PackedScene = preload("res://scenes/m2/grid_player.tscn")
const GROUND_COLOR: Color = Color(0.22, 0.24, 0.18)
const WATER_COLOR: Color = Color(0.08, 0.22, 0.26)
const ROCK_COLOR: Color = Color(0.24, 0.25, 0.25)
const WOOD_COLOR: Color = Color(0.29, 0.20, 0.12)


@export var background_preview: bool = false


func _ready() -> void:
	_build_lighting()
	_build_shore()
	_build_character()
	if background_preview:
		return
	var player: GridPlayer = PLAYER_SCENE.instantiate() as GridPlayer
	player.name = "GridPlayer"
	add_child(player)
	player.is_blocked = Layout.is_blocked
	player.cell_to_world = Layout.cell_to_world
	player.place(Layout.START_CELL, Layout.cell_to_world(Layout.START_CELL), GridPlayer.Facing.NORTH)
	_build_hud()


func _build_lighting() -> void:
	var environment: Environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.12, 0.16, 0.19)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.60, 0.67, 0.72)
	environment.ambient_light_energy = 0.7
	var world: WorldEnvironment = WorldEnvironment.new()
	world.name = "ShoreEnvironment"
	world.environment = environment
	add_child(world)
	var light: DirectionalLight3D = DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-55.0, -25.0, 0.0)
	light.light_color = Color(0.79, 0.85, 0.92)
	light.light_energy = 0.9
	add_child(light)


func _build_shore() -> void:
	for y: int in range(Layout.ROWS.size()):
		for x: int in range(Layout.ROWS[y].length()):
			var cell: Vector2i = Vector2i(x, y)
			var center: Vector3 = Layout.cell_to_world(cell)
			var tile: String = Layout.get_tile(cell)
			match tile:
				"#":
					_box("BoundaryRock", center + Vector3(0.0, 0.65, 0.0), Vector3(2.0, 1.3, 2.0), ROCK_COLOR)
				"~":
					_box("Water", center + Vector3(0.0, -0.16, 0.0), Vector3(2.0, 0.12, 2.0), WATER_COLOR)
				"F":
					_box("FishingPier", center + Vector3(0.0, -0.1, 0.0), Vector3(2.0, 0.2, 2.0), WOOD_COLOR)
				_:
					_box("Ground", center + Vector3(0.0, -0.15, 0.0), Vector3(2.0, 0.3, 2.0), GROUND_COLOR)


func _build_character() -> void:
	var base: Vector3 = Layout.cell_to_world(Layout.CHARACTER_CELL)
	_box("CharacterBody", base + Vector3(0.0, 0.85, 0.0), Vector3(0.55, 1.1, 0.4), Color(0.26, 0.20, 0.16))
	_box("CharacterHead", base + Vector3(0.0, 1.57, 0.0), Vector3(0.36, 0.36, 0.36), Color(0.58, 0.49, 0.39))
	_box("CharacterHat", base + Vector3(0.0, 1.79, 0.0), Vector3(0.65, 0.12, 0.6), WOOD_COLOR)
	_box("LeftBoot", base + Vector3(-0.17, 0.15, 0.0), Vector3(0.2, 0.3, 0.4), ROCK_COLOR)
	_box("RightBoot", base + Vector3(0.17, 0.15, 0.0), Vector3(0.2, 0.3, 0.4), ROCK_COLOR)
	var hand: Vector3 = base + Vector3(0.3, 1.05, -0.25)
	var tip: Vector3 = base + Vector3(0.3, 2.1, -1.65)
	var float_position: Vector3 = base + Vector3(0.3, -0.03, -2.0)
	_segment("FishingRod", hand, tip, 0.035, WOOD_COLOR)
	_segment("FishingLine", tip, float_position, 0.006, Color(0.72, 0.75, 0.73))
	var fishing_float: MeshInstance3D = _box("FishingFloat", float_position, Vector3(0.1, 0.12, 0.1), Color(0.8, 0.3, 0.2))
	var bob: Tween = create_tween().set_loops()
	bob.tween_property(fishing_float, "position:y", float_position.y + 0.04, 1.2)
	bob.tween_property(fishing_float, "position:y", float_position.y, 1.2)


func _build_hud() -> void:
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "IntroductionHud"
	add_child(layer)
	var label: Label = Label.new()
	label.position = Vector2(16.0, 16.0)
	label.text = "Adventure — fishing introduction\nWASD / arrows: walk    Q / E: turn\nAdventure combat and player fishing are not available in this demo."
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)


func _box(node_name: String, center: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.position = center
	add_child(instance)
	return instance


func _segment(node_name: String, start: Vector3, end: Vector3, thickness: float, color: Color) -> void:
	var direction: Vector3 = end - start
	var instance: MeshInstance3D = _box(node_name, (start + end) / 2.0, Vector3(thickness, direction.length(), thickness), color)
	instance.quaternion = Quaternion(Vector3.UP, direction.normalized())


func can_save_run() -> bool:
	var player: GridPlayer = get_node_or_null("GridPlayer") as GridPlayer
	return not background_preview and player != null and not player.is_busy()


func export_run_state() -> Dictionary:
	if not can_save_run():
		return {}
	var player: GridPlayer = get_node("GridPlayer") as GridPlayer
	return {"cell": [player.cell.x, player.cell.y], "facing": int(player.facing)}


static func validate_run_state(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary):
		errors.append("Adventure state must be a dictionary.")
		return errors
	var data: Dictionary = value
	if data.size() != 2 or not data.has_all(["cell", "facing"]):
		errors.append("Adventure state has missing or unexpected fields.")
	var cell_value: Variant = data.get("cell")
	if not (cell_value is Array):
		errors.append("Adventure cell must be a two-number array.")
	elif cell_value.size() != 2:
		errors.append("Adventure cell must have two coordinates.")
	elif not _valid_save_integer(cell_value[0], 0, Layout.ROWS[0].length() - 1) or not _valid_save_integer(cell_value[1], 0, Layout.ROWS.size() - 1):
		errors.append("Adventure cell coordinates are invalid.")
	elif Layout.is_blocked(Vector2i(int(cell_value[0]), int(cell_value[1]))):
		errors.append("Adventure cell is not walkable.")
	if not _valid_save_integer(data.get("facing"), 0, GridPlayer.FACING_COUNT - 1):
		errors.append("Adventure facing is invalid.")
	return errors


func restore_run_state(value: Variant) -> bool:
	if not validate_run_state(value).is_empty() or not can_save_run():
		return false
	var data: Dictionary = value
	var coordinates: Array = data["cell"]
	var cell: Vector2i = Vector2i(int(coordinates[0]), int(coordinates[1]))
	var facing: GridPlayer.Facing = int(data["facing"]) as GridPlayer.Facing
	var player: GridPlayer = get_node("GridPlayer") as GridPlayer
	player.place(cell, Layout.cell_to_world(cell), facing)
	return true


static func _valid_save_integer(value: Variant, minimum: int, maximum: int) -> bool:
	if not (value is int or value is float):
		return false
	var number: float = float(value)
	return is_finite(number) and number == floorf(number) and number >= minimum and number <= maximum
