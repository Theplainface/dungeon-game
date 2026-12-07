@tool
extends EditorScript


func _run() -> void:
	var registry: ContentRegistry = ContentRegistry.new()
	registry.load_all()
	print("Loaded %d items, %d stats" % [registry.item_count(), registry.stat_count()])
	var problems: PackedStringArray = registry.validate()
	if problems.is_empty():
		print("Validation: OK")
	else:
		print("Validation: %d problem(s)" % problems.size())
		for problem: String in problems:
			print("  - ", problem)
