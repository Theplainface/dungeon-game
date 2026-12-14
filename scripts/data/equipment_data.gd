@tool
class_name EquipmentData
extends InventoryItemData

# D03 equipment. Placing it in the 8 x 9 grid equips it (no sockets, no confirm step).
# Demo shapes are rectangles (size, in cells) so they match the D01 save record (cell + size).
# Rotating swaps width and height. attribute_bonuses maps &"endurance"/&"agility"/&"luck"
# to whole-number placeholder amounts. All values are placeholders, not balance.

@export var size: Vector2i = Vector2i.ONE
@export var attribute_bonuses: Dictionary = {}
@export var max_durability: int = 100


func footprint(rotated: bool) -> Vector2i:
	return Vector2i(size.y, size.x) if rotated else size


func is_shape_valid() -> bool:
	return size.x >= 1 and size.y >= 1


func describe() -> String:
	return "%s (%dx%d) %s" % [id, size.x, size.y, attribute_bonuses]
