extends Control
## D04 in-engine pixel benchmark (Moonlit Pixel, D-055).
## The whole game view renders into a 640x360 SubViewport with nearest filtering and is
## shown at the largest whole-number scale that fits the window (x2 at 720p, x3 at 1080p,
## x4 at 1440p, x6 at 4K). Nothing here changes project-wide settings: while this scene is
## open it switches the window's content scaling off (the project's canvas_items stretch would
## otherwise rescale by a non-whole factor) and restores it when the scene exits.
## Keys: Tab = combat/menu view, V = vsync on/off, F11 = fullscreen, Esc = quit.

const BASE_SIZE: Vector2i = Vector2i(640, 360)
const SAMPLE_WINDOW_SEC: float = 1.0

@onready var _container: SubViewportContainer = $StageContainer
@onready var _stage: SubViewport = $StageContainer/Stage
@onready var _combat: Node2D = $StageContainer/Stage/CombatView
@onready var _menu: Node2D = $StageContainer/Stage/MenuView
@onready var _readout: Label = $Hud/Readout

var _frame_times: Array[float] = []
var _since_label: float = 0.0
var _vsync_was: int = DisplayServer.VSYNC_ENABLED
var _vsync_off: bool = false
var _prev_scale_mode: int = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS


static func integer_scale_for(window_size: Vector2i) -> int:
	return maxi(1, mini(window_size.x / BASE_SIZE.x, window_size.y / BASE_SIZE.y))


func _ready() -> void:
	var win: Window = get_window()
	_prev_scale_mode = win.content_scale_mode
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	if _has_window():
		_vsync_was = DisplayServer.window_get_vsync_mode()
		_set_vsync_off(true)
	get_viewport().size_changed.connect(_relayout)
	_relayout()


func _exit_tree() -> void:
	get_window().content_scale_mode = _prev_scale_mode
	if _has_window() and _vsync_off:
		DisplayServer.window_set_vsync_mode(_vsync_was)


func _has_window() -> bool:
	return DisplayServer.get_name() != "headless"


func _set_vsync_off(off: bool) -> void:
	_vsync_off = off
	if _has_window():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED if off else _vsync_was)


func _relayout() -> void:
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	var s: int = integer_scale_for(win)
	_container.scale = Vector2(s, s)
	_container.position = Vector2((win - BASE_SIZE * s) / 2)
	_readout.add_theme_font_size_override("font_size", maxi(16, 6 * s))


func show_view(menu: bool) -> void:
	_menu.visible = menu
	_combat.visible = not menu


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
			var fs: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		KEY_ESCAPE:
			get_tree().quit()
		_:
			return
	get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	_frame_times.append(delta)
	var total: float = 0.0
	for t: float in _frame_times:
		total += t
	while total > SAMPLE_WINDOW_SEC and _frame_times.size() > 1:
		total -= _frame_times.pop_front()
	_since_label += delta
	if _since_label < 0.25:
		return
	_since_label = 0.0
	var worst: float = 0.0
	for t: float in _frame_times:
		worst = maxf(worst, t)
	var avg_ms: float = 1000.0 * total / maxf(1.0, _frame_times.size())
	var win: Vector2i = Vector2i(get_viewport_rect().size)
	_readout.text = "FPS %d   avg %.2f ms   worst %.2f ms\nwindow %dx%d   scale x%d   vsync %s   view %s\nTab view   V vsync   F11 fullscreen   Esc quit" % [
		Engine.get_frames_per_second(), avg_ms, worst * 1000.0, win.x, win.y,
		integer_scale_for(win), "off" if _vsync_off else "on", "menu" if _menu.visible else "combat"]
