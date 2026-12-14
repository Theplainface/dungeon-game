extends RefCounted

## D03 Tower starter kit (placeholder items and values). It is meant to carry a player through
## the demo with no drops: every combat-relevant bonus the demo needs comes from here.
## The Crypt does not get it: a Crypt run starts with an empty grid and strip (D-050).

const Inventory = preload("res://scripts/state/inventory_state.gd")

## instance_id, item_id, cell, rotated
const EQUIPMENT: Array[Dictionary] = [
	{"instance_id": "starter_blade", "item_id": "rusted_blade", "cell": Vector2i(0, 0), "rotated": false},
	{"instance_id": "starter_shield", "item_id": "grave_shield", "cell": Vector2i(1, 0), "rotated": false},
	{"instance_id": "starter_charm", "item_id": "bone_charm", "cell": Vector2i(3, 0), "rotated": false},
	{"instance_id": "starter_lantern", "item_id": "warden_lantern", "cell": Vector2i(4, 0), "rotated": false},
]
const CONSUMABLES: Array[Dictionary] = [
	{"slot": 0, "instance_id": "starter_tonic_1", "item_id": "minor_tonic"},
	{"slot": 1, "instance_id": "starter_tonic_2", "item_id": "minor_tonic"},
	{"slot": 2, "instance_id": "starter_smoke", "item_id": "smoke_vial"},
]


## Fills an empty loadout. Returns the failed results (empty when everything was placed).
static func apply(loadout: RefCounted) -> Array[Dictionary]:
	var failures: Array[Dictionary] = []
	for entry: Dictionary in EQUIPMENT:
		var result: Dictionary = loadout.place_new(entry["instance_id"], entry["item_id"], entry["cell"], entry["rotated"], Inventory.STARTER_RUN_ID)
		if not result["ok"]:
			failures.append(result)
	for entry: Dictionary in CONSUMABLES:
		var result: Dictionary = loadout.add_consumable(entry["slot"], entry["instance_id"], entry["item_id"], Inventory.STARTER_RUN_ID)
		if not result["ok"]:
			failures.append(result)
	return failures
