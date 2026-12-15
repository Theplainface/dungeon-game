extends SceneTree
## Headless smoke test for the D04 pixel benchmark (scenes/d04/d04_pixel_benchmark.tscn).
## Checks the 640x360 nearest-filtered stage, integer scaling and whole-pixel centring, the
## display path (no MSAA/FXAA, no content scaling, hidpi), palette-only original and crisp assets,
## the C art toggle,
## idle animations and the three-colour additive menu particles.
## GPU frame rate cannot be measured headless; see docs/demo-plan/D04-BENCHMARK.md.

const SCENE: String = "res://scenes/d04/d04_pixel_benchmark.tscn"
const PALETTE: String = "res://assets/d04/moonlit_palette.hex"
const ASSETS: String = "res://assets/d04/"

var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failures += 1
		print("FAIL: ", what)


func _run() -> void:
	var packed: PackedScene = load(SCENE)
	_check(packed != null, "scene loads")
	if packed == null:
		_finish()
		return
	var bench: Control = packed.instantiate()
	root.add_child(bench)
	await process_frame
	await process_frame

	var container: SubViewportContainer = bench.get_node_or_null("StageContainer")
	var stage: SubViewport = bench.get_node_or_null("StageContainer/Stage")
	_check(container != null and stage != null, "stage nodes exist")
	if stage != null:
		_check(stage.size == Vector2i(640, 360), "stage is 640x360")
		_check(stage.canvas_item_default_texture_filter == Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST, "stage uses nearest filtering")
		_check(stage.snap_2d_transforms_to_pixel, "stage snaps 2D transforms to pixels")
	if container != null:
		_check(container.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "container upscales with nearest")
		_check(not container.stretch, "container does not stretch the stage")
		_check(is_equal_approx(container.scale.x, roundf(container.scale.x)) and container.scale.x == container.scale.y, "container scale is a whole number")
	var script: GDScript = bench.get_script()
	for pair: Array in [[Vector2i(1280, 720), 2], [Vector2i(1920, 1080), 3], [Vector2i(2560, 1440), 4],
			[Vector2i(3840, 2160), 6], [Vector2i(1366, 768), 2], [Vector2i(800, 600), 1], [Vector2i(320, 200), 1]]:
		_check(script.integer_scale_for(pair[0]) == pair[1], "integer scale for %s is x%d" % [pair[0], pair[1]])
	_check(ProjectSettings.get_setting("display/window/stretch/mode") == "canvas_items", "project stretch mode untouched")
	_check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED, "window content scaling off while benchmark is open")

	_check_palette(ASSETS, 13)
	_check_palette(ASSETS + "crisp/", 11)
	_check_crisp_assets()

	for n: String in ["Gravewarden", "Beetle"]:
		var a: AnimatedSprite2D = bench.get_node_or_null("StageContainer/Stage/CombatView/" + n)
		_check(a != null, n + " exists")
		if a != null:
			_check(a.sprite_frames.has_animation("idle") and a.sprite_frames.get_frame_count("idle") == 4, n + " has a 4-frame idle")
			_check(a.is_playing() and a.animation == "idle", n + " idle is playing")
	_check(bench.get_node_or_null("StageContainer/Stage/CombatView/CardBulwark") is Sprite2D, "BULWARK card frame present")
	_check(bench.get_node_or_null("StageContainer/Stage/CombatView/Room") is Sprite2D, "room backdrop present")
	_check(bench.get_node_or_null("Hud/Readout") is Label, "FPS readout present")

	var menu: Node2D = bench.get_node_or_null("StageContainer/Stage/MenuView")
	_check(menu != null, "menu view exists")
	if menu != null:
		var seen: Dictionary = {}
		var emitters: int = 0
		for c: Node in menu.get_children():
			var p: CPUParticles2D = c as CPUParticles2D
			if p == null:
				continue
			emitters += 1
			seen[p.color.to_html(false)] = true
			_check(p.emitting and p.amount > 0, p.name + " emits")
			var mat: CanvasItemMaterial = p.material as CanvasItemMaterial
			_check(mat != null and mat.blend_mode == CanvasItemMaterial.BLEND_MODE_ADD, p.name + " is additive")
		_check(emitters >= 6, "at least two particle layers per colour")
		for hex: String in ["4ce08a", "a24dff", "f08a3a"]:
			_check(seen.has(hex), "menu particles include #" + hex)
		bench.show_view(true)
		_check(menu.visible and not bench.get_node("StageContainer/Stage/CombatView").visible, "Tab view switch shows menu")
	_check_display_path(bench, script)
	_check_crisp_toggle(bench, script)
	await _check_stats_and_keys(bench, script)
	bench.queue_free()
	await process_frame
	_check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "window content scaling restored on exit")
	_finish()


func _key(bench: Node, code: Key) -> void:
	var ev: InputEventKey = InputEventKey.new()
	ev.physical_keycode = code
	ev.keycode = code
	ev.pressed = true
	bench._unhandled_input(ev)


func _check_stats_and_keys(bench: Node, script: GDScript) -> void:
	# Presets for the Q13 matrix.
	_check(script.PRESETS == [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)], "presets are 720p/1080p/1440p/4K")
	# Stats on synthetic data: 990 frames at 1 ms, 10 frames at 10 ms.
	var times: PackedFloat32Array = PackedFloat32Array()
	for i: int in 990:
		times.append(0.001)
	for i: int in 10:
		times.append(0.010)
	var st: Dictionary = script.summarize(times)
	_check(st.samples == 1000, "summarize counts frames")
	_check(absf(st.seconds - 1.09) < 0.001, "summarize totals time")
	_check(absf(st.avg_fps - 1000.0 / 1.09) < 0.5, "avg fps = frames / time")
	_check(absf(st.low1_fps - 100.0) < 0.5, "1% low = average of slowest 1% (10 ms -> 100 fps)")
	_check(absf(st.worst_ms - 10.0) < 0.01, "worst ms is the slowest frame")
	_check(script.summarize(PackedFloat32Array()).samples == 0, "summarize handles no data")
	var tiny: Dictionary = script.summarize(PackedFloat32Array([0.002, 0.004]))
	_check(absf(tiny.low1_fps - 250.0) < 0.5, "1% low uses at least one frame")
	# Preset planning.
	var s1440: Vector2i = Vector2i(2560, 1440)
	var u1440: Vector2i = Vector2i(2560, 1392)
	_check(script.plan_preset(Vector2i(1920, 1080), s1440, u1440, false) == "windowed", "1080p fits a 1440p monitor windowed")
	_check(script.plan_preset(s1440, s1440, u1440, false) == "fullscreen", "monitor-sized preset uses fullscreen")
	_check(script.plan_preset(Vector2i(3840, 2160), s1440, u1440, false) == "too_big", "4K on a 1440p monitor is reported")
	_check(script.plan_preset(Vector2i(1280, 720), s1440, u1440, true) == "embedded", "embedded game cannot resize")
	_check(script.plan_preset(s1440, s1440, s1440, false) == "fullscreen", "1440p with an auto-hidden taskbar still goes fullscreen (title bar wouldn't fit)")
	_check(script.plan_preset(Vector2i(1920, 1080), Vector2i(1920, 1080), Vector2i(1920, 1040), false) == "fullscreen", "1080p preset on a 1080p monitor goes fullscreen")
	_check(script.plan_preset(Vector2i(2560, 1400), s1440, u1440, false) == "too_big", "a client that leaves no room for the title bar is refused")
	# Warm-up excludes early frames; Backspace resets.
	bench.reset_stats()
	_check(bench.in_warmup() and bench.sample_count() == 0, "reset starts a warm-up")
	bench._process(0.5)
	_check(bench.sample_count() == 0, "frames during warm-up are not sampled")
	bench._process(2.0)
	bench._process(0.01)
	bench._process(0.01)
	_check(not bench.in_warmup() and bench.sample_count() == 2, "frames after warm-up are sampled")
	_key(bench, KEY_BACKSPACE)
	_check(bench.sample_count() == 0 and bench.in_warmup(), "Backspace resets stats")
	# Embedded: F11 and presets show a notice instead of touching the window.
	bench.embedded_override = 1
	bench.notice = ""
	var mode_before: int = DisplayServer.window_get_mode()
	_key(bench, KEY_F11)
	_check(bench.notice.begins_with("Embedded in editor") and bench.notice.contains("Embed Game on Next Play"), "embedded F11 shows the how-to notice")
	_check(DisplayServer.window_get_mode() == mode_before, "embedded F11 leaves the window mode alone")
	bench.notice = ""
	_key(bench, KEY_2)
	_check(bench.notice.begins_with("Embedded in editor"), "embedded preset key shows the notice")
	bench.embedded_override = 0
	_check(bench.apply_preset(0) != "embedded", "not embedded: preset is attempted")
	# P line.
	bench.reset_stats()
	bench._process(3.0)
	for i: int in 100:
		bench._process(0.004)
	var line: String = bench.print_result()
	_check(line.begins_with("D04 bench | view "), "P line has a fixed prefix")
	for part: String in ["fps | 1% low ", "| worst ", "| scale x", "| vsync ", "100 frames"]:
		_check(line.contains(part), "P line contains '%s'" % part)
	_check(line.contains("avg 250 fps"), "P line reports avg fps")
	_check(bench.notice.contains("Output"), "P confirms in the readout")


func _check_display_path(bench: Node, script: GDScript) -> void:
	for size: Vector2i in [Vector2i(1152, 648), Vector2i(1280, 720), Vector2i(1366, 768), Vector2i(1365, 767),
			Vector2i(1920, 1080), Vector2i(1920, 1057), Vector2i(2560, 1440), Vector2i(2560, 1377), Vector2i(3840, 2160), Vector2i(3001, 1999)]:
		var s: int = script.integer_scale_for(size)
		var o: Vector2i = script.stage_offset(size)
		_check(o.x >= 0 and o.y >= 0 and o.x + 640 * s <= size.x and o.y + 360 * s <= size.y, "stage fits inside %s" % size)
		_check(absi(size.x - 640 * s - 2 * o.x) <= 1 and absi(size.y - 360 * s - 2 * o.y) <= 1, "stage centred at whole pixels in %s" % size)
	_check(script.stage_offset(Vector2i(2560, 1377)) == Vector2i(320, 148), "2560x1377 (1440p minus title bar) drops to x3, centred")
	var c: SubViewportContainer = bench.get_node("StageContainer")
	_check(c.position == c.position.round() and c.scale == c.scale.round(), "container position and scale are whole numbers")
	var stage: SubViewport = bench.get_node("StageContainer/Stage")
	_check(stage.snap_2d_vertices_to_pixel, "stage snaps 2D vertices to pixels")
	_check(not stage.use_hdr_2d and stage.msaa_2d == Viewport.MSAA_DISABLED and stage.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "stage has no 2D MSAA/FXAA/HDR")
	_check(not root.use_hdr_2d and root.msaa_2d == Viewport.MSAA_DISABLED and root.screen_space_aa == Viewport.SCREEN_SPACE_AA_DISABLED, "window has no 2D MSAA/FXAA")
	_check(is_equal_approx(root.content_scale_factor, 1.0), "window content scale factor is 1")
	_check(bool(ProjectSettings.get_setting("display/window/dpi/allow_hidpi", true)), "allow_hidpi is on (Windows won't bitmap-stretch the window)")
	for pair: Array in [[96, 100], [120, 125], [144, 150], [168, 175], [192, 200], [0, 100]]:
		_check(script.scale_percent_for_dpi(pair[0]) == pair[1], "%d dpi -> %d%%" % pair)
	_check(script.FULLSCREEN_MODE == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN, "fullscreen uses exclusive mode (Windows plain fullscreen is 1 px short)")
	_check(script.is_fullscreen_mode(DisplayServer.WINDOW_MODE_FULLSCREEN) and script.is_fullscreen_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN) and not script.is_fullscreen_mode(DisplayServer.WINDOW_MODE_WINDOWED), "both fullscreen modes are recognised")
	_check(script.integer_scale_for(Vector2i(2560, 1439)) == 3, "a 2560x1439 client (plain fullscreen) would only get x3")
	_check(script.plan_preset(Vector2i(2560, 1440), Vector2i(2560, 1440), Vector2i(2560, 1392), false) == "fullscreen", "preset 3 on Josh's 1440p monitor goes fullscreen")
	var d: Dictionary = bench.display_info()
	_check(d.one_to_one, "display_info reports a 1:1 path")
	for f: String in DirAccess.get_files_at(ASSETS) + DirAccess.get_files_at(ASSETS + "crisp/"):
		if not f.ends_with(".png.import"):
			continue
		var cfg: ConfigFile = ConfigFile.new()
		var path: String = (ASSETS if FileAccess.file_exists(ASSETS + f) else ASSETS + "crisp/") + f
		cfg.load(path)
		_check(cfg.get_value("params", "mipmaps/generate", true) == false and cfg.get_value("params", "compress/mode", 1) == 0, path.get_file() + " imports lossless without mipmaps")


func _check_crisp_toggle(bench: Node, script: GDScript) -> void:
	_check(script.crisp_path("res://assets/d04/room_crypt.png") == "res://assets/d04/crisp/room_crypt.png", "crisp path maps into crisp/")
	_check(script.crisp_path("res://assets/d04/crisp/room_crypt.png") == "" and script.crisp_path("res://x.png") == "", "crisp path ignores other files")
	_check(bench.crisp_node_count() == 5, "5 nodes have crisp art (room, menu, Gravewarden, beetle, card) (%d)" % bench.crisp_node_count())
	var room: Sprite2D = bench.get_node("StageContainer/Stage/CombatView/Room")
	var card: Sprite2D = bench.get_node("StageContainer/Stage/CombatView/CardBulwark")
	var gw: AnimatedSprite2D = bench.get_node("StageContainer/Stage/CombatView/Gravewarden")
	var orig_card: Texture2D = card.texture
	_key(bench, KEY_C)
	_check(bench.crisp, "C switches to crisp art")
	_check(room.texture.resource_path.contains("/crisp/") and card.texture.resource_path.contains("/crisp/"), "crisp textures applied")
	_check(gw.sprite_frames.get_frame_texture("idle", 0).resource_path.contains("/crisp/") and gw.is_playing(), "crisp idle frames applied and playing")
	_check(card.offset == Vector2(-1, -1) and gw.offset == Vector2(-1, -1) and room.offset == Vector2.ZERO, "outlined sprites shift (-1,-1) to stay in place")
	_check(bench.result_line().contains("art crisp"), "P line names the art set")
	_key(bench, KEY_C)
	_check(not bench.crisp and card.texture == orig_card and card.offset == Vector2.ZERO and not gw.sprite_frames.get_frame_texture("idle", 0).resource_path.contains("/crisp/"), "C again restores the original art")


func _check_crisp_assets() -> void:
	var colours: Dictionary = {}
	for f: String in DirAccess.get_files_at(ASSETS + "crisp/"):
		if not f.ends_with(".png"):
			continue
		var a: Image = Image.load_from_file(ASSETS + "crisp/" + f)
		var o: Image = Image.load_from_file(ASSETS + f)
		a.convert(Image.FORMAT_RGBA8)
		var grow: int = 0 if a.get_size() == Vector2i(640, 360) else 2
		_check(a.get_size() == o.get_size() + Vector2i(grow, grow), "crisp %s is the original size%s" % [f, " + 1 px outline" if grow else ""])
		for y: int in a.get_height():
			for x: int in a.get_width():
				var c: Color = a.get_pixel(x, y)
				if c.a8 == 255:
					colours[c.to_html(false)] = true
	_check(colours.size() >= 16 and colours.size() <= 20, "crisp set uses 16-20 colours (%d)" % colours.size())


func _check_palette(dir_path: String, expected: int) -> void:
	var allowed: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(PALETTE).split("\n", false):
		allowed[line.strip_edges().to_lower()] = true
	_check(allowed.size() >= 30, "palette file loads")
	var dir: DirAccess = DirAccess.open(dir_path)
	var files: int = 0
	for f: String in dir.get_files():
		if not f.ends_with(".png"):
			continue
		files += 1
		var img: Image = Image.new()
		var err: int = img.load_png_from_buffer(FileAccess.get_file_as_bytes(dir_path + f))
		_check(err == OK, f + " decodes")
		if err != OK:
			continue
		img.convert(Image.FORMAT_RGBA8)
		var bad: int = 0
		var semi: int = 0
		for y: int in img.get_height():
			for x: int in img.get_width():
				var c: Color = img.get_pixel(x, y)
				if c.a8 == 0:
					continue
				if c.a8 != 255:
					semi += 1
				elif not allowed.has(c.to_html(false)):
					bad += 1
		_check(bad == 0, "%s uses only palette colours (%d off-palette)" % [f, bad])
		_check(semi == 0, "%s has no semi-transparent pixels" % f)
	_check(files >= expected, "all quantized assets found in %s (%d)" % [dir_path, files])


func _finish() -> void:
	print("MD04 pixel benchmark: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
