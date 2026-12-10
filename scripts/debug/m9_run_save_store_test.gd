extends SceneTree

const Store = preload("res://scripts/menu/menu_run_save_store.gd")
const Envelope = preload("res://scripts/menu/menu_run_save_data.gd")
var _checks: int = 0
var _failures: int = 0


func _initialize() -> void:
	var folder: String = "user://m9_run_store_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_check(DirAccess.make_dir_absolute(folder) == OK, "isolated directory created")
	var path: String = folder + "/slot.json"
	var store: RefCounted = Store.new(path)
	_check(not store.slot_exists() and store.read_slot()["code"] == "missing", "missing slot")
	var first: Dictionary = Envelope.make_envelope("crypt", {"seed": "9223372036854775807", "history": [], "fraction": 0.12345678901234566})
	_check(Store.json_values_equal({"version": 1}, {"version": 1.0}), "JSON numeric equivalence")
	_check(Store.json_values_equal({"a": [1, null, true, "x"]}, {"a": [1.0, null, true, "x"]}), "nested numeric equivalence")
	_check(not Store.json_values_equal(true, 1) and not Store.json_values_equal(1, true), "booleans distinct from numbers")
	_check(not Store.json_values_equal(1.0, 1.000001), "numeric differences rejected")
	_check(not Store.json_values_equal([1, 2], [2, 1]) and not Store.json_values_equal([1], [1, 2]), "array order and length")
	_check(not Store.json_values_equal({"a": 1}, {"b": 1}) and not Store.json_values_equal({"a": 1}, {"a": 1, "b": 2}), "dictionary keys and length")
	_check(Store.json_values_equal(null, null) and not Store.json_values_equal(null, false), "null handling")
	_check(not Store.json_values_equal("1", 1) and not Store.json_values_equal("a", "b"), "string handling")
	_check(not Store.json_values_equal(NAN, NAN) and not Store.json_values_equal(INF, INF), "non-finite numbers rejected")
	_check(not Store.json_values_equal(9007199254740993, 9007199254740992.0), "unsafe integer equivalence rejected")
	var nested: Variant = 0
	for index: int in range(Envelope.MAX_DEPTH + 1):
		nested = [nested]
	_check(not Store.json_values_equal(nested, nested), "comparison depth bounded")
	var first_result: Dictionary = store.write_slot(first)
	_check(first_result["ok"], "first save: " + JSON.stringify(first_result))
	if not first_result["ok"]:
		_finish(folder, path)
		return
	_check(store.slot_exists() and Store.json_values_equal(store.read_slot()["envelope"], first), "disk round trip")
	var original: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var second: Dictionary = Envelope.make_envelope("tower", {"seed": "-9223372036854775808"})
	_check(store.write_slot(second)["code"] == "overwrite_required", "overwrite requires permission")
	_check(FileAccess.get_file_as_bytes(path) == original, "refused overwrite preserves bytes")
	_check(not store.write_slot({}, true)["ok"] and FileAccess.get_file_as_bytes(path) == original, "invalid save preserves slot")
	var replacement_result: Dictionary = store.write_slot(second, true)
	_check(replacement_result["ok"], "approved replacement: " + JSON.stringify(replacement_result))
	if not replacement_result["ok"]:
		_finish(folder, path)
		return
	_check(Store.json_values_equal(store.read_slot()["envelope"], second), "replacement disk contents")
	_check(not FileAccess.file_exists(path + ".bak") and not FileAccess.file_exists(path + ".tmp"), "successful replacement cleanup")
	var copied: Dictionary = store.read_slot()
	_check(copied["ok"], "read before copy mutation: " + JSON.stringify(copied))
	if not copied["ok"]:
		_finish(folder, path)
		return
	copied["envelope"]["payload"]["seed"] = "changed"
	_check(Store.json_values_equal(store.read_slot()["envelope"], second), "read copy isolation")
	_write(path, "not json")
	_check(store.read_slot()["code"] == "malformed_json", "malformed JSON")
	_check(store.write_slot(first)["code"] == "overwrite_required", "corrupt file also requires overwrite")
	_check(store.write_slot(first, true)["ok"], "explicit corrupt replacement")
	for mode: String in ["adventure", "tower", "crypt"]:
		var envelope: Dictionary = Envelope.make_envelope(mode, {"example": [1, true, null, "text"]})
		_check(store.write_slot(envelope, true)["ok"] and Store.json_values_equal(store.read_slot()["envelope"], envelope), "each mode envelope")
	var bad_version: Dictionary = first.duplicate(true)
	bad_version["version"] = 999
	_write(path, JSON.stringify(bad_version))
	_check(store.read_slot()["code"] == "invalid_envelope", "unsupported version")
	_write(path, "[]")
	_check(store.read_slot()["code"] == "invalid_envelope", "wrong root type")
	_write(path, "x".repeat(Store.MAX_FILE_BYTES + 1))
	_check(store.read_slot()["code"] == "too_large", "oversized read")
	original = FileAccess.get_file_as_bytes(path)
	var large: Dictionary = Envelope.make_envelope("crypt", {"text": "x".repeat(Store.MAX_FILE_BYTES)})
	_check(store.write_slot(large, true)["code"] == "too_large" and FileAccess.get_file_as_bytes(path) == original, "oversized write preserves slot")
	_write(path, JSON.stringify(first, "", true, true))
	var staging_slot_before: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var fixture_read: Dictionary = store.read_slot()
	_check(fixture_read["ok"] and Store.json_values_equal(fixture_read["envelope"], first), "full-precision staging fixture")
	_write(path + ".tmp", "stale")
	var staging_result: Dictionary = store.write_slot(second, true)
	_check(staging_result["code"] == "staging_exists", "stale staging rejection: " + JSON.stringify(staging_result))
	_check(FileAccess.get_file_as_bytes(path) == staging_slot_before, "stale staging leaves slot bytes unchanged")
	var staging_read: Dictionary = store.read_slot()
	_check(staging_read["ok"], "slot readable after staging rejection: " + JSON.stringify(staging_read))
	_check(Store.json_values_equal(staging_read["envelope"], first), "stale staging leaves envelope unchanged")
	_check(FileAccess.get_file_as_string(path + ".tmp") == "stale", "stale staging contents preserved")
	_check(DirAccess.remove_absolute(path + ".tmp") == OK, "remove test staging")
	_write(path + ".bak", JSON.stringify(second))
	_check(store.write_slot(first, true)["code"] == "recovery_required", "stale backup blocks write")
	_check(DirAccess.remove_absolute(path) == OK, "remove test slot")
	_check(store.read_slot()["code"] == "recovery_required", "missing slot with backup requires recovery")
	_check(DirAccess.remove_absolute(path + ".bak") == OK, "remove test backup")
	var directory_store: RefCounted = Store.new(folder)
	_check(directory_store.read_slot()["code"] == "io_error" and directory_store.write_slot(first, true)["code"] == "io_error", "directory path rejected")
	var absent_parent: RefCounted = Store.new(folder + "/absent/slot.json")
	_check(absent_parent.write_slot(first)["code"] == "io_error", "missing parent write error")
	_finish(folder, path)


func _write(path: String, text: String) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	_check(file != null, "fixture file opens")
	if file != null:
		file.store_string(text)
		file.close()


func _check(passed: bool, label: String) -> void:
	_checks += 1
	if not passed:
		_failures += 1
		push_error("FAILED: " + label)


func _finish(folder: String, slot_path: String) -> void:
	if not folder.begins_with("user://m9_run_store_test_") or slot_path != folder + "/slot.json":
		_check(false, "refuse cleanup outside test paths")
	else:
		for suffix: String in ["", ".tmp", ".bak"]:
			var artifact: String = slot_path + suffix
			if FileAccess.file_exists(artifact):
				_check(DirAccess.remove_absolute(artifact) == OK, "cleanup owned test file")
		_check(DirAccess.remove_absolute(folder) == OK, "isolated directory cleaned")
	print("M9 run save store: %d checks, %d failures" % [_checks, _failures])
	quit(0 if _failures == 0 else 1)
