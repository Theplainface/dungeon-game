extends SceneTree
## Rebuilds res://scenes/d04/d04_pixel_benchmark.tscn from the assets in res://assets/d04/.
## Run after tools/d04/pixelize.py:
##   godot --headless --path . --script res://scripts/d04/build_d04_benchmark.gd

const OUT: String = "res://scenes/d04/d04_pixel_benchmark.tscn"
const A: String = "res://assets/d04/"
const GREEN: Color = Color("4ce08a")
const PURPLE: Color = Color("a24dff")
const ORANGE: Color = Color("f08a3a")

var _root: Control


func _initialize() -> void:
	_root = Control.new()
	_root.name = "D04PixelBenchmark"
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.set_script(load("res://scripts/d04/d04_pixel_benchmark.gd"))

	var bg: ColorRect = ColorRect.new()
	bg.name = "Letterbox"
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_root, bg)

	var container: SubViewportContainer = SubViewportContainer.new()
	container.name = "StageContainer"
	container.size = Vector2(640, 360)
	container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(_root, container)

	var stage: SubViewport = SubViewport.new()
	stage.name = "Stage"
	stage.size = Vector2i(640, 360)
	stage.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	stage.snap_2d_transforms_to_pixel = true
	stage.snap_2d_vertices_to_pixel = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_add(container, stage)

	_build_combat(stage)
	_build_menu(stage)

	var hud: CanvasLayer = CanvasLayer.new()
	hud.name = "Hud"
	hud.layer = 10
	_add(_root, hud)
	var label: Label = Label.new()
	label.name = "Readout"
	label.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	label.offset_right = -12.0
	label.offset_top = 8.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color("e8dfc8"))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	label.text = "FPS --"
	_add(hud, label)

	var packed: PackedScene = PackedScene.new()
	var err: int = packed.pack(_root)
	if err == OK:
		err = ResourceSaver.save(packed, OUT)
	print("build_d04_benchmark: ", "saved " + OUT if err == OK else "FAILED %d" % err)
	_root.free()
	quit(0 if err == OK else 1)


func _add(parent: Node, child: Node) -> void:
	parent.add_child(child)
	child.owner = _root


func _sprite(parent: Node, n: String, file: String, pos: Vector2) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.name = n
	s.texture = load(A + file)
	s.centered = false
	s.position = pos
	_add(parent, s)
	return s


func _anim(parent: Node, n: String, prefix: String, frames: int, fps: float, pos: Vector2) -> AnimatedSprite2D:
	var sf: SpriteFrames = SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_loop("idle", true)
	sf.set_animation_speed("idle", fps)
	for i: int in frames:
		sf.add_frame("idle", load(A + "%s_%d.png" % [prefix, i]))
	if sf.has_animation("default"):
		sf.remove_animation("default")
	var a: AnimatedSprite2D = AnimatedSprite2D.new()
	a.name = n
	a.sprite_frames = sf
	a.animation = "idle"
	a.autoplay = "idle"
	a.centered = false
	a.position = pos
	_add(parent, a)
	return a


func _particles(parent: Node, n: String, colour: Color, tex: String, amount: int, alpha: float,
		rect: Vector2, centre: Vector2, speed: Vector2, life: float) -> CPUParticles2D:
	var p: CPUParticles2D = CPUParticles2D.new()
	p.name = n
	p.texture = load(A + tex)
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.randomness = 0.5
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect
	p.position = centre
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.gravity = Vector2(0, -2)
	p.initial_velocity_min = speed.x
	p.initial_velocity_max = speed.y
	p.color = Color(colour, alpha)
	var ramp: Gradient = Gradient.new()  # fade in, hold, fade out
	ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	p.color_ramp = ramp
	var mat: CanvasItemMaterial = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	_add(parent, p)
	return p


func _build_combat(stage: Node) -> void:
	var view: Node2D = Node2D.new()
	view.name = "CombatView"
	_add(stage, view)
	_sprite(view, "Room", "room_crypt.png", Vector2.ZERO)
	# Moon-shaft dust and crystal glow, kept faint so they read as luminescence, not noise.
	_particles(view, "MoonDust", Color("c8d3e0"), "spark_3.png", 24, 0.45, Vector2(40, 80), Vector2(350, 170), Vector2(1, 4), 7.0)
	_anim(view, "Beetle", "beetle_idle", 4, 4.0, Vector2(396, 178))
	_particles(view, "CrystalGlow", PURPLE, "spark_3.png", 10, 0.8, Vector2(18, 10), Vector2(482, 196), Vector2(3, 8), 2.5)
	_anim(view, "Gravewarden", "gravewarden_idle", 4, 3.0, Vector2(40, 182))
	_particles(view, "LanternEmbers", ORANGE, "spark_3.png", 6, 0.9, Vector2(3, 3), Vector2(156, 288), Vector2(2, 6), 1.6)

	var hp: Node2D = Node2D.new()
	hp.name = "HealthBar"
	hp.position = Vector2(10, 10)
	_add(view, hp)
	for spec: Array in [["Frame", Vector2(0, 0), Vector2(104, 10), "07060f"], ["Back", Vector2(2, 2), Vector2(100, 6), "3a3366"],
			["Fill", Vector2(2, 2), Vector2(78, 6), "9c2f2a"], ["Shine", Vector2(2, 2), Vector2(78, 2), "d9504a"]]:
		var r: ColorRect = ColorRect.new()
		r.name = spec[0]
		r.position = spec[1]
		r.size = spec[2]
		r.color = Color(spec[3])
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_add(hp, r)
	_sprite(view, "CardBulwark", "card_bulwark.png", Vector2(566, 248))


func _build_menu(stage: Node) -> void:
	var view: Node2D = Node2D.new()
	view.name = "MenuView"
	view.visible = false
	_add(stage, view)
	_sprite(view, "Backdrop", "menu_a2.png", Vector2.ZERO)
	var full: Vector2 = Vector2(320, 180)
	var mid: Vector2 = Vector2(320, 200)
	# Far layer: many tiny, slow, dim motes. Near layer: fewer, brighter, faster crosses.
	for spec: Array in [["Green", GREEN], ["Purple", PURPLE], ["Orange", ORANGE]]:
		_particles(view, "Far" + spec[0], spec[1], "spark_3.png", 36, 0.55, full, mid, Vector2(1, 4), 8.0)
	for spec: Array in [["Green", GREEN], ["Purple", PURPLE], ["Orange", ORANGE]]:
		_particles(view, "Near" + spec[0], spec[1], "spark_5.png", 10, 1.0, full, mid, Vector2(4, 10), 5.0)
	# Crypt doorway: a tight purple glow plume at the mausoleum (lower right).
	_particles(view, "CryptPlume", PURPLE, "spark_3.png", 14, 0.9, Vector2(10, 6), Vector2(574, 330), Vector2(2, 6), 2.5)
