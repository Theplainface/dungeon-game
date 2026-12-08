@tool
extends EditorScript

const ROOT: String = "res://content/enemies"


func _action(id: StringName, display: String, target: StringName, kind: StringName, amount: float) -> EnemyAction:
	var action: EnemyAction = EnemyAction.new()
	action.id = id
	action.display_name = display
	action.target = target
	action.effect = EffectData.new()
	action.effect.kind = kind
	action.effect.amount = amount
	return action


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))

	var enemy: EnemyData = EnemyData.new()
	enemy.id = &"enemy_light_test"
	enemy.display_name = "Placeholder Light Enemy"
	enemy.tier = &"light"
	enemy.base_stats = {&"max_hp": 24.0, &"speed": 6.0}
	enemy.actions.assign([
		_action(&"claw", "Claw", &"opponent", &"damage", 6.0),
		_action(&"brace", "Brace", &"self", &"block", 5.0),
	])

	var path: String = "%s/%s.tres" % [ROOT, enemy.id]
	var err: Error = ResourceSaver.save(enemy, path)
	if err != OK:
		push_error("Failed to save %s (error %d)" % [path, err])
		return

	var loaded: EnemyData = load(path) as EnemyData
	if loaded == null:
		push_error("Could not load %s" % path)
	else:
		print(loaded.describe())
