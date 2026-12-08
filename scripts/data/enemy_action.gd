@tool
class_name EnemyAction
extends Resource

# One action an enemy can telegraph and then perform on its tile.
# target is &"opponent" (the player party) or &"self".

@export var id: StringName = &""
@export var display_name: String = ""
@export var target: StringName = &"opponent"
@export var effect: EffectData


func describe() -> String:
	if effect == null:
		return "%s: no effect" % display_name
	return "%s: %s %s on %s" % [display_name, effect.kind, effect.amount, target]
