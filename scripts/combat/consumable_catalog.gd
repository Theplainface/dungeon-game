extends RefCounted

# Placeholder consumable effects for the Item wheel action (D02).
# Item ids match the ids stored in the D01 consumable strip. Values are placeholders, not balance;
# D03 may move these into content resources. Unknown ids cannot be used and stay in their slot.

const ENTRIES: Dictionary = {
	"minor_tonic": {"name": "Minor Tonic", "kind": "heal", "amount": 12.0},
	"smoke_vial": {"name": "Smoke Vial", "kind": "block", "amount": 8.0},
	"ember_flask": {"name": "Ember Flask", "kind": "damage", "amount": 8.0},
}


static func has_item(item_id: String) -> bool:
	return ENTRIES.has(item_id)


static func display_name(item_id: String) -> String:
	if not ENTRIES.has(item_id):
		return item_id
	return ENTRIES[item_id]["name"]


static func effect_for(item_id: String) -> EffectData:
	if not ENTRIES.has(item_id):
		return null
	var effect: EffectData = EffectData.new()
	effect.kind = StringName(ENTRIES[item_id]["kind"])
	effect.amount = ENTRIES[item_id]["amount"]
	return effect


static func needs_target(item_id: String) -> bool:
	return ENTRIES.has(item_id) and ENTRIES[item_id]["kind"] == "damage"
