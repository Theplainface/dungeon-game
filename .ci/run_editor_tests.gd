extends SceneTree
## Runs every EditorScript regression test (scripts/debug/m*_test.gd) headless.
## Invoke with: godot --headless --editor --path . --script res://.ci/run_editor_tests.gd
## Exits 1 if any test exposes _failures > 0.

func _initialize() -> void:
	var dir: DirAccess = DirAccess.open("res://scripts/debug")
	var total_fail: int = 0
	var names: Array[String] = []
	for f: String in dir.get_files():
		if f.begins_with("m") and f.ends_with("_test.gd"):
			names.append(f)
	names.sort()
	for f: String in names:
		var path: String = "res://scripts/debug/" + f
		var src: String = FileAccess.get_file_as_string(path)
		if not src.contains("extends EditorScript"):
			continue
		var script: GDScript = load(path)
		var inst: Object = script.new()
		inst.call("_run")
		var fails: Variant = inst.get("_failures")
		var checks: Variant = inst.get("_checks")
		print("RESULT ", f, " checks=", checks, " failures=", fails)
		if fails != null:
			total_fail += int(fails)
	print("TOTAL_EDITOR_FAILURES ", total_fail)
	quit(1 if total_fail > 0 else 0)
