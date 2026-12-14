extends RefCounted

## D03 attributes and derived stats. PLACEHOLDER FORMULAS: not canon, not balance (manuscript §11).
## Endurance, Agility and Luck are the player-facing attributes. Combat only ever sees the
## derived values below, through combat_base_values(); it never reads attributes or items.
## Base attributes are fixed in the demo; upgrades are a post-demo workshop item (D00 Q08).
## With base attributes and no equipment the Warden matches the old prototype: 60 HP, speed 8.

const ATTRIBUTES: Array[StringName] = [&"endurance", &"agility", &"luck"]
const ATTRIBUTE_NAMES: Dictionary = {&"endurance": "Endurance", &"agility": "Agility", &"luck": "Luck"}
const BASE_ATTRIBUTES: Dictionary = {&"endurance": 5, &"agility": 5, &"luck": 5}
const MIN_ATTRIBUTE: int = 0

# Placeholder formulas (flagged in every display):
const HP_BASE: float = 40.0
const HP_PER_ENDURANCE: float = 4.0
const SPEED_BASE: float = 3.0
const SPEED_PER_AGILITY: float = 1.0
const CRIT_PER_LUCK: float = 0.01

# Flee chance (D-071). Josh: Flee must not always work. Numbers are placeholders.
const FLEE_BASE_CHANCE: float = 0.50
const FLEE_PER_AGILITY: float = 0.03
const FLEE_MIN_CHANCE: float = 0.10
const FLEE_MAX_CHANCE: float = 0.90

const DERIVED: Array[StringName] = [&"max_hp", &"speed", &"crit_rate", &"flee_chance"]
## The derived stats a CombatantState carries (ids from content/stats). flee_chance is not one:
## combat works it out from speed via flee_chance_for_speed(), so combat never sees attributes.
const COMBATANT_STATS: Array[StringName] = [&"max_hp", &"speed", &"crit_rate"]
const DERIVED_INFO: Dictionary = {
	&"max_hp": {"name": "Max HP", "from": &"endurance", "formula": "40 + 4 x Endurance", "in_combat": true},
	&"speed": {"name": "Speed (turn order)", "from": &"agility", "formula": "3 + Agility", "in_combat": true},
	&"crit_rate": {"name": "Crit chance", "from": &"luck", "formula": "1% x Luck", "in_combat": false},
	&"flee_chance": {"name": "Flee chance", "from": &"agility", "formula": "50% + 3% per Agility over 5, 10-90%", "in_combat": true},
}


## attributes: {endurance, agility, luck} totals (base + bonuses). Values below 0 count as 0.
static func derive(attributes: Dictionary) -> Dictionary:
	var endurance: float = maxf(MIN_ATTRIBUTE, float(attributes.get(&"endurance", 0)))
	var agility: float = maxf(MIN_ATTRIBUTE, float(attributes.get(&"agility", 0)))
	var luck: float = maxf(MIN_ATTRIBUTE, float(attributes.get(&"luck", 0)))
	return {
		&"max_hp": HP_BASE + HP_PER_ENDURANCE * endurance,
		&"speed": SPEED_BASE + SPEED_PER_AGILITY * agility,
		&"crit_rate": CRIT_PER_LUCK * luck,
		&"flee_chance": flee_chance(agility),
	}


## Chance that a Flee attempt works, from total Agility (Tower only, never from bosses).
static func flee_chance(agility: float) -> float:
	var above: float = maxf(MIN_ATTRIBUTE, agility) - float(BASE_ATTRIBUTES[&"agility"])
	return clampf(FLEE_BASE_CHANCE + FLEE_PER_AGILITY * above, FLEE_MIN_CHANCE, FLEE_MAX_CHANCE)


## Combat only knows speed; this turns it back into Agility (speed = 3 + Agility) for Flee.
static func flee_chance_for_speed(speed: float) -> float:
	return flee_chance((speed - SPEED_BASE) / SPEED_PER_AGILITY)


## The narrow combat interface: base values for CombatantState (stat ids from content/stats).
## crit_rate is carried but no combat rule uses it yet (Luck is a placeholder).
static func combat_base_values(attributes: Dictionary) -> Dictionary:
	var values: Dictionary = derive(attributes)
	var result: Dictionary = {}
	for stat: StringName in COMBATANT_STATS:
		result[stat] = values[stat]
	return result


static func make_player(registry: ContentRegistry, attributes: Dictionary, id: StringName = &"warden", display_name: String = "Warden") -> CombatantState:
	return CombatantState.new(id, display_name, CombatantState.Team.PLAYER, registry, combat_base_values(attributes))
