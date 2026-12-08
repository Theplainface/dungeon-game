class_name CardInstance
extends RefCounted

# Per-fight state for one card. The shared CardData resource is never modified.
# A disabled card stays in the deck and hand but cannot be played.
# For now a disable lasts the whole fight. A round counter can be added later.

var card: CardData
var disabled: bool = false


func _init(p_card: CardData) -> void:
	card = p_card


func is_playable() -> bool:
	return not disabled
