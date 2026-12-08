class_name Party
extends RefCounted

const MAX_SIZE: int = 4

var members: Array[CombatantState] = []


# Also used for enemies joining mid-fight. Returns false when the party is full.
func add_member(member: CombatantState) -> bool:
	if members.size() >= MAX_SIZE:
		return false
	members.append(member)
	return true


func living_members() -> Array[CombatantState]:
	var result: Array[CombatantState] = []
	for member: CombatantState in members:
		if member.is_alive():
			result.append(member)
	return result


func is_defeated() -> bool:
	return living_members().is_empty()
