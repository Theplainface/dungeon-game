extends RefCounted
## D01 representative save coordinator: file layout, launch decisions and the two
## distinct Tower end paths. D08 wires this to the menu and mode adapters.
##
## Files under one root (production root: user://saves; tests use fixture roots):
##   profile.json          owned cards/relics, unlocks      (never reset by runs)
##   tower.json            continuing Tower state           (written at commit points)
##   tower_checkpoint.json last checkpoint: home base at run start, then the
##                         post-boss teleporter backup
##   tower_recovery.json   exact-interruption snapshot      (autosave, crash only)
##   crypt_run.json        Crypt active-run snapshot
## Each has .bak (previous valid write) and .tmp (staging). settings.cfg stays at
## user://settings.cfg (MenuSettings) and is not part of a run.

const Store = preload("res://scripts/state/state_store.gd")
const Profile = preload("res://scripts/state/profile_state.gd")
const Tower = preload("res://scripts/state/tower_state.gd")
const Crypt = preload("res://scripts/state/crypt_run_state.gd")
const Recovery = preload("res://scripts/state/tower_recovery.gd")
const DEFAULT_ROOT: String = "user://saves"

var root: String
var profile_store: RefCounted
var tower_store: RefCounted
var checkpoint_store: RefCounted
var recovery_store: RefCounted
var crypt_store: RefCounted


func _init(save_root: String = DEFAULT_ROOT) -> void:
	root = save_root
	profile_store = Store.new(root.path_join("profile.json"), "profile", Callable(Profile, "validate"))
	tower_store = Store.new(root.path_join("tower.json"), "tower", Callable(Tower, "validate"))
	checkpoint_store = Store.new(root.path_join("tower_checkpoint.json"), "tower_checkpoint", Callable(Tower, "validate"))
	recovery_store = Store.new(root.path_join("tower_recovery.json"), "tower_recovery", Callable(Recovery, "validate"))
	crypt_store = Store.new(root.path_join("crypt_run.json"), "crypt_run", Callable(Crypt, "validate"))


# ---- Tower -------------------------------------------------------------------

## New Tower run. Writing tower.json immediately makes any older recovery stale
## (new seed and commit). Profile is untouched.
## prepare (optional, D05) runs on the new state before it is written, e.g. to add the
## D03 starter kit so the first tower.json already holds it.
func start_new_tower(seed_text: String, max_hp: int = 60, prepare: Callable = Callable()) -> RefCounted:
	var state: RefCounted = Tower.new_run(seed_text, max_hp)
	if prepare.is_valid():
		prepare.call(state)
	state.commit = _highest_commit() + 1
	checkpoint_store.preserve_invalid_primary()
	# Home base is the floor-0 checkpoint of the new run.
	if not checkpoint_store.write(state.to_dict())["ok"] or not tower_store.write(state.to_dict())["ok"]:
		return null
	return state


## Q03a autosave: call on every room entry and after every combat turn.
## floor_state is the D05 floor runtime (null at the home base).
func autosave_tower(session_id: String, sequence: int, trigger: String, state: RefCounted, combat: Variant = null, floor_state: Variant = null) -> Dictionary:
	return recovery_store.write(Recovery.make(session_id, sequence, trigger, state, combat, floor_state))


## Post-boss teleporter: write the checkpoint backup, then tower.json.
func activate_tower_checkpoint(state: RefCounted) -> bool:
	if not state.activate_teleporter():
		return false
	state.commit += 1
	return checkpoint_store.write(state.to_dict())["ok"] and tower_store.write(state.to_dict())["ok"]


## Clean exit, death or abandon (Q04a). One atomic write of tower.json is the
## commit; for death it must happen before the defeat screen shows, so killing
## the process cannot dodge the shuffle. The recovery file is left alone: it is now
## stale (commit mismatch) and the next session's first autosave overwrites it.
func end_tower_session(state: RefCounted, reason: String) -> bool:
	if not state.end_session(reason):
		return false
	state.commit += 1
	return tower_store.write(state.to_dict())["ok"]


## Launch decision for Tower. Returns {"action", "state", "combat", "detail"} where
## action is one of: new_run, continue, resume_interrupted, recovery_screen.
## recovery_screen also carries "restore_state" (or null) for "Restore last checkpoint".
func tower_launch_choice() -> Dictionary:
	var tower: Dictionary = tower_store.read()
	var recovery: Dictionary = recovery_store.read()
	if tower["ok"]:
		var committed: RefCounted = Tower.from_dict(tower["envelope"]["payload"])
		if recovery["ok"]:
			var snapshot: Dictionary = recovery["envelope"]["payload"]
			var interrupted: RefCounted = Tower.from_dict(snapshot["tower"])
			if committed.matches_commit(interrupted):
				return {"action": "resume_interrupted", "state": interrupted, "combat": snapshot["combat"], "floor": snapshot["floor"], "session_id": snapshot["session_id"], "detail": ""}
		elif recovery["code"] == "recovery_needed":
			var previous: RefCounted = null
			if not recovery["fallback"].is_empty():
				var candidate: RefCounted = Tower.from_dict(recovery["fallback"]["payload"]["tower"])
				if committed.matches_commit(candidate):
					previous = candidate
			if recovery["primary_code"] == "missing":
				# Crash between backup rotation and install: .bak is the latest exact snapshot.
				if previous != null:
					var fallback_snapshot: Dictionary = recovery["fallback"]["payload"]
					return {"action": "resume_interrupted", "state": previous, "combat": fallback_snapshot["combat"], "floor": fallback_snapshot["floor"], "session_id": fallback_snapshot["session_id"], "detail": ""}
				return {"action": "continue", "state": committed, "combat": null, "detail": ""}
			# Interruption snapshot is damaged (Q21): offer the previous autosave if it
			# still belongs to this commit, else the committed tower.json.
			var restore: RefCounted = previous if previous != null else committed
			return {"action": "recovery_screen", "state": null, "restore_state": restore, "combat": null, "detail": recovery["error"]}
		return {"action": "continue", "state": committed, "combat": null, "detail": ""}
	if tower["code"] == "missing" and not checkpoint_store.read()["ok"]:
		return {"action": "new_run", "state": null, "combat": null, "detail": ""}
	# tower.json invalid (or missing beside a checkpoint): offer the last valid checkpoint.
	return {"action": "recovery_screen", "state": null, "restore_state": _best_tower_fallback(tower), "combat": null, "detail": tower["error"]}


## Picks between tower.json.bak and tower_checkpoint.json. Same seed: the higher
## commit (more recent) wins, ties go to the checkpoint.
## Different seeds: the checkpoint wins (a new run writes it first).
func _best_tower_fallback(tower: Dictionary) -> RefCounted:
	var previous: RefCounted = null
	if not tower.get("fallback", {}).is_empty():
		previous = Tower.from_dict(tower["fallback"]["payload"])
	var checkpoint_read: Dictionary = checkpoint_store.read()
	var checkpoint: RefCounted = null
	if checkpoint_read["ok"]:
		checkpoint = Tower.from_dict(checkpoint_read["envelope"]["payload"])
	elif not checkpoint_read["fallback"].is_empty():
		checkpoint = Tower.from_dict(checkpoint_read["fallback"]["payload"])
	if previous == null or checkpoint == null:
		return checkpoint if checkpoint != null else previous
	if previous.tower_seed != checkpoint.tower_seed:
		return checkpoint
	return previous if previous.commit > checkpoint.commit else checkpoint


## Highest Tower commit in any readable Tower file (primary or backup).
func _highest_commit() -> int:
	var highest: int = 0
	for store: RefCounted in [tower_store, checkpoint_store, recovery_store]:
		for file_path: String in [store.path, store.backup_path()]:
			var read: Dictionary = store._read_file(file_path)
			if not read["ok"]:
				continue
			var payload: Dictionary = read["envelope"]["payload"]
			var tower_data: Dictionary = payload["tower"] if store == recovery_store else payload
			highest = maxi(highest, int(tower_data["commit"]))
	return highest


## Recovery screen "Restore last checkpoint" for Tower. The invalid tower.json is
## renamed aside (tower.json.invalid-N), never deleted.
func restore_tower_checkpoint(restore_state: RefCounted) -> bool:
	if restore_state == null:
		return false
	# Bump past every commit seen on disk so no older snapshot can match afterwards.
	restore_state.commit = _highest_commit() + 1
	tower_store.preserve_invalid_primary()
	recovery_store.preserve_invalid_primary()
	return tower_store.write(restore_state.to_dict())["ok"]


## Recovery screen "Start new run" for Tower: invalid file kept aside, profile kept.
func discard_to_new_tower(seed_text: String) -> RefCounted:
	tower_store.preserve_invalid_primary()
	recovery_store.preserve_invalid_primary()
	checkpoint_store.preserve_invalid_primary()
	return start_new_tower(seed_text)


# ---- Crypt -------------------------------------------------------------------

func start_new_crypt(seed_text: String, profile: RefCounted, max_hp: int = 60) -> RefCounted:
	crypt_store.preserve_invalid_primary()
	var state: RefCounted = Crypt.new_run(seed_text, profile, max_hp)
	if not crypt_store.write(state.to_dict())["ok"]:
		return null
	return state


## Autosave on every Crypt room entry, and on Save and quit.
func save_crypt(state: RefCounted) -> Dictionary:
	return crypt_store.write(state.to_dict())


## Returns {"action": new_run|continue|recovery_screen, "state", "restore_state"}.
func crypt_launch_choice() -> Dictionary:
	var result: Dictionary = crypt_store.read()
	if result["ok"]:
		var state: RefCounted = Crypt.from_dict(result["envelope"]["payload"])
		if state.is_resumable():
			return {"action": "continue", "state": state, "restore_state": null}
		return {"action": "new_run", "state": null, "restore_state": null}
	if result["code"] == "missing":
		return {"action": "new_run", "state": null, "restore_state": null}
	var fallback: RefCounted = null
	if not result["fallback"].is_empty():
		fallback = Crypt.from_dict(result["fallback"]["payload"])
	return {"action": "recovery_screen", "state": null, "restore_state": fallback, "detail": result["error"]}


# ---- Profile -----------------------------------------------------------------

func load_profile() -> RefCounted:
	var result: Dictionary = profile_store.read()
	if result["ok"]:
		return Profile.from_dict(result["envelope"]["payload"])
	return null


func save_profile(profile: RefCounted) -> bool:
	return profile_store.write(profile.to_dict())["ok"]
