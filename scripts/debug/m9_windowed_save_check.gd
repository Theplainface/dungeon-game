extends SceneTree
## Manual verification launcher; never uses the production run slot.
## Each launch retains its isolated directory for separately approved cleanup.

const Menu = preload("res://scripts/menu/menu_preview.gd")
var _menu: Menu


func _initialize() -> void:
	_open_menu.call_deferred()


func _open_menu() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("This manual verification launcher requires a window.")
		quit(1)
		return
	var directory: String = "user://m9_manual_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(directory) or DirAccess.dir_exists_absolute(directory):
		push_error("Refusing an existing manual-test directory.")
		quit(1)
		return
	if DirAccess.make_dir_absolute(directory) != OK:
		push_error("Could not create isolated manual-test directory.")
		quit(1)
		return
	_menu = Menu.new()
	_menu.save_path = directory + "/slot.json"
	root.add_child(_menu)
	# Override only this test process's initial window presentation.
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1280, 720)
	root.title = "M9 ISOLATED SAVE TEST - real run slot not used"
	print("M9 manual run slot: ", ProjectSettings.globalize_path(_menu.save_path))
	print("The isolated directory is retained on close; no automatic deletion.")
	print("Existing settings are read/applied normally. Do not apply settings during save verification.")
