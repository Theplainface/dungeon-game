class_name MenuSettings
extends RefCounted
## Local menu preferences only; never stores prototype progress.

const SETTINGS_PATH: String = "user://settings.cfg"
const FORMAT_VERSION: int = 1

var master_volume: float = 1.0
var master_muted: bool = false
var fullscreen: bool = false
var reduced_motion: bool = false


static func load_saved(path: String = SETTINGS_PATH) -> MenuSettings:
	var result: MenuSettings = MenuSettings.new()
	var config: ConfigFile = ConfigFile.new()
	var error: Error = config.load(path)
	if error == ERR_FILE_NOT_FOUND:
		return result
	if error != OK:
		push_warning("Settings could not be loaded; using defaults. Error: %s" % error_string(error))
		return result
	var version: Variant = config.get_value("meta", "version", 0)
	if not (version is int) or version != FORMAT_VERSION:
		push_warning("Unsupported settings version; using defaults.")
		return result
	var volume: Variant = config.get_value("audio", "master_volume", 1.0)
	if volume is float or volume is int:
		var numeric_volume: float = float(volume)
		if is_finite(numeric_volume):
			result.master_volume = clampf(numeric_volume, 0.0, 1.0)
	var muted: Variant = config.get_value("audio", "master_muted", false)
	if muted is bool:
		result.master_muted = muted
	var screen: Variant = config.get_value("display", "fullscreen", false)
	if screen is bool:
		result.fullscreen = screen
	var motion: Variant = config.get_value("accessibility", "reduced_motion", false)
	if motion is bool:
		result.reduced_motion = motion
	return result


func copy() -> MenuSettings:
	var result: MenuSettings = MenuSettings.new()
	result.master_volume = master_volume
	result.master_muted = master_muted
	result.fullscreen = fullscreen
	result.reduced_motion = reduced_motion
	return result


func save_to_disk(path: String = SETTINGS_PATH) -> Error:
	if not is_finite(master_volume) or master_volume < 0.0 or master_volume > 1.0:
		return ERR_INVALID_DATA
	var config: ConfigFile = ConfigFile.new()
	config.set_value("meta", "version", FORMAT_VERSION)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "master_muted", master_muted)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("accessibility", "reduced_motion", reduced_motion)
	return config.save(path)


func apply_runtime() -> void:
	var master_index: int = AudioServer.get_bus_index("Master")
	if master_index >= 0:
		var safe_volume: float = clampf(master_volume, 0.0, 1.0) if is_finite(master_volume) else 1.0
		AudioServer.set_bus_volume_linear(master_index, safe_volume)
		AudioServer.set_bus_mute(master_index, master_muted)
	var window_mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(window_mode)
