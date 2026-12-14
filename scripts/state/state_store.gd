extends RefCounted
## One D01 save record on disk: <path>, <path>.bak (previous valid write) and
## <path>.tmp (staging). Never deletes a save. Invalid files are only ever renamed
## aside to <path>.invalid-N when the player picks an option on the recovery screen.
##
## Write order (atomic replace):
##   1. write <path>.tmp, flush, read back and compare
##   2. if <path> is valid: replace <path>.bak with it (rename)
##   3. rename <path>.tmp -> <path>
## A crash at any step leaves either <path> or <path>.bak valid.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const MAX_FILE_BYTES: int = 4 * 1024 * 1024

var path: String
var kind: String
## Optional static validate(payload) -> PackedStringArray from the record class.
## A file whose payload fails it is treated exactly like a corrupt file.
var payload_validator: Callable


func _init(record_path: String, record_kind: String, validator: Callable = Callable()) -> void:
	path = record_path
	kind = record_kind
	payload_validator = validator


func backup_path() -> String:
	return path + ".bak"


func staging_path() -> String:
	return path + ".tmp"


## Result: {"ok", "code", "error", "envelope", "source", "primary_code", "fallback", "fallback_source"}.
## code "ok": primary is valid. code "missing": nothing on disk.
## code "recovery_needed": primary missing/invalid; "fallback" holds the last valid
## envelope (from .bak) or {} when none exists. Nothing is modified by reading.
func read() -> Dictionary:
	var primary: Dictionary = _read_file(path)
	if primary["ok"]:
		return _result(true, "ok", "", primary["envelope"], "primary", "ok", {}, "")
	var backup: Dictionary = _read_file(backup_path())
	if primary["code"] == "missing" and backup["code"] == "missing":
		return _result(false, "missing", "No save exists.", {}, "", "missing", {}, "")
	var fallback: Dictionary = backup["envelope"] if backup["ok"] else {}
	return _result(false, "recovery_needed", String(primary["error"]), {}, "", String(primary["code"]), fallback, "backup" if backup["ok"] else "")


## Atomically writes payload. Refuses (code "recovery_required") while the primary
## file exists but is invalid, so a bad file is never overwritten silently.
func write(payload: Dictionary) -> Dictionary:
	var primary: Dictionary = _read_file(path)
	if primary["code"] != "missing" and not primary["ok"]:
		return _failure("recovery_required", "Existing save is invalid; resolve it on the recovery screen first.")
	var revision: int = 1
	if primary["ok"]:
		revision = int(Envelope.as_int(primary["envelope"]["revision"])) + 1
	else:
		var backup: Dictionary = _read_file(backup_path())
		if backup["ok"]:
			revision = int(Envelope.as_int(backup["envelope"]["revision"])) + 1
	var envelope: Dictionary = Envelope.make(kind, revision, payload)
	var checked: Dictionary = Envelope.check(envelope, kind)
	if not checked["ok"]:
		return _failure("invalid_payload", String(checked["error"]))
	if payload_validator.is_valid():
		var payload_errors: PackedStringArray = payload_validator.call(payload)
		if not payload_errors.is_empty():
			return _failure("invalid_payload", "; ".join(payload_errors))
	var text: String = JSON.stringify(envelope, "\t", true, true)
	if text.to_utf8_buffer().size() > MAX_FILE_BYTES:
		return _failure("too_large", "Save exceeds the file-size limit.")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(staging_path(), FileAccess.WRITE)
	if file == null:
		return _failure("io_error", "Could not open staging file: %s" % error_string(FileAccess.get_open_error()))
	file.store_string(text)
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		return _failure("io_error", "Staging write failed: %s" % error_string(write_error))
	var staged: Dictionary = _read_file(staging_path())
	if not staged["ok"] or JSON.stringify(staged["envelope"], "", true) != JSON.stringify(JSON.parse_string(text), "", true):
		return _failure("verification_failed", "Staged save did not read back identically; existing save untouched.")
	if primary["ok"]:
		if FileAccess.file_exists(backup_path()):
			var remove_error: Error = DirAccess.remove_absolute(backup_path())
			if remove_error != OK:
				return _failure("io_error", "Could not rotate backup: %s" % error_string(remove_error))
		var backup_error: Error = DirAccess.rename_absolute(path, backup_path())
		if backup_error != OK:
			return _failure("io_error", "Could not move previous save to backup: %s" % error_string(backup_error))
	var install_error: Error = DirAccess.rename_absolute(staging_path(), path)
	if install_error != OK:
		return _failure("io_error", "Could not install staged save; previous save is in .bak: %s" % error_string(install_error))
	var result: Dictionary = _result(true, "ok", "", staged["envelope"], "primary", "ok", {}, "")
	return result


## Renames an invalid primary to <path>.invalid-N (first free N). Returns the new path or "".
## Used by both recovery-screen options; the invalid bytes are kept for bug reports.
func preserve_invalid_primary() -> String:
	if not FileAccess.file_exists(path):
		return ""
	if _read_file(path)["ok"]:
		return ""
	var index: int = 1
	while FileAccess.file_exists("%s.invalid-%d" % [path, index]):
		index += 1
	var target: String = "%s.invalid-%d" % [path, index]
	if DirAccess.rename_absolute(path, target) != OK:
		return ""
	return target


## Recovery screen "Restore last checkpoint": keeps the invalid file aside, then
## reinstalls the valid backup as the primary (backup file itself stays in place).
func restore_backup() -> Dictionary:
	var backup: Dictionary = _read_file(backup_path())
	if not backup["ok"]:
		return _failure("no_backup", "No valid backup to restore.")
	if FileAccess.file_exists(path) and not _read_file(path)["ok"] and preserve_invalid_primary().is_empty():
		return _failure("io_error", "Could not set the invalid save aside.")
	return write(backup["envelope"]["payload"])


func _read_file(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "code": "missing", "error": "File not found.", "envelope": {}}
	var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "code": "io_error", "error": "Could not open save.", "envelope": {}}
	var length: int = file.get_length()
	if length > MAX_FILE_BYTES:
		file.close()
		return {"ok": false, "code": "too_large", "error": "Save exceeds the file-size limit.", "envelope": {}}
	var text: String = file.get_buffer(length).get_string_from_utf8()
	file.close()
	var parser: JSON = JSON.new()
	if parser.parse(text) != OK:
		return {"ok": false, "code": "malformed_json", "error": "Invalid JSON at line %d." % parser.get_error_line(), "envelope": {}}
	var checked: Dictionary = Envelope.check(parser.data, kind)
	if not checked["ok"]:
		return {"ok": false, "code": checked["code"], "error": checked["error"], "envelope": {}}
	if payload_validator.is_valid():
		var payload_errors: PackedStringArray = payload_validator.call(parser.data["payload"])
		if not payload_errors.is_empty():
			return {"ok": false, "code": "invalid_payload", "error": "; ".join(payload_errors), "envelope": {}}
	return {"ok": true, "code": "ok", "error": "", "envelope": parser.data}


static func _result(ok: bool, code: String, error: String, envelope: Dictionary, source: String, primary_code: String, fallback: Dictionary, fallback_source: String) -> Dictionary:
	return {"ok": ok, "code": code, "error": error, "envelope": envelope, "source": source, "primary_code": primary_code, "fallback": fallback, "fallback_source": fallback_source}


static func _failure(code: String, message: String) -> Dictionary:
	return _result(false, code, message, {}, "", "", {}, "")
