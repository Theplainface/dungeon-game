extends Control

# D03 inventory debug scene: the 8 x 9 equipment grid, the Aquarium slot (inert), the
# 3-slot consumable strip at the bottom-left, a debug-only stash of pickups, live stats
# and data tooltips. Placeholder visuals only (final UI is D07).
# Mouse: drag items with the left button; drop on the stash to unequip; right-click cancels.
# Keys: R rotates (while dragging, or the hovered item), B breaks/repairs the hovered item
#       (debug: durability 0 or full), Escape cancels a drag.

const Tower = preload("res://scripts/state/tower_state.gd")
const Crypt = preload("res://scripts/state/crypt_run_state.gd")
const Profile = preload("res://scripts/state/profile_state.gd")
const Inventory = preload("res://scripts/state/inventory_state.gd")
const Strip = preload("res://scripts/state/consumable_strip_state.gd")
const Loadout = preload("res://scripts/inventory/loadout.gd")
const StarterKit = preload("res://scripts/inventory/starter_kit.gd")
const Catalog = preload("res://scripts/combat/consumable_catalog.gd")
const Stats = preload("res://scripts/stats/derived_stats.gd")
const CombatPanelScript = preload("res://scripts/debug/combat_debug.gd")

const CELL: int = 44
const GRID_ORIGIN: Vector2 = Vector2(24, 116)
const AQUARIUM_ORIGIN: Vector2 = Vector2(400, 116)
const STASH_ORIGIN: Vector2 = Vector2(400, 216)
const STASH_COLUMNS: int = 4
const STASH_ROWS: int = 6
const STRIP_ORIGIN: Vector2 = Vector2(24, 540)
const DEBUG_PICKUPS: Array[String] = ["heavy_coat", "swift_boots"]
const DEBUG_CONSUMABLES: Array[String] = ["ember_flask", "minor_tonic"]

var registry: ContentRegistry = ContentRegistry.new()
var loadout: RefCounted = Loadout.new()
var mode: String = "tower"
var tower: RefCounted
var crypt: RefCounted
# Debug-only holding area (not saved): {"key", "kind" ("equipment"/"consumable"), "item_id", "record"}
var stash: Array[Dictionary] = []

var _drag: Dictionary = {}
var _hover_text: String = ""
var _next_pickup: int = 1
var _status: Label
var _stats_label: Label
var _tooltip_label: Label
var _mode_label: Label
var _combat_layer: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	registry.load_all()
	_build_ui()
	reset_tower()


func _build_ui() -> void:
	var instructions: Label = Label.new()
	instructions.position = Vector2(24, 4)
	instructions.text = "D03 Inventory. Drag items with the left mouse button. R rotates (while dragging or hovering). B breaks/repairs the hovered item (debug).\nDrop on the stash to unequip. Right-click or Escape cancels a drag. Consumables drag between strip slots."
	add_child(instructions)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.position = Vector2(24, 56)
	buttons.add_theme_constant_override("separation", 8)
	add_child(buttons)
	_add_button(buttons, "Tower: reset starter kit", reset_tower)
	_add_button(buttons, "Crypt: new run (starts empty)", new_crypt_run)
	_add_button(buttons, "Refill stash (debug)", refill_stash)
	_add_button(buttons, "Test fight with this loadout", open_test_fight)
	_mode_label = Label.new()
	buttons.add_child(_mode_label)

	_stats_label = Label.new()
	_stats_label.position = Vector2(640, 108)
	add_child(_stats_label)
	_tooltip_label = Label.new()
	_tooltip_label.position = Vector2(640, 462)
	_tooltip_label.custom_minimum_size = Vector2(480, 0)
	_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	add_child(_tooltip_label)
	_status = Label.new()
	_status.position = Vector2(24, 612)
	_status.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45))
	add_child(_status)


func _add_button(parent: Control, text_value: String, callback: Callable) -> void:
	var button: Button = Button.new()
	button.text = text_value
	button.pressed.connect(callback)
	parent.add_child(button)


# --- Modes ----------------------------------------------------------------------------------

func reset_tower() -> void:
	_drag.clear()
	mode = "tower"
	tower = Tower.new_run("3030")
	loadout = Loadout.new()
	loadout.setup(registry, tower.inventory, tower.consumables, tower.current_run_id(), 1)
	StarterKit.apply(loadout)
	refill_stash()
	_set_status("Tower: starter kit equipped. Pickups in the stash belong to this run.")


func new_crypt_run() -> void:
	_drag.clear()
	mode = "crypt"
	crypt = Crypt.new_run("3031", Profile.new())
	loadout = Loadout.new()
	loadout.setup(registry, crypt.inventory, crypt.consumables, crypt.current_run_id(), 1)
	refill_stash()
	_set_status("Crypt: a new run starts with an empty grid and strip (D-050). The Tower loadout is untouched.")


func refill_stash() -> void:
	stash.clear()
	for item_id: String in DEBUG_PICKUPS:
		stash.append({"key": "pickup_%d" % _next_pickup, "kind": "equipment", "item_id": item_id, "record": {}})
		_next_pickup += 1
	for item_id: String in DEBUG_CONSUMABLES:
		stash.append({"key": "pickup_%d" % _next_pickup, "kind": "consumable", "item_id": item_id, "record": {}})
		_next_pickup += 1
	_refresh()


# --- Geometry -------------------------------------------------------------------------------

func grid_cell_at(point: Vector2) -> Vector2i:
	var local: Vector2 = (point - GRID_ORIGIN) / float(CELL)
	return Vector2i(floori(local.x), floori(local.y))


func is_over_grid(point: Vector2) -> bool:
	var cell: Vector2i = grid_cell_at(point)
	return cell.x >= 0 and cell.y >= 0 and cell.x < Inventory.COLUMNS and cell.y < Inventory.ROWS


func is_over_aquarium(point: Vector2) -> bool:
	return Rect2(AQUARIUM_ORIGIN, Vector2(CELL, CELL)).has_point(point)


func is_over_stash(point: Vector2) -> bool:
	return Rect2(STASH_ORIGIN, Vector2(STASH_COLUMNS * CELL, STASH_ROWS * CELL)).has_point(point)


func strip_slot_at(point: Vector2) -> int:
	for slot: int in Strip.SLOT_COUNT:
		if _strip_rect(slot).has_point(point):
			return slot
	return -1


func _strip_rect(slot: int) -> Rect2:
	return Rect2(STRIP_ORIGIN + Vector2(slot * (CELL + 8), 0), Vector2(CELL, CELL))


func _item_size(item_id: String, rotated: bool) -> Vector2i:
	var data: EquipmentData = registry.get_item(StringName(item_id)) as EquipmentData
	return data.footprint(rotated) if data != null else Vector2i.ONE


## Stash entries are laid out top to bottom in a 4-wide column (first fit).
func stash_layout() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	var taken: Dictionary = {}
	for entry: Dictionary in stash:
		var size: Vector2i = _item_size(entry["item_id"], false) if entry["kind"] == "equipment" else Vector2i.ONE
		var placed: Rect2 = Rect2()
		for y: int in range(0, 40):
			var found: bool = false
			for x: int in range(0, STASH_COLUMNS - size.x + 1):
				if _free(taken, Vector2i(x, y), size):
					for cx: int in range(x, x + size.x):
						for cy: int in range(y, y + size.y):
							taken[Vector2i(cx, cy)] = true
					placed = Rect2(STASH_ORIGIN + Vector2(x, y) * CELL, Vector2(size) * CELL)
					found = true
					break
			if found:
				break
		rects.append(placed)
	return rects


func _free(taken: Dictionary, origin: Vector2i, size: Vector2i) -> bool:
	for x: int in range(origin.x, origin.x + size.x):
		for y: int in range(origin.y, origin.y + size.y):
			if taken.has(Vector2i(x, y)):
				return false
	return true


func stash_index_at(point: Vector2) -> int:
	var rects: Array[Rect2] = stash_layout()
	for index: int in rects.size():
		if rects[index].has_point(point):
			return index
	return -1


# --- Drag and drop (public so the headless test can drive it) -------------------------------

func begin_drag(point: Vector2) -> bool:
	_drag.clear()
	if is_over_grid(point):
		var instance_id: String = loadout.item_at(grid_cell_at(point))
		if instance_id == "":
			return false
		var placement: Dictionary = loadout.inventory.get_placement(instance_id)
		var origin: Vector2i = Vector2i(int(placement["cell"][0]), int(placement["cell"][1]))
		_drag = {"source": "grid", "kind": "equipment", "instance_id": instance_id, "item_id": placement["item_id"], "rotated": loadout.is_rotated(instance_id), "grab": grid_cell_at(point) - origin}
	elif strip_slot_at(point) >= 0:
		var slot: int = strip_slot_at(point)
		if loadout.strip.slots[slot] == null:
			return false
		_drag = {"source": "strip", "kind": "consumable", "slot": slot, "item_id": loadout.strip.slots[slot]["item_id"]}
	elif stash_index_at(point) >= 0:
		var index: int = stash_index_at(point)
		var entry: Dictionary = stash[index]
		var rect: Rect2 = stash_layout()[index]
		var grab: Vector2i = Vector2i(((point - rect.position) / float(CELL)).floor())
		_drag = {"source": "stash", "kind": entry["kind"], "stash_index": index, "item_id": entry["item_id"], "rotated": false, "grab": grab}
	else:
		return false
	_refresh()
	return true


func rotate_drag() -> void:
	if _drag.get("kind", "") != "equipment":
		return
	_drag["rotated"] = not _drag["rotated"]
	var size: Vector2i = _item_size(_drag["item_id"], _drag["rotated"])
	_drag["grab"] = Vector2i(mini(_drag["grab"].y, size.x - 1), mini(_drag["grab"].x, size.y - 1))
	_refresh()


func cancel_drag() -> void:
	if not _drag.is_empty():
		_drag.clear()
		_set_status("Drag cancelled. Nothing changed.")


func is_dragging() -> bool:
	return not _drag.is_empty()


## Where a drop at point would put the dragged item's top-left cell.
func drop_origin(point: Vector2) -> Vector2i:
	return grid_cell_at(point) - Vector2i(_drag.get("grab", Vector2i.ZERO))


func preview_result(point: Vector2) -> Dictionary:
	if _drag.get("kind", "") != "equipment" or not is_over_grid(point):
		return {}
	var size: Vector2i = _item_size(_drag["item_id"], _drag["rotated"])
	return loadout.check_fit(size, drop_origin(point), _drag.get("instance_id", ""))


func end_drag(point: Vector2) -> Dictionary:
	if _drag.is_empty():
		return {"ok": false, "reason": &"wrong_state", "message": "Nothing is being dragged."}
	var drag: Dictionary = _drag
	_drag = {}
	var result: Dictionary = _drop(drag, point)
	_set_status(result.get("message", "") if not result["ok"] else String(result.get("done", "Done.")))
	return result


func _drop(drag: Dictionary, point: Vector2) -> Dictionary:
	if is_over_aquarium(point):
		return loadout.place_in_aquarium(drag["item_id"])
	if drag["kind"] == "consumable":
		var slot: int = strip_slot_at(point)
		if is_over_grid(point):
			return loadout._fail(&"not_equipment")
		if slot < 0:
			return {"ok": false, "reason": &"cancelled", "message": "Dropped outside the strip. Nothing changed."}
		if drag["source"] == "strip":
			var moved: Dictionary = loadout.move_consumable(drag["slot"], slot)
			moved["done"] = "Moved %s to slot %d." % [Catalog.display_name(drag["item_id"]), slot + 1]
			return moved
		var key: String = stash[drag["stash_index"]]["key"]
		var added: Dictionary = loadout.add_consumable(slot, key, drag["item_id"])
		if added["ok"]:
			stash.remove_at(drag["stash_index"])
			added["done"] = "Added %s to strip slot %d." % [Catalog.display_name(drag["item_id"]), slot + 1]
		return added
	# Equipment.
	if strip_slot_at(point) >= 0:
		return loadout._fail(&"not_consumable")
	if is_over_stash(point):
		if drag["source"] != "grid":
			return {"ok": false, "reason": &"cancelled", "message": "Already in the stash."}
		var removed: Dictionary = loadout.remove(drag["instance_id"])
		if removed["ok"]:
			stash.append({"key": drag["instance_id"], "kind": "equipment", "item_id": drag["item_id"], "record": removed["record"]})
			removed["done"] = "Unequipped %s. Its bonus is gone." % _name(drag["item_id"])
		return removed
	if not is_over_grid(point):
		return {"ok": false, "reason": &"cancelled", "message": "Dropped outside the grid. Nothing changed."}
	var origin: Vector2i = drop_origin(point)
	var result: Dictionary
	if drag["source"] == "grid":
		result = loadout.move(drag["instance_id"], origin, drag["rotated"])
	else:
		var entry: Dictionary = stash[drag["stash_index"]]
		if entry["record"].is_empty():
			result = loadout.place_new(entry["key"], entry["item_id"], origin, drag["rotated"])
		else:
			result = loadout.place_record(entry["record"], origin, drag["rotated"])
		if result["ok"]:
			stash.remove_at(drag["stash_index"])
	if result["ok"]:
		result["done"] = "Equipped %s at column %d, row %d." % [_name(drag["item_id"]), origin.x + 1, origin.y + 1]
	return result


func rotate_hovered(point: Vector2) -> Dictionary:
	var instance_id: String = loadout.item_at(grid_cell_at(point)) if is_over_grid(point) else ""
	if instance_id == "":
		return {"ok": false, "reason": &"not_found", "message": "Hover over an equipped item to rotate it."}
	var result: Dictionary = loadout.rotate(instance_id)
	_set_status("Rotated %s." % loadout.display_name_of(instance_id) if result["ok"] else "Cannot rotate: " + String(result["message"]))
	return result


func toggle_broken_hovered(point: Vector2) -> void:
	var instance_id: String = loadout.item_at(grid_cell_at(point)) if is_over_grid(point) else ""
	if instance_id == "":
		_set_status("Hover over an equipped item, then press B.")
		return
	var placement: Dictionary = loadout.inventory.get_placement(instance_id)
	var broken: bool = int(placement["durability"]) <= 0
	loadout.inventory.set_durability(instance_id, int(placement["max_durability"]) if broken else 0)
	_set_status(("Repaired %s (debug)." if broken else "Broke %s (debug): it stays equipped but gives no bonus.") % loadout.display_name_of(instance_id))


# --- Test fight -----------------------------------------------------------------------------

func open_test_fight() -> void:
	if _combat_layer != null:
		return
	_combat_layer = Control.new()
	_combat_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = Color(0.08, 0.08, 0.1, 1.0)
	_combat_layer.add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: Control = CombatPanelScript.new()
	panel.configure_loadout(registry, loadout)
	_combat_layer.add_child(panel)
	var back: Button = Button.new()
	back.text = "Back to inventory"
	back.position = Vector2(980, 8)
	back.pressed.connect(close_test_fight)
	_combat_layer.add_child(back)
	add_child(_combat_layer)


func close_test_fight() -> void:
	if _combat_layer == null:
		return
	remove_child(_combat_layer)
	_combat_layer.queue_free()
	_combat_layer = null
	_set_status("Back from the test fight. Consumables used there are gone from the strip.")


func combat_panel() -> Control:
	return null if _combat_layer == null else _combat_layer.get_child(1) as Control


# --- Input ----------------------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if _combat_layer != null:
		return
	var point: Vector2 = get_local_mouse_position()
	if event is InputEventMouseButton:
		var mouse: InputEventMouseButton = event
		if mouse.button_index == MOUSE_BUTTON_LEFT and mouse.pressed:
			begin_drag(point)
		elif mouse.button_index == MOUSE_BUTTON_LEFT and not mouse.pressed and is_dragging():
			end_drag(point)
		elif mouse.button_index == MOUSE_BUTTON_RIGHT and mouse.pressed:
			cancel_drag()
		accept_event()
	elif event is InputEventMouseMotion:
		_update_hover(point)
		queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if _combat_layer != null or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var point: Vector2 = get_local_mouse_position()
	match event.keycode:
		KEY_R:
			if is_dragging():
				rotate_drag()
			else:
				rotate_hovered(point)
		KEY_B:
			toggle_broken_hovered(point)
		KEY_ESCAPE:
			cancel_drag()
		_:
			return
	get_viewport().set_input_as_handled()


func _update_hover(point: Vector2) -> void:
	var lines: PackedStringArray = []
	if is_over_grid(point) and loadout.item_at(grid_cell_at(point)) != "":
		var tip: Dictionary = loadout.tooltip(loadout.item_at(grid_cell_at(point)))
		lines.append("%s  (%dx%d%s)" % [tip["title"], tip["size"].x, tip["size"].y, ", rotated" if tip["rotated"] else ""])
		for bonus: Dictionary in tip["bonuses"]:
			lines.append("  %s %+d%s" % [bonus["name"], bonus["amount"], "" if tip["bonus_active"] else " (inactive)"])
		lines.append("  Durability %d/%d. %s" % [tip["durability"], tip["max_durability"], tip["status"]])
		lines.append("  From: %s" % tip["origin"])
		lines.append("  " + tip["description"])
	elif strip_slot_at(point) >= 0 and not loadout.strip_tooltip(strip_slot_at(point)).is_empty():
		var tip: Dictionary = loadout.strip_tooltip(strip_slot_at(point))
		lines.append("%s  (consumable, slot %d)" % [tip["title"], tip["slot"] + 1])
		lines.append("  Effect: %s" % tip["effect"])
		lines.append("  " + tip["use"])
	elif is_over_aquarium(point):
		var tip: Dictionary = loadout.aquarium_tooltip()
		lines.append(tip["title"])
		lines.append("  " + tip["status"])
	elif stash_index_at(point) >= 0:
		var entry: Dictionary = stash[stash_index_at(point)]
		lines.append("%s  (stash, debug only)" % _name(entry["item_id"]))
		lines.append("  Drag into the %s." % ("grid to equip it" if entry["kind"] == "equipment" else "consumable strip"))
	if is_dragging():
		var preview: Dictionary = preview_result(point)
		if not preview.is_empty():
			lines.append("")
			lines.append("Drop here: " + ("fits" if preview["ok"] else String(preview["message"])))
	_hover_text = "\n".join(lines)
	if _tooltip_label != null:
		_tooltip_label.text = "Tooltip (placeholder data)\n" + (_hover_text if _hover_text != "" else "Hover over an item.")


# --- Display --------------------------------------------------------------------------------

func _name(item_id: String) -> String:
	var data: ContentData = registry.get_item(StringName(item_id))
	if data != null:
		return data.display_name
	return Catalog.display_name(item_id)


func _set_status(text_value: String) -> void:
	if _status != null:
		_status.text = text_value
	_refresh()


func _refresh() -> void:
	if _stats_label == null:
		return
	_mode_label.text = "Mode: %s" % ("Tower (keeps its loadout)" if mode == "tower" else "Crypt (fresh run, empty)")
	var lines: PackedStringArray = ["ATTRIBUTES (base + equipment = total)"]
	var player: CombatantState = loadout.make_combatant()
	for row: Dictionary in loadout.stat_rows():
		if row["kind"] == "attribute":
			lines.append("  %s  %d %+d = %d" % [row["name"], row["base"], row["bonus"], row["total"]])
	lines.append("")
	lines.append("DERIVED (PLACEHOLDER formulas)")
	for row: Dictionary in loadout.stat_rows():
		if row["kind"] == "derived":
			var value_text: String = "%d%%" % roundi(row["total"] * 100.0) if row["id"] in [&"crit_rate", &"flee_chance"] else "%.0f" % row["total"]
			lines.append("  %s = %s   [%s]%s" % [row["name"], value_text, row["formula"], "" if row["in_combat"] else "  (not used in combat yet)"])
	var enemy: EnemyData = registry.get_item(&"enemy_light_test") as EnemyData
	var enemy_speed: float = float(enemy.base_stats.get(&"speed", 0.0)) if enemy != null else 0.0
	lines.append("")
	lines.append("COMBAT READS: max HP %.0f, speed %.0f, flee %d%%" % [player.max_hp(), player.speed(), roundi(Stats.flee_chance_for_speed(player.speed()) * 100.0)])
	lines.append("  vs Placeholder Light Enemy (speed %.0f): %s" % [enemy_speed, "you act first" if player.speed() >= enemy_speed else "the enemy acts first"])
	_stats_label.text = "\n".join(lines)
	_update_hover(get_local_mouse_position())
	queue_redraw()


func _color_for(item_id: String) -> Color:
	var hue: float = float(abs(item_id.hash()) % 360) / 360.0
	return Color.from_hsv(hue, 0.45, 0.65)


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var size_px: int = 13
	# Grid.
	draw_string(font, GRID_ORIGIN + Vector2(0, -6), "Equipment grid 8 x 9 (placing equips)", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	for x: int in Inventory.COLUMNS:
		for y: int in Inventory.ROWS:
			draw_rect(Rect2(GRID_ORIGIN + Vector2(x, y) * CELL, Vector2(CELL, CELL)), Color(0.18, 0.18, 0.22), true)
			draw_rect(Rect2(GRID_ORIGIN + Vector2(x, y) * CELL, Vector2(CELL, CELL)), Color(0.32, 0.32, 0.38), false)
	for placement: Dictionary in loadout.inventory.placements:
		if _drag.get("instance_id", "") == placement["instance_id"]:
			continue
		var rect: Rect2 = Rect2(GRID_ORIGIN + Vector2(int(placement["cell"][0]), int(placement["cell"][1])) * CELL, Vector2(int(placement["size"][0]), int(placement["size"][1])) * CELL).grow(-3)
		var broken: bool = int(placement["durability"]) <= 0
		draw_rect(rect, Color(0.35, 0.35, 0.35) if broken else _color_for(placement["item_id"]), true)
		_draw_label(font, rect, _short(_name(placement["item_id"])) + ("\nBROKEN" if broken else ""))
	# Aquarium.
	draw_string(font, AQUARIUM_ORIGIN + Vector2(0, -6), "Aquarium (no function)", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	draw_rect(Rect2(AQUARIUM_ORIGIN, Vector2(CELL, CELL)), Color(0.1, 0.2, 0.28), true)
	draw_rect(Rect2(AQUARIUM_ORIGIN, Vector2(CELL, CELL)), Color(0.3, 0.5, 0.6), false)
	# Stash.
	draw_string(font, STASH_ORIGIN + Vector2(0, -6), "Stash (debug only, not saved)", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	draw_rect(Rect2(STASH_ORIGIN, Vector2(STASH_COLUMNS * CELL, STASH_ROWS * CELL)), Color(0.14, 0.13, 0.12), true)
	var rects: Array[Rect2] = stash_layout()
	for index: int in stash.size():
		if _drag.get("stash_index", -1) == index:
			continue
		var entry: Dictionary = stash[index]
		var color: Color = _color_for(entry["item_id"]) if entry["kind"] == "equipment" else Color(0.55, 0.3, 0.5)
		draw_rect(rects[index].grow(-3), color, true)
		_draw_label(font, rects[index].grow(-3), _short(_name(entry["item_id"])))
	# Strip (bottom-left).
	draw_string(font, STRIP_ORIGIN + Vector2(0, -6), "Consumables (3 slots, used by Item in combat)", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	for slot: int in Strip.SLOT_COUNT:
		var rect: Rect2 = _strip_rect(slot)
		draw_rect(rect, Color(0.2, 0.15, 0.22), true)
		draw_rect(rect, Color(0.5, 0.35, 0.55), false)
		var entry: Variant = loadout.strip.slots[slot]
		if entry != null and _drag.get("slot", -1) != slot:
			draw_rect(rect.grow(-4), Color(0.55, 0.3, 0.5), true)
			_draw_label(font, rect.grow(-4), _short(Catalog.display_name(entry["item_id"])))
		draw_string(font, rect.position + Vector2(2, CELL + 14), str(slot + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, size_px)
	# Drag preview.
	if is_dragging():
		var point: Vector2 = get_local_mouse_position()
		var size: Vector2i = _item_size(_drag["item_id"], _drag.get("rotated", false)) if _drag["kind"] == "equipment" else Vector2i.ONE
		var preview: Dictionary = preview_result(point)
		var color: Color = Color(0.9, 0.9, 0.9, 0.5)
		var top_left: Vector2 = point - Vector2(_drag.get("grab", Vector2i.ZERO)) * CELL - Vector2(CELL, CELL) * 0.5
		if not preview.is_empty():
			color = Color(0.3, 0.9, 0.4, 0.55) if preview["ok"] else Color(0.95, 0.3, 0.3, 0.55)
			top_left = GRID_ORIGIN + Vector2(drop_origin(point)) * CELL
		var rect: Rect2 = Rect2(top_left, Vector2(size) * CELL)
		draw_rect(rect, color, true)
		_draw_label(font, rect, _short(_name(_drag["item_id"])))


func _short(text_value: String) -> String:
	return text_value.replace("Placeholder ", "")


func _draw_label(font: Font, rect: Rect2, text_value: String) -> void:
	draw_multiline_string(font, rect.position + Vector2(3, 13), text_value, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 4, 9 if rect.size.x < CELL * 1.5 else 11, -1, Color(1, 1, 1))
