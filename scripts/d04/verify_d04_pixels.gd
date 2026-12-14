extends SceneTree
## Proves the D04 display path is pixel-exact: at each Q13 preset (plus two sizes with letterbox offsets), the window's pixels inside the
## stage rectangle must equal the 640x360 stage upscaled by nearest-neighbour at the whole-number
## scale (every stage pixel is an exact s x s block, no blending, no half-pixel seams), and every
## stage pixel must be a palette colour (no filtering inside the stage). Runs for original and crisp
## art. Particles and the readout are hidden for the check (particles are additive by design).
## Needs a real renderer (not --headless). Linux without a GPU:
##   xvfb-run -a -s "-screen 0 3900x2200x24" godot --rendering-driver opengl3 --path . --script res://scripts/d04/verify_d04_pixels.gd
## Also saves screenshots (particles and readout on) to user://d04_capture/.

const SCENE: String = "res://scenes/d04/d04_pixel_benchmark.tscn"
const PALETTE: String = "res://assets/d04/moonlit_palette.hex"
const SIZES: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160),
		Vector2i(1366, 768), Vector2i(2560, 1377)]  # last two: odd letterbox offsets

var _fail: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("user://d04_capture")
	var allowed: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(PALETTE).split("\n", false):
		allowed[line.strip_edges().to_lower()] = true
	var bench: Control = (load(SCENE) as PackedScene).instantiate()
	root.add_child(bench)
	var stage_vp: SubViewport = bench.get_node("StageContainer/Stage")
	for crisp: bool in [false, true]:
		bench.set_crisp(crisp)
		var art: String = "crisp" if crisp else "original"
		for size: Vector2i in SIZES:
			DisplayServer.window_set_size(size)
			root.size = size
			for i: int in 30:
				await process_frame
			var got: Vector2i = Vector2i(root.get_visible_rect().size)
			_shot(bench, root, "combat_%s_%dx%d" % [art, got.x, got.y])
			_set_extras(bench, false)
			for i: int in 6:
				await process_frame
			var win: Image = root.get_texture().get_image()
			var stage: Image = stage_vp.get_texture().get_image()
			win.convert(Image.FORMAT_RGB8)
			stage.convert(Image.FORMAT_RGB8)
			if got == SIZES[0]:
				_set_extras(bench, true)
				for i: int in 6:
					await process_frame
				stage_vp.get_texture().get_image().save_png("user://d04_capture/combat_%s_native_640x360.png" % art)
				_set_extras(bench, false)
				for i: int in 6:
					await process_frame
			var s: int = bench.integer_scale_for(got)
			var o: Vector2i = bench.stage_offset(got)
			var expected: Image = stage.duplicate()
			expected.resize(640 * s, 360 * s, Image.INTERPOLATE_NEAREST)
			var region: Image = win.get_region(Rect2i(o, Vector2i(640 * s, 360 * s)))
			var exact: bool = region.get_data() == expected.get_data()
			var off: int = 0
			for y: int in 360:
				for x: int in 640:
					if not allowed.has(stage.get_pixel(x, y).to_html(false)):
						off += 1
			_report(exact and off == 0, "%s %dx%d (asked %dx%d): scale x%d offset %s, window == nearest x%d of stage: %s, off-palette stage pixels: %d" % [
				art, got.x, got.y, size.x, size.y, s, o, s, exact, off])
			_set_extras(bench, true)
			if got == Vector2i(2560, 1440):
				bench.show_view(true)
				for i: int in 60:
					await process_frame
				_shot(bench, root, "menu_%s_%dx%d" % [art, got.x, got.y])
				stage_vp.get_texture().get_image().save_png("user://d04_capture/menu_%s_native_640x360.png" % art)
				bench.show_view(false)
	print("verify_d04_pixels: %s" % ("ALL PIXEL-EXACT" if _fail == 0 else "%d FAILED" % _fail))
	quit(1 if _fail else 0)


func _set_extras(bench: Node, on: bool) -> void:
	bench.get_node("Hud/Readout").visible = on
	for p: Node in bench.find_children("*", "CPUParticles2D", true, false):
		(p as CPUParticles2D).visible = on


func _shot(bench: Node, vp: Viewport, name: String) -> void:
	var path: String = "user://d04_capture/%s.png" % name
	vp.get_texture().get_image().save_png(path)
	print("captured ", ProjectSettings.globalize_path(path))


func _report(ok: bool, what: String) -> void:
	if not ok:
		_fail += 1
	print(("OK   " if ok else "FAIL ") + what)
