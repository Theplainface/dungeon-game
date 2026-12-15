extends RefCounted
## D01 Tower exact-interruption recovery snapshot (Q03a).
## Written at every room entry and after every combat turn. Only ever offered as
## "Resume interrupted run" after an unclean exit; it is not a normal save slot.
## "combat" is null outside combat, otherwise an opaque JSON object owned by the
## D02 combat session (its own export/validate/restore contract).
## "floor" (added by D05, D-080) is null at the home base, otherwise an opaque JSON object
## owned by the D05 Tower loop: insect positions/states, lever, used events, opened secrets.

const Envelope = preload("res://scripts/state/state_envelope.gd")
const Tower = preload("res://scripts/state/tower_state.gd")
const TRIGGERS: PackedStringArray = ["room_entry", "combat_turn"]
const KEYS: Array = ["session_id", "sequence", "trigger", "tower", "combat", "floor"]


static func make(session_id: String, sequence: int, trigger: String, tower: RefCounted, combat: Variant = null, floor_state: Variant = null) -> Dictionary:
	return {"session_id": session_id, "sequence": sequence, "trigger": trigger, "tower": tower.to_dict(), "combat": combat, "floor": floor_state}


static func validate(value: Variant) -> PackedStringArray:
	var errors: PackedStringArray = []
	if not (value is Dictionary) or not Envelope.has_exact_keys(value, KEYS):
		errors.append("Recovery snapshot has missing or unexpected fields.")
		return errors
	if not (value["session_id"] is String) or String(value["session_id"]).is_empty():
		errors.append("Recovery session id invalid.")
	if Envelope.as_int(value["sequence"], 1) == null:
		errors.append("Recovery sequence invalid.")
	if not (value["trigger"] is String) or not TRIGGERS.has(value["trigger"]):
		errors.append("Recovery trigger invalid.")
	if value["trigger"] == "combat_turn" and not (value["combat"] is Dictionary):
		errors.append("Combat-turn snapshot needs combat state.")
	if value["combat"] != null and not (value["combat"] is Dictionary):
		errors.append("Combat state must be null or an object.")
	if value["floor"] != null and not (value["floor"] is Dictionary):
		errors.append("Floor state must be null or an object.")
	errors.append_array(Tower.validate(value["tower"]))
	return errors
