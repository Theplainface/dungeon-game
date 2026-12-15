extends RefCounted

## D06 Crypt gauntlet content matrix (D00 Q09, amended by Josh for the shop: D-091).
## Everything here is PLACEHOLDER content: names start with "Placeholder" and numbers
## are not balance. The matrix is: 4 normal enemy types, 1 Crypt boss, 5 events,
## 5 mysteries and 1 closed shop (no stock, no transactions; a hook for post-demo).
##
## Rewards are run-only: heal, consumables in the run strip, equipment in
## the run inventory. Nothing here writes to the profile (Crypt unlocks nothing).

const ENEMY_TYPES: Array[String] = ["crypt_ph_ghoul", "crypt_ph_bat", "crypt_ph_shade", "crypt_ph_brute"]
const BOSS_ID: String = "crypt_ph_lich"

## Base enemy stats at floor 1. Scaling per floor: see enemy_data().
const ENEMIES: Dictionary = {
	"crypt_ph_ghoul": {"name": "Placeholder Ghoul", "tier": "light", "hp": 16.0, "speed": 6.0,
		"actions": [["claw", "Claw", "damage", 4.0, "opponent"], ["gnaw", "Gnaw", "damage", 3.0, "opponent"]]},
	"crypt_ph_bat": {"name": "Placeholder Grave Bat", "tier": "light", "hp": 10.0, "speed": 10.0,
		"actions": [["bite", "Bite", "damage", 3.0, "opponent"]]},
	"crypt_ph_shade": {"name": "Placeholder Shade", "tier": "light", "hp": 14.0, "speed": 7.0,
		"actions": [["chill", "Chill Touch", "damage", 4.0, "opponent"], ["fade", "Fade", "block", 4.0, "self"]]},
	"crypt_ph_brute": {"name": "Placeholder Bone Brute", "tier": "heavy", "hp": 18.0, "speed": 4.0,
		"actions": [["slam", "Slam", "damage", 5.0, "opponent"], ["brace", "Brace", "block", 5.0, "self"]]},
	"crypt_ph_lich": {"name": "Placeholder Crypt Lich", "tier": "boss", "hp": 45.0, "speed": 7.0,
		"actions": [["hex", "Hex Bolt", "damage", 5.0, "opponent"], ["ward", "Bone Ward", "block", 4.0, "self"], ["drain", "Grave Drain", "damage", 6.0, "opponent"]]},
}

## Events: known-kind rooms with materially different choices. Effects are lists of
## {op, ...}; see CryptGauntletRun._apply_effects for the ops.
const EVENTS: Dictionary = {
	"ph_event_bone_shrine": {"name": "Placeholder Bone Shrine", "text": "A shrine of stacked skulls hums quietly.",
		"choices": [
			{"label": "Pray (heal 15)", "effects": [{"op": "heal", "amount": 15}]},
			{"label": "Offer blood (lose 6 HP, gain Minor Tonic)", "effects": [{"op": "damage", "amount": 6}, {"op": "consumable", "item_id": "minor_tonic"}]},
			{"label": "Leave", "effects": []},
		]},
	"ph_event_satchel": {"name": "Placeholder Forgotten Satchel", "text": "A satchel hangs from a hook. There is room for one thing.",
		"choices": [
			{"label": "Take the Smoke Vial", "effects": [{"op": "consumable", "item_id": "smoke_vial"}]},
			{"label": "Take the Ember Flask", "effects": [{"op": "consumable", "item_id": "ember_flask"}]},
			{"label": "Leave", "effects": []},
		]},
	"ph_event_statue": {"name": "Placeholder Weeping Statue", "text": "A statue weeps black water.",
		"choices": [
			{"label": "Wipe its tears (heal 8, gain Smoke Vial)", "effects": [{"op": "heal", "amount": 8}, {"op": "consumable", "item_id": "smoke_vial"}]},
			{"label": "Smash it (lose 4 HP, gain Ember Flask)", "effects": [{"op": "damage", "amount": 4}, {"op": "consumable", "item_id": "ember_flask"}]},
			{"label": "Leave", "effects": []},
		]},
	"ph_event_armory": {"name": "Placeholder Armory Niche", "text": "Old gear rests in a wall niche. You can carry one piece.",
		"choices": [
			{"label": "Take the Rusted Blade", "effects": [{"op": "equipment", "item_id": "rusted_blade"}]},
			{"label": "Take the Grave Shield", "effects": [{"op": "equipment", "item_id": "grave_shield"}]},
			{"label": "Leave", "effects": []},
		]},
	"ph_event_gravedigger": {"name": "Placeholder Gravedigger", "text": "A tired gravedigger offers a seat by his lantern.",
		"choices": [
			{"label": "Rest (heal 30% of max HP)", "effects": [{"op": "heal_pct", "amount": 30}]},
			{"label": "Help him dig (lose 5 HP, gain Minor Tonic and Smoke Vial)", "effects": [{"op": "damage", "amount": 5}, {"op": "consumable", "item_id": "minor_tonic"}, {"op": "consumable", "item_id": "smoke_vial"}]},
		]},
}

## Mysteries: "?" rooms. The kind is hidden before entry and the outcome of the
## risky choice is hidden until chosen (fixed per run seed + room, so reloading a
## save never rerolls it). "outcomes" are picked with the room RNG.
const MYSTERIES: Dictionary = {
	"ph_mystery_coffin": {"name": "Placeholder Whispering Coffin", "text": "Something knocks from inside a coffin.",
		"choices": [
			{"label": "Open it", "outcomes": [
				{"text": "A ghoul lunges out.", "effects": [{"op": "ambush", "enemy_id": "crypt_ph_ghoul"}]},
				{"text": "A Minor Tonic rolls out.", "effects": [{"op": "consumable", "item_id": "minor_tonic"}]},
			]},
			{"label": "Leave it shut", "outcomes": [{"text": "The knocking stops.", "effects": []}]},
		]},
	"ph_mystery_fog_pool": {"name": "Placeholder Fog Pool", "text": "A pool of glowing fog. It smells sweet, or rotten.",
		"choices": [
			{"label": "Drink", "outcomes": [
				{"text": "Warmth spreads through you (heal 12).", "effects": [{"op": "heal", "amount": 12}]},
				{"text": "It burns (lose 6 HP).", "effects": [{"op": "damage", "amount": 6}]},
			]},
			{"label": "Walk around it", "outcomes": [{"text": "Nothing happens.", "effects": []}]},
		]},
	"ph_mystery_mirror": {"name": "Placeholder Cracked Mirror", "text": "Your reflection moves a moment late.",
		"choices": [
			{"label": "Touch the glass", "outcomes": [
				{"text": "The glass mends you completely (full heal).", "effects": [{"op": "heal_pct", "amount": 100}]},
				{"text": "The glass bites (lose 8 HP).", "effects": [{"op": "damage", "amount": 8}]},
			]},
			{"label": "Look away", "outcomes": [{"text": "Nothing happens.", "effects": []}]},
		]},
	"ph_mystery_bell_rope": {"name": "Placeholder Bell Rope", "text": "A rope disappears into the dark ceiling.",
		"choices": [
			{"label": "Pull it", "outcomes": [
				{"text": "Echoes tell you what lies past this floor's three mouths.", "effects": [{"op": "reveal_fork"}]},
				{"text": "Something answers the bell.", "effects": [{"op": "ambush", "enemy_id": "crypt_ph_bat"}]},
			]},
			{"label": "Leave it", "outcomes": [{"text": "Nothing happens.", "effects": []}]},
		]},
	"ph_mystery_cage": {"name": "Placeholder Hanging Cage", "text": "A cage swings, and something inside is breathing.",
		"choices": [
			{"label": "Break the lock", "outcomes": [
				{"text": "A brute bursts out.", "effects": [{"op": "ambush", "enemy_id": "crypt_ph_brute"}]},
				{"text": "A grateful spirit leaves an Ember Flask.", "effects": [{"op": "consumable", "item_id": "ember_flask"}]},
			]},
			{"label": "Leave it", "outcomes": [{"text": "The swinging slows.", "effects": []}]},
		]},
}

## Shop (D-091, Josh): visible but closed in the demo. No stock, no transactions.
const SHOP_ID: String = "ph_shop_closed"
const SHOP: Dictionary = {
	"name": "Placeholder Shopkeeper's Stall",
	"text": "A shuttered stall with a hand-painted sign: \"Coming later.\" The shopkeeper waves but does not open up.",
}


static func event_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: String in EVENTS.keys():
		ids.append(key)
	ids.sort()
	return ids


static func mystery_ids() -> Array[String]:
	var ids: Array[String] = []
	for key: String in MYSTERIES.keys():
		ids.append(key)
	ids.sort()
	return ids


## Counts for the evidence table (D00 Q09 as amended by D-091).
static func matrix_counts() -> Dictionary:
	return {
		"normal_enemy_types": ENEMY_TYPES.size(),
		"bosses": 1 if ENEMIES.has(BOSS_ID) else 0,
		"events": EVENTS.size(),
		"mysteries": MYSTERIES.size(),
		"shops": 1,
		"shop_stock_variants": 0,
	}


## Builds a placeholder EnemyData scaled for the floor. HP +4% per floor after the
## first; damage +1 on floors 7-10. The boss is not scaled (it only lives on floor 10).
static func enemy_data(enemy_id: String, floor_index: int) -> EnemyData:
	if not ENEMIES.has(enemy_id):
		return null
	var entry: Dictionary = ENEMIES[enemy_id]
	var boss: bool = entry["tier"] == "boss"
	var hp_scale: float = 1.0 if boss else 1.0 + 0.04 * float(floor_index - 1)
	var damage_bonus: float = 0.0 if boss else float((floor_index - 1) / 6)
	var data: EnemyData = EnemyData.new()
	data.id = StringName(enemy_id)
	data.display_name = entry["name"]
	data.tier = StringName(entry["tier"])
	data.base_stats = {&"max_hp": roundf(float(entry["hp"]) * hp_scale), &"speed": float(entry["speed"])}
	var actions: Array[EnemyAction] = []
	for row: Array in entry["actions"]:
		var action: EnemyAction = EnemyAction.new()
		action.id = StringName(row[0])
		action.display_name = row[1]
		action.target = StringName(row[4])
		var effect: EffectData = EffectData.new()
		effect.kind = StringName(row[2])
		effect.amount = float(row[3]) + (damage_bonus if row[2] == "damage" else 0.0)
		action.effect = effect
		actions.append(action)
	data.actions = actions
	return data
