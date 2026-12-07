class_name DungeonHud
extends CanvasLayer
## Minimal on-screen readout of the player's cell and facing.

const MARGIN: float = 12.0
const FONT_SIZE: int = 20

var _label: Label = Label.new()
var _player: GridPlayer


func _ready() -> void:
	_label.position = Vector2(MARGIN, MARGIN)
	_label.add_theme_font_size_override("font_size", FONT_SIZE)
	add_child(_label)


## Starts showing this player's state and keeps it up to date.
func bind(player: GridPlayer) -> void:
	_player = player
	_player.stepped.connect(_on_stepped)
	_player.turned.connect(_on_turned)
	_refresh()


func _on_stepped(_new_cell: Vector2i) -> void:
	_refresh()


func _on_turned(_new_facing: GridPlayer.Facing) -> void:
	_refresh()


func _refresh() -> void:
	var facing_name: String = String(GridPlayer.Facing.keys()[_player.facing]).capitalize()
	_label.text = "Cell %d,%d  Facing %s" % [_player.cell.x, _player.cell.y, facing_name]
