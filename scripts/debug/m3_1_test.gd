@tool
extends EditorScript


func _run() -> void:
	var definition := StatDefinition.new()
	definition.id = &"crit_rate"
	definition.base_cap = 0.35
	var block := StatBlock.new(definition)
	block.set_value(0.8)
	print("Start: cap=", block.get_cap(), " value=", block.get_value())
	block.set_cap_bonus(&"rune_test", 0.15)
	print("With rune: cap=", block.get_cap(), " value=", block.get_value())
	block.remove_source(&"rune_test")
	print("Removed: cap=", block.get_cap(), " value=", block.get_value())
