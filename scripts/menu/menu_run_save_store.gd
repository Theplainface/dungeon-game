extends RefCounted
## Envelope storage only. Callers must also validate the mode-specific payload.
## Backup/rollback replacement is not a crash-proof atomic transaction.

const Envelope = preload("res://scripts/menu/menu_run_save_data.gd")
const DEFAULT_PATH: String = "user://run_save.json"
const MAX_FILE_BYTES: int = 4 * 1024 * 1024
var _path: String


func _init(slot_path: String = DEFAULT_PATH) -> void:
	_path = slot_path


func slot_exists() -> bool:
	return FileAccess.file_exists(_path) or DirAccess.dir_exists_absolute(_path)


func read_slot() -> Dictionary:
	if not FileAccess.file_exists(_path) and FileAccess.file_exists(_path + ".bak"):
		return _failure("recovery_required", "Run slot is missing but a backup exists; no automatic recovery was performed.")
	return _read_path(_path)


func write_slot(value: Variant, allow_overwrite: bool = false) -> Dictionary:
	var errors: PackedStringArray = Envelope.validate_envelope(value)
	if not errors.is_empty():
		return _failure("invalid_envelope", "; ".join(errors))
	if DirAccess.dir_exists_absolute(_path):
		return _failure("io_error", "Run slot path is a directory.")
	if slot_exists() and not allow_overwrite:
		return _failure("overwrite_required", "Explicit permission is required to replace the existing run slot.")
	var temporary: String = _path + ".tmp"
	var backup: String = _path + ".bak"
	if FileAccess.file_exists(backup) or DirAccess.dir_exists_absolute(backup):
		return _failure("recovery_required", "A previous backup exists; it was preserved.")
	if FileAccess.file_exists(temporary) or DirAccess.dir_exists_absolute(temporary):
		return _failure("staging_exists", "A previous staging path exists; it was preserved.")
	var text: String = JSON.stringify(value, "", true, true)
	if text.to_utf8_buffer().size() > MAX_FILE_BYTES:
		return _failure("too_large", "Run save exceeds the file-size limit.")
	var decoded: Variant = JSON.parse_string(text)
	if not json_values_equal(decoded, value) or not Envelope.validate_envelope(decoded).is_empty():
		return _failure("round_trip_failed", "Run save cannot be represented faithfully as JSON.")
	var file: FileAccess = FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return _failure("io_error", "Could not open staging file: %s" % error_string(FileAccess.get_open_error()))
	file.store_string(text)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return _failure("io_error", "Staging write failed; staging file retained: %s" % error_string(write_error))
	var verified: Dictionary = _read_path(temporary)
	if not verified["ok"] or not json_values_equal(verified["envelope"], decoded):
		return _failure("verification_failed", "Staging verification failed; original slot preserved and staging retained.")
	var had_slot: bool = FileAccess.file_exists(_path)
	if had_slot and not allow_overwrite:
		return _failure("overwrite_required", "A slot appeared during staging; no replacement performed.")
	if had_slot:
		var backup_error: Error = DirAccess.rename_absolute(_path, backup)
		if backup_error != OK:
			return _failure("io_error", "Could not preserve previous slot: %s" % error_string(backup_error))
	var install_error: Error = DirAccess.rename_absolute(temporary, _path)
	if install_error != OK:
		if had_slot:
			var rollback_error: Error = DirAccess.rename_absolute(backup, _path)
			if rollback_error != OK:
				return _failure("recovery_required", "Replacement and rollback failed; backup and staging retained. Replacement: %s; rollback: %s" % [error_string(install_error), error_string(rollback_error)])
		return _failure("io_error", "Could not install staged save; previous slot restored when present: %s" % error_string(install_error))
	var result: Dictionary = _success(decoded)
	if had_slot:
		var cleanup_error: Error = DirAccess.remove_absolute(backup)
		if cleanup_error != OK:
			result["warning"] = "Save committed, but old backup cleanup failed: %s" % error_string(cleanup_error)
	return result


func _read_path(path: String) -> Dictionary:
	if DirAccess.dir_exists_absolute(path):
		return _failure("io_error", "Run save path is a directory.")
	if not FileAccess.file_exists(path):
		return _failure("missing", "No run save exists at this path.")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return _failure("io_error", "Could not open run save: %s" % error_string(FileAccess.get_open_error()))
	var length: int = file.get_length()
	if length > MAX_FILE_BYTES:
		file.close()
		return _failure("too_large", "Run save exceeds the file-size limit.")
	var bytes: PackedByteArray = file.get_buffer(length)
	file.close()
	if bytes.size() != length:
		return _failure("io_error", "Could not read the complete run save.")
	var parser: JSON = JSON.new()
	if parser.parse(bytes.get_string_from_utf8()) != OK:
		return _failure("malformed_json", "Invalid JSON at line %d: %s" % [parser.get_error_line(), parser.get_error_message()])
	var errors: PackedStringArray = Envelope.validate_envelope(parser.data)
	if not errors.is_empty():
		return _failure("invalid_envelope", "; ".join(errors))
	return _success(parser.data)


static func _success(value: Dictionary) -> Dictionary:
	return {"ok": true, "code": "ok", "error": "", "warning": "", "envelope": value.duplicate(true)}


static func _failure(code: String, message: String) -> Dictionary:
	return {"ok": false, "code": code, "error": message, "warning": "", "envelope": {}}


static func json_values_equal(left: Variant, right: Variant, depth: int = 0) -> bool:
	if depth > Envelope.MAX_DEPTH:
		return false
	if left is int or left is float:
		if not (right is int or right is float):
			return false
		if left is int and (left < -9007199254740991 or left > 9007199254740991):
			return false
		if right is int and (right < -9007199254740991 or right > 9007199254740991):
			return false
		return is_finite(float(left)) and is_finite(float(right)) and float(left) == float(right)
	if typeof(left) != typeof(right):
		return false
	if left is Array:
		if left.size() != right.size():
			return false
		for index: int in range(left.size()):
			if not json_values_equal(left[index], right[index], depth + 1):
				return false
		return true
	if left is Dictionary:
		if left.size() != right.size():
			return false
		for key: Variant in left:
			if not (key is String) or not right.has(key):
				return false
			if not json_values_equal(left[key], right[key], depth + 1):
				return false
		return true
	if left == null or left is bool or left is String:
		return left == right
	return false
