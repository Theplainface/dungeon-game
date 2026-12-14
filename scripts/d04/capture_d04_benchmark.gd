extends SceneTree
## Saves screenshots of the D04 benchmark (combat and menu views) to user://d04_capture/.
## Optional: pass "-- --size=1280x720" to capture another window size.
## Needs a real renderer (not --headless), e.g. on Linux without a GPU:
##   xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --resolution 1920x1080 --path . --script res://scripts/d04/capture_d04_benchmark.gd

const SCENE: String = "res://scenes/d04/d04_pixel_benchmark.tscn"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://d04_capture")
	var want: Vector2i = Vector2i(1920, 1080)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--size="):
			var parts: PackedStringArray = arg.trim_prefix("--size=").split("x")
			want = Vector2i(int(parts[0]), int(parts[1]))
	root.size = want
	DisplayServer.window_set_size(want)
	for i: int in 10:
		await process_frame
	var bench: Control = (load(SCENE) as PackedScene).instantiate()
	root.add_child(bench)
	for view: String in ["combat", "menu"]:
		bench.show_view(view == "menu")
		for i: int in 90:
			await process_frame
		var img: Image = root.get_texture().get_image()
		var path: String = "user://d04_capture/d04_%s_%dx%d.png" % [view, img.get_width(), img.get_height()]
		img.save_png(path)
		print("captured ", ProjectSettings.globalize_path(path))
		var stage: Image = (bench.get_node("StageContainer/Stage") as SubViewport).get_texture().get_image()
		stage.save_png("user://d04_capture/d04_%s_native_640x360.png" % view)
	quit(0)
