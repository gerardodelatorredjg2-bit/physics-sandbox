extends Node2D

const WORLD_SCRIPT = preload("res://scripts/granular_world.gd")
const MATERIAL_ICON_ATLAS: Texture2D = preload("res://assets/material_icons.svg")
const ICE_BIOME_ATLAS: Texture2D = preload("res://assets/sprites/generated_pack/ice_biome_atlas_128.png")
const LAVA_BIOME_ATLAS: Texture2D = preload("res://assets/sprites/generated_pack/lava_biome_atlas_128.png")

const MATERIAL_ERASE: int = 0
const MATERIAL_SAND: int = 1
const MATERIAL_SOIL: int = 2
const MATERIAL_STONE: int = 3
const MATERIAL_WATER: int = 4
const MATERIAL_WOOD: int = 5
const MATERIAL_ICE: int = 6
const MATERIAL_LAVA: int = 7
const MATERIAL_BOMB: int = 8
const MATERIAL_FIRE: int = 9

const WORLD_WIDTH: float = 896.0
const WORLD_HEIGHT: float = 336.0

var _world: GranularWorld
var _selected_material: int = MATERIAL_SAND
var _brush_radius: int = 3
var _paused: bool = false
var _count_label: Label
var _state_label: Label
var _brush_label: Label
var _pause_button: Button

func _ready() -> void:
	Engine.max_fps = 30
	_world = WORLD_SCRIPT.new() as GranularWorld
	add_child(_world)
	_layout_world()
	get_viewport().size_changed.connect(_layout_world)
	_world.stats_changed.connect(_on_stats_changed)
	_build_hud()

func _layout_world() -> void:
	if not is_instance_valid(_world):
		return
	var view_size: Vector2 = get_viewport_rect().size
	var available_height: float = maxf(0.0, view_size.y - 168.0)
	var world_y: float = 64.0 + maxf(0.0, (available_height - WORLD_HEIGHT) * 0.5)
	_world.position = Vector2(maxf(0.0, (view_size.x - WORLD_WIDTH) * 0.5), world_y)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_paint(event.position)
	elif event is InputEventScreenDrag:
		_paint(event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_paint(event.position)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_paint(event.position)

func _paint(position: Vector2) -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if position.y < 64.0 or position.y > viewport_size.y - 104.0:
		return
	_world.paint_screen(_world.to_local(position), _selected_material, _brush_radius)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	layer.add_child(root)

	var header := PanelContainer.new()
	header.anchor_right = 1.0
	header.offset_bottom = 64.0
	header.mouse_filter = Control.MOUSE_FILTER_STOP
	header.add_theme_stylebox_override("panel", _panel_style(Color("17243a"), Color("344b68")))
	root.add_child(header)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	header.add_child(top_row)

	var title := Label.new()
	title.text = "PHYSICS LAB"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("e7f2ff"))
	top_row.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "PIXEL SANDBOX"
	subtitle.add_theme_font_size_override("font_size", 10)
	subtitle.add_theme_color_override("font_color", Color("93acc8"))
	top_row.add_child(subtitle)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	_count_label = Label.new()
	_count_label.text = "PARTICULAS 0"
	_count_label.add_theme_font_size_override("font_size", 11)
	_count_label.add_theme_color_override("font_color", Color("cde4fa"))
	top_row.add_child(_count_label)

	var brush_minus := _make_button("−", 38, 40)
	brush_minus.pressed.connect(_change_brush.bind(-1))
	top_row.add_child(brush_minus)
	_brush_label = Label.new()
	_brush_label.text = "3"
	_brush_label.custom_minimum_size.x = 16
	_brush_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_brush_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_brush_label.add_theme_color_override("font_color", Color("f5e5b5"))
	top_row.add_child(_brush_label)
	var brush_plus := _make_button("+", 38, 40)
	brush_plus.pressed.connect(_change_brush.bind(1))
	top_row.add_child(brush_plus)
	_pause_button = _make_button("PAUSA", 66, 40)
	_pause_button.pressed.connect(_toggle_pause)
	top_row.add_child(_pause_button)
	var reset_button := _make_button("RESET", 62, 40)
	reset_button.pressed.connect(_reset)
	top_row.add_child(reset_button)

	var footer := PanelContainer.new()
	footer.anchor_left = 0.0
	footer.anchor_top = 1.0
	footer.anchor_right = 1.0
	footer.anchor_bottom = 1.0
	footer.offset_top = -104.0
	footer.mouse_filter = Control.MOUSE_FILTER_STOP
	footer.add_theme_stylebox_override("panel", _panel_style(Color("17243a"), Color("344b68")))
	root.add_child(footer)
	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 3)
	footer.add_child(bottom_row)

	bottom_row.add_child(_make_material_button("ARENA", MATERIAL_SAND, Color("c79a45")))
	bottom_row.add_child(_make_material_button("TIERRA", MATERIAL_SOIL, Color("865332")))
	bottom_row.add_child(_make_material_button("AGUA", MATERIAL_WATER, Color("246fc1")))
	bottom_row.add_child(_make_material_button("ROCA", MATERIAL_STONE, Color("596b83")))
	bottom_row.add_child(_make_material_button("MADERA", MATERIAL_WOOD, Color("95613a")))
	bottom_row.add_child(_make_material_button("HIELO", MATERIAL_ICE, Color("83cde8")))
	bottom_row.add_child(_make_material_button("LAVA", MATERIAL_LAVA, Color("b84b2b")))
	bottom_row.add_child(_make_material_button("FUEGO", MATERIAL_FIRE, Color("e6782b")))
	bottom_row.add_child(_make_material_button("BOMBA", MATERIAL_BOMB, Color("3a4354")))
	bottom_row.add_child(_make_material_button("BORRAR", MATERIAL_ERASE, Color("47546a")))

	_state_label = Label.new()
	_state_label.text = "TOCA Y ARRASTRA"
	_state_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_state_label.add_theme_font_size_override("font_size", 9)
	_state_label.add_theme_color_override("font_color", Color("9fb5cf"))
	bottom_row.add_child(_state_label)

func _make_material_button(caption: String, material: int, tint: Color) -> Button:
	var button := _make_button(caption, 58, 58)
	var icon := AtlasTexture.new()
	# Reuse the generated biome sprites for the ice and lava tools.
	if material == MATERIAL_ICE:
		icon.atlas = ICE_BIOME_ATLAS
		icon.region = Rect2(Vector2(96.0, 0.0), Vector2(16.0, 16.0))
	elif material == MATERIAL_LAVA:
		icon.atlas = LAVA_BIOME_ATLAS
		icon.region = Rect2(Vector2(32.0, 0.0), Vector2(16.0, 16.0))
	else:
		icon.atlas = MATERIAL_ICON_ATLAS
		icon.region = Rect2(Vector2(float(material * 16), 0.0), Vector2(16.0, 16.0))
	button.icon = icon
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.expand_icon = false
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_constant_override("icon_max_width", 18)
	button.add_theme_constant_override("h_separation", 2)
	button.add_theme_font_size_override("font_size", 9)
	button.add_theme_stylebox_override("normal", _button_style(tint.darkened(0.35), tint.lightened(0.12)))
	button.add_theme_stylebox_override("hover", _button_style(tint.darkened(0.18), tint.lightened(0.25)))
	button.add_theme_stylebox_override("pressed", _button_style(tint, Color("f4f8ff")))
	button.pressed.connect(_select_material.bind(material, caption))
	return button

func _make_button(caption: String, width: float, height: float) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(width, height)
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Color("f2f6fc"))
	button.add_theme_stylebox_override("normal", _button_style(Color("293e59"), Color("476280")))
	button.add_theme_stylebox_override("hover", _button_style(Color("385574"), Color("7395b7")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("486b8d"), Color("a5c7e8")))
	return button

func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	return style

func _button_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 3.0
	style.content_margin_right = 3.0
	style.content_margin_top = 3.0
	style.content_margin_bottom = 3.0
	return style

func _select_material(material: int, caption: String) -> void:
	_selected_material = material
	_state_label.text = "HERRAMIENTA: " + caption

func _change_brush(amount: int) -> void:
	_brush_radius = clampi(_brush_radius + amount, 1, 8)
	_brush_label.text = str(_brush_radius)

func _toggle_pause() -> void:
	_paused = not _paused
	_world.paused = _paused
	_state_label.text = "SIMULACION PAUSADA" if _paused else "TOCA Y ARRASTRA"
	_pause_button.text = "SEGUIR" if _paused else "PAUSA"

func _reset() -> void:
	_world.reset_world()
	_paused = false
	_world.paused = false
	_pause_button.text = "PAUSA"
	_state_label.text = "MUNDO REINICIADO"

func _on_stats_changed(total_particles: int, water_particles: int) -> void:
	if is_instance_valid(_count_label):
		_count_label.text = "CELDAS %d | AGUA %d" % [total_particles, water_particles]
