extends Control
## D04 in-engine pixel benchmark (Moonlit Pixel, D-055).
## The whole game view renders into a 640x360 SubViewport with nearest filtering and is
## shown at the largest whole-number scale that fits the window (x2 at 720p, x3 at 1080p,
## x4 at 1440p, x6 at 4K). Nothing here changes project-wide settings: while this scene is
## open it switches the window's content scaling off (the project's canvas_items stretch would
## otherwise rescale by a non-whole factor) and restores it when the scene exits.
##
## Keys: Tab view | 1-4 resolution preset (720p/1080p/1440p/4K) | F11 fullscreen | V vsync
##       Backspace reset stats | P print a copyable result line | Esc quit
## Stats ignore a short warm-up after start, view/size/mode changes and resets, so the
## startup/shader-compile hitch does not count as "worst".

const BASE_SIZE: Vector2i = Vector2i(640, 360)
const WARMUP_SEC: float = 2.0
const MAX_SAMPLES: int = 200000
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


## What a resolution preset key should do: "embedded", "windowed", "fullscreen" or "too_big".
static func plan_preset(target: Vector2i, screen: Vector2i, usable: Vector2i, embedded: bool) -> String:
	if embedded:
		return "embedded"
	if target.x <= usable.x and target.y <= usable.y:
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
	_container.position = Vector2((win - BASE_SIZE * s) / 2)
	_readout.add_theme_font_size_override("font_size", maxi(16, 6 * s))


func show_view(menu: bool) -> void:
	_menu.visible = menu
	_combat.visible = not menu
	reset_stats()


func toggle_fullscreen() -> void:
	if is_embedded():
		notice = EMBEDDED_NOTICE
		return
	if not _has_window():
		return
	var fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
	notice = ""
	reset_stats()


func apply_preset(index: int) -> String:
	var target: Vector2i = PRESETS[index]
	var screen: Vector2i = DisplayServer.screen_get_size() if _has_window() else Vector2i.ZERO
	var usable: Vector2i = DisplayServer.screen_get_usable_rect().size if _has_window() else Vector2i.ZERO
	var plan: String = plan_preset(target, screen, usable, is_embedded())
	match plan:
		"embedded":
			notice = EMBEDDED_NOTICE
		"windowed":
			if _has_window():
				if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
				DisplayServer.window_set_size(target)
				DisplayServer.window_set_position(DisplayServer.screen_get_position() + (screen - target) / 2)
			notice = ""
		"fullscreen":
			if _has_window():
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			notice = "%dx%d is this monitor's full size, so it uses fullscreen." % [target.x, target.y]
		"too_big":
			notice = "%dx%d does not fit this monitor (%dx%d).\nTest it on a larger monitor, or skip it." % [target.x, target.y, screen.x, screen.y]
	reset_stats()
	return plan


func result_line() -> String:
	var st: Dictionary = summarize(_samples)
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	var mode: String = "fullscreen" if _has_window() and DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN else "windowed"
	if is_embedded():
		mode = "embedded"
	return "D04 bench | view %s | %dx%d %s | scale x%d | vsync %s | avg %.0f fps | 1%% low %.0f fps | worst %.2f ms | %.0f s, %d frames" % [
		"menu" if _menu.visible else "combat", win.x, win.y, mode, integer_scale_for(win),
		"off" if _vsync_off else "on", st.avg_fps, st.low1_fps, st.worst_ms, st.seconds, st.samples]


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
	var lines: PackedStringArray = [stats,
		"window %dx%d   scale x%d   vsync %s   view %s" % [win.x, win.y, integer_scale_for(win),
			"off" if _vsync_off else "on", "menu" if _menu.visible else "combat"],
		"Tab view   1-4 720p/1080p/1440p/4K   F11 fullscreen",
		"V vsync   Backspace reset stats   P print line   Esc quit"]
	if notice != "":
		lines.append(notice)
	_readout.text = "\n".join(lines)
