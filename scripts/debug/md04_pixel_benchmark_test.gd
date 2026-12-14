extends SceneTree
## Headless smoke test for the D04 pixel benchmark (scenes/d04/d04_pixel_benchmark.tscn).
## Checks the 640x360 nearest-filtered stage, integer scaling, palette-only assets,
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

	_check_palette()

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
	bench.queue_free()
	await process_frame
	_check(root.content_scale_mode == Window.CONTENT_SCALE_MODE_CANVAS_ITEMS, "window content scaling restored on exit")
	_finish()


func _check_palette() -> void:
	var allowed: Dictionary = {}
	for line: String in FileAccess.get_file_as_string(PALETTE).split("\n", false):
		allowed[line.strip_edges().to_lower()] = true
	_check(allowed.size() >= 30, "palette file loads")
	var dir: DirAccess = DirAccess.open(ASSETS)
	var files: int = 0
	for f: String in dir.get_files():
		if not f.ends_with(".png"):
			continue
		files += 1
		var img: Image = Image.new()
		var err: int = img.load_png_from_buffer(FileAccess.get_file_as_bytes(ASSETS + f))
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
	_check(files >= 13, "all quantized assets found (%d)" % files)


func _finish() -> void:
	print("MD04 pixel benchmark: %d checks, %d failures" % [_checks, _failures])
	quit(1 if _failures > 0 else 0)
