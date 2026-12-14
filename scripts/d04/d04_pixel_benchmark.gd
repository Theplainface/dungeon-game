extends Control
## D04 in-engine pixel benchmark (Moonlit Pixel, D-055).
## The whole game view renders into a 640x360 SubViewport with nearest filtering and is
## shown at the largest whole-number scale that fits the window (x2 at 720p, x3 at 1080p,
## x4 at 1440p, x6 at 4K). Nothing here changes project-wide settings: while this scene is
## open it switches the window's content scaling off (the project's canvas_items stretch would
## otherwise rescale by a non-whole factor) and restores it when the scene exits.
##
## Keys: Tab view | C original/crisp art | 1-4 resolution preset (720p/1080p/1440p/4K)
##       F11 fullscreen | V vsync | Backspace reset stats | P print a copyable result line | Esc quit
## The readout also shows the display path: window size (and the requested size if the OS gave a
## different one), monitor size, DPI with the matching Windows scale %, and whether the stage is
## drawn 1:1 (content scaling off, scale factor 1, whole-pixel offset).
## Stats ignore a short warm-up after start, view/size/mode changes and resets, so the
## startup/shader-compile hitch does not count as "worst".

const BASE_SIZE: Vector2i = Vector2i(640, 360)
const WARMUP_SEC: float = 2.0
const MAX_SAMPLES: int = 200000
const ASSET_DIR: String = "res://assets/d04/"
const CRISP_DIR: String = "res://assets/d04/crisp/"
const PRESETS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const EMBEDDED_NOTICE: String = "Embedded in editor: F11 and resolution keys unavailable.\nGame tab › ⋮ menu (top-right) › untick \"Embed Game on Next Play\",\nthen run the scene again (F6)."

@onready var _container: SubViewportContainer = $StageContainer
@onready var _stage: SubViewport = $StageContainer/Stage
@onready var _combat: Node2D = $StageContainer/Stage/CombatView
@onready var _menu: Node2D = $StageContainer/Stage/MenuView
@onready var _readout: Label = $Hud/Readout

## -1 = ask the engine; 0/1 = forced (used by the headless test).
var embedded_override: int = -1
var notice: String = ""

var _samples: PackedFloat32Array = PackedFloat32Array()
var _warmup_left: float = WARMUP_SEC
var _since_label: float = 0.0
var _vsync_was: int = DisplayServer.VSYNC_ENABLED
var _vsync_off: bool = false
var _prev_scale_mode: int = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
var _requested: Vector2i = Vector2i.ZERO
var crisp: bool = false
## node -> [original texture or SpriteFrames, crisp one, crisp offset]
var _art: Dictionary = {}


static func integer_scale_for(window_size: Vector2i) -> int:
	return maxi(1, mini(window_size.x / BASE_SIZE.x, window_size.y / BASE_SIZE.y))


## Average FPS, 1% low FPS (average of the slowest 1% of frames) and worst frame in ms.
static func summarize(frame_times: PackedFloat32Array) -> Dictionary:
	var n: int = frame_times.size()
	if n == 0:
		return {"samples": 0, "seconds": 0.0, "avg_fps": 0.0, "low1_fps": 0.0, "worst_ms": 0.0}
	var total: float = 0.0
	for t: float in frame_times:
		total += t
	var sorted: PackedFloat32Array = frame_times.duplicate()
	sorted.sort()
	var k: int = maxi(1, n / 100)
	var slow: float = 0.0
	for i: int in range(n - k, n):
		slow += sorted[i]
	slow /= k
	return {"samples": n, "seconds": total, "avg_fps": n / total if total > 0.0 else 0.0,
		"low1_fps": 1.0 / slow if slow > 0.0 else 0.0, "worst_ms": sorted[n - 1] * 1000.0}


## Top-left of the stage in window pixels. Always whole pixels, so the nearest upscale lands
## every stage pixel on an exact s x s block (no half-pixel seams).
static func stage_offset(window_size: Vector2i) -> Vector2i:
	var s: int = integer_scale_for(window_size)
	return Vector2i((window_size.x - BASE_SIZE.x * s) / 2, (window_size.y - BASE_SIZE.y * s) / 2)


## Path of the crisp variant of an asset ("" if it isn't an assets/d04 texture).
static func crisp_path(path: String) -> String:
	if not path.begins_with(ASSET_DIR) or path.begins_with(CRISP_DIR):
		return ""
	return CRISP_DIR + path.trim_prefix(ASSET_DIR)


## Windows display scale (100/125/150/...) implied by a monitor DPI (96 dpi = 100%).
static func scale_percent_for_dpi(dpi: int) -> int:
	return int(roundf(dpi * 100.0 / 96.0 / 25.0) * 25.0) if dpi > 0 else 100


const TITLE_BAR_ALLOWANCE: int = 48


## What a resolution preset key should do: "embedded", "windowed", "fullscreen" or "too_big".
static func plan_preset(target: Vector2i, screen: Vector2i, usable: Vector2i, embedded: bool) -> String:
	if embedded:
		return "embedded"
	# Leave room for the title bar: the preset sets the client area, the frame comes on top.
	if target.x <= usable.x and target.y + TITLE_BAR_ALLOWANCE <= usable.y:
		return "windowed"
	if target == screen:
		return "fullscreen"
	return "too_big"


func _ready() -> void:
	var win: Window = get_window()
	_prev_scale_mode = win.content_scale_mode
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if _has_window():
		_vsync_was = DisplayServer.window_get_vsync_mode()
		_set_vsync_off(true)
	if is_embedded():
		notice = EMBEDDED_NOTICE
	get_viewport().size_changed.connect(_on_size_changed)
	_collect_art(_stage)
	_relayout()


func _exit_tree() -> void:
	get_window().content_scale_mode = _prev_scale_mode
	if _has_window() and _vsync_off:
		DisplayServer.window_set_vsync_mode(_vsync_was)


func is_embedded() -> bool:
	if embedded_override >= 0:
		return embedded_override == 1
	return Engine.is_embedded_in_editor()


func _has_window() -> bool:
	return DisplayServer.get_name() != "headless"


func _set_vsync_off(off: bool) -> void:
	_vsync_off = off
	if _has_window():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if off else _vsync_was)
	reset_stats()


func reset_stats() -> void:
	_samples.clear()
	_warmup_left = WARMUP_SEC


func sample_count() -> int:
	return _samples.size()


func in_warmup() -> bool:
	return _warmup_left > 0.0


func _on_size_changed() -> void:
	_relayout()
	reset_stats()


func _relayout() -> void:
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	var s: int = integer_scale_for(win)
	_container.scale = Vector2(s, s)
	_container.position = Vector2(stage_offset(win))
	_readout.add_theme_font_size_override("font_size", maxi(16, 6 * s))


func show_view(menu: bool) -> void:
	_menu.visible = menu
	_combat.visible = not menu
	reset_stats()


func _collect_art(n: Node) -> void:
	for c: Node in n.get_children():
		_collect_art(c)
	var sp: Sprite2D = n as Sprite2D
	if sp != null and sp.texture != null:
		var cp: String = crisp_path(sp.texture.resource_path)
		if cp != "" and ResourceLoader.exists(cp):
			var ct: Texture2D = load(cp)
			_art[n] = [sp.texture, ct, -Vector2((ct.get_size() - sp.texture.get_size()) / 2.0).round()]
	var an: AnimatedSprite2D = n as AnimatedSprite2D
	if an != null and an.sprite_frames != null:
		var sf: SpriteFrames = an.sprite_frames.duplicate()
		var off: Vector2 = Vector2.ZERO
		var ok: bool = true
		for anim: StringName in sf.get_animation_names():
			for i: int in sf.get_frame_count(anim):
				var t: Texture2D = sf.get_frame_texture(anim, i)
				var cp: String = crisp_path(t.resource_path)
				if cp == "" or not ResourceLoader.exists(cp):
					ok = false
					continue
				var ct: Texture2D = load(cp)
				off = -Vector2((ct.get_size() - t.get_size()) / 2.0).round()
				sf.set_frame(anim, i, ct, sf.get_frame_duration(anim, i))
		if ok:
			_art[n] = [an.sprite_frames, sf, off]


func crisp_node_count() -> int:
	return _art.size()


func set_crisp(on: bool) -> void:
	crisp = on
	for n: Node in _art:
		var e: Array = _art[n]
		if n is Sprite2D:
			(n as Sprite2D).texture = e[1] if on else e[0]
			(n as Sprite2D).offset = e[2] if on else Vector2.ZERO
		elif n is AnimatedSprite2D:
			var an: AnimatedSprite2D = n
			var frame: int = an.frame
			an.sprite_frames = e[1] if on else e[0]
			an.offset = e[2] if on else Vector2.ZERO
			an.play("idle")
			an.frame = frame
	reset_stats()


## Display-path facts for the readout and the P line.
func display_info() -> Dictionary:
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	var w: Window = get_window()
	var has: bool = _has_window()
	var dpi: int = DisplayServer.screen_get_dpi() if has else 96
	var one_to_one: bool = w.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED \
		and is_equal_approx(w.content_scale_factor, 1.0) and _container.position == Vector2(stage_offset(win)) \
		and (not has or is_embedded() or DisplayServer.window_get_size() == win)
	return {"window": win, "requested": _requested, "screen": DisplayServer.screen_get_size() if has else Vector2i.ZERO,
		"dpi": dpi, "scale_pct": scale_percent_for_dpi(dpi), "os_scale": DisplayServer.screen_get_scale() if has else 1.0,
		"hidpi": bool(ProjectSettings.get_setting("display/window/dpi/allow_hidpi", true)), "one_to_one": one_to_one}


## Exclusive fullscreen: on Windows, plain "Fullscreen" leaves a 1 px line at the bottom of the
## screen (2560x1439 on a 1440p monitor), which would drop the whole-number scale from x4 to x3.
const FULLSCREEN_MODE: int = DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


static func is_fullscreen_mode(mode: int) -> bool:
	return mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN


func mode_name() -> String:
	if is_embedded():
		return "embedded"
	if not _has_window():
		return "windowed"
	match DisplayServer.window_get_mode():
		DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
			return "exclusive fullscreen"
		DisplayServer.WINDOW_MODE_FULLSCREEN:
			return "fullscreen"
		DisplayServer.WINDOW_MODE_MAXIMIZED:
			return "maximized"
	return "windowed"


func toggle_fullscreen() -> void:
	if is_embedded():
		notice = EMBEDDED_NOTICE
		return
	if not _has_window():
		return
	var fs: bool = is_fullscreen_mode(DisplayServer.window_get_mode())
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else FULLSCREEN_MODE)
	_requested = Vector2i.ZERO
	notice = ""
	reset_stats()


func apply_preset(index: int) -> String:
	var target: Vector2i = PRESETS[index]
	var screen: Vector2i = DisplayServer.screen_get_size() if _has_window() else Vector2i.ZERO
	var usable: Vector2i = DisplayServer.screen_get_usable_rect().size if _has_window() else Vector2i.ZERO
	var plan: String = plan_preset(target, screen, usable, is_embedded())
	_requested = target if plan == "windowed" or plan == "fullscreen" else Vector2i.ZERO
	match plan:
		"embedded":
			notice = EMBEDDED_NOTICE
		"windowed":
			if _has_window():
				var w: Window = get_window()
				if w.mode != Window.MODE_WINDOWED:
					w.mode = Window.MODE_WINDOWED
				w.size = target
				w.position = DisplayServer.screen_get_position() + (screen - target) / 2
			notice = ""
		"fullscreen":
			if _has_window():
				DisplayServer.window_set_mode(FULLSCREEN_MODE)
			notice = "%dx%d is this monitor's full size, so it uses exclusive fullscreen\n(a window that big can't fit with a title bar and taskbar)." % [target.x, target.y]
		"too_big":
			notice = "%dx%d does not fit this monitor (%dx%d).\nTest it on a larger monitor, or skip it." % [target.x, target.y, screen.x, screen.y]
	reset_stats()
	return plan


func result_line() -> String:
	var st: Dictionary = summarize(_samples)
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	var mode: String = mode_name()
	var d: Dictionary = display_info()
	return "D04 bench | view %s | art %s | %dx%d %s | scale x%d | vsync %s | avg %.0f fps | 1%% low %.0f fps | worst %.2f ms | %.0f s, %d frames | screen %dx%d, %d dpi (~%d%%), 1:1 %s" % [
		"menu" if _menu.visible else "combat", "crisp" if crisp else "original", win.x, win.y, mode, integer_scale_for(win),
		"off" if _vsync_off else "on", st.avg_fps, st.low1_fps, st.worst_ms, st.seconds, st.samples,
		d.screen.x, d.screen.y, d.dpi, d.scale_pct, "yes" if d.one_to_one else "NO"]


func print_result() -> String:
	var line: String = result_line()
	print(line)
	if _has_window():
		DisplayServer.clipboard_set(line)
	notice = "Printed to Output and copied to clipboard."
	return line


func _unhandled_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.physical_keycode:
		KEY_TAB:
			show_view(not _menu.visible)
		KEY_V:
			_set_vsync_off(not _vsync_off)
		KEY_C:
			set_crisp(not crisp)
		KEY_F11:
			toggle_fullscreen()
		KEY_1, KEY_2, KEY_3, KEY_4:
			apply_preset(key.physical_keycode - KEY_1)
		KEY_BACKSPACE:
			reset_stats()
		KEY_P:
			print_result()
		KEY_ESCAPE:
			get_tree().quit()
		_:
			return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _warmup_left > 0.0:
		_warmup_left -= delta
	else:
		if _samples.size() >= MAX_SAMPLES:
			_samples = _samples.slice(MAX_SAMPLES / 2)
		_samples.append(delta)
	_since_label += delta
	if _since_label < 0.25:
		return
	_since_label = 0.0
	var st: Dictionary = summarize(_samples)
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	var stats: String
	if in_warmup():
		stats = "FPS %d   warming up %.1f s..." % [Engine.get_frames_per_second(), _warmup_left]
	else:
		stats = "FPS %d   avg %.0f   1%% low %.0f   worst %.2f ms   (%.0f s)" % [
			Engine.get_frames_per_second(), st.avg_fps, st.low1_fps, st.worst_ms, st.seconds]
	var d: Dictionary = display_info()
	var got: String = "client %dx%d %s" % [win.x, win.y, mode_name()]
	if d.requested != Vector2i.ZERO and d.requested != win:
		got = "client %dx%d %s (asked %dx%d)" % [win.x, win.y, mode_name(), d.requested.x, d.requested.y]
	var lines: PackedStringArray = [stats,
		"%s   scale x%d   vsync %s   view %s   art %s" % [got, integer_scale_for(win),
			"off" if _vsync_off else "on", "menu" if _menu.visible else "combat", "crisp" if crisp else "original"],
		"screen %dx%d   %d dpi (~%d%% Windows scale)   1:1 %s" % [d.screen.x, d.screen.y, d.dpi, d.scale_pct,
			"yes" if d.one_to_one else "NO"],
		"Tab view   C art   1-4 720p/1080p/1440p/4K   F11 fullscreen",
		"V vsync   Backspace reset stats   P print line   Esc quit"]
	if notice != "":
		lines.append(notice)
	_readout.text = "\n".join(lines)
