extends Node2D
class_name GranularWorld

signal stats_changed(total_particles: int, water_particles: int)

const GRID_W: int = 240
const GRID_H: int = 109
const CELL_PIXELS: int = 4
const SIM_HZ: float = 30.0

const EMPTY: int = 0
const SAND: int = 1
const SOIL: int = 2
const STONE: int = 3
const WATER: int = 4
const WOOD: int = 5
const ICE: int = 6
const LAVA: int = 7

var paused: bool = false
var _cells := PackedByteArray()
var _updated := PackedByteArray()
var _image: Image
var _texture: ImageTexture
var _rng := RandomNumberGenerator.new()
var _tick: int = 0
var _accumulator: float = 0.0
var _stats_timer: float = 0.0
var _dirty: bool = true

func _ready() -> void:
	_rng.randomize()
	_cells.resize(GRID_W * GRID_H)
	_cells.fill(EMPTY)
	_updated.resize(GRID_W * GRID_H)
	_updated.fill(0)
	_image = Image.create(GRID_W, GRID_H, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	_build_world()
	_render_world()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_process(true)

func _process(delta: float) -> void:
	if not paused:
		_accumulator += delta
		var steps: int = 0
		while _accumulator >= 1.0 / SIM_HZ and steps < 3:
			_simulate_step()
			_accumulator -= 1.0 / SIM_HZ
			steps += 1
	else:
		_accumulator = 0.0

	_stats_timer += delta
	if _stats_timer >= 0.5:
		_stats_timer = 0.0
		_emit_stats()

	if _dirty:
		_render_world()

func _draw() -> void:
	draw_rect(Rect2(0, 0, GRID_W * CELL_PIXELS, GRID_H * CELL_PIXELS), Color("111d30"))
	draw_rect(Rect2(0, 48, GRID_W * CELL_PIXELS, 2), Color(0.25, 0.42, 0.58, 0.16))
	if _texture != null:
		draw_texture_rect(_texture, Rect2(0, 0, GRID_W * CELL_PIXELS, GRID_H * CELL_PIXELS), false)

func paint_screen(screen_position: Vector2, material: int, radius: int) -> void:
	var cell_x: int = int(screen_position.x / CELL_PIXELS)
	var cell_y: int = int(screen_position.y / CELL_PIXELS)
	var r: int = clampi(radius, 1, 14)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r * r:
				continue
			var x: int = cell_x + dx
			var y: int = cell_y + dy
			if x <= 0 or x >= GRID_W - 1 or y < 1 or y >= GRID_H - 1:
				continue
			if material == EMPTY:
				_cells[y * GRID_W + x] = EMPTY
			else:
				var fill_chance: float = 0.88
				if material == WATER:
					fill_chance = 0.96
				elif material == STONE:
					fill_chance = 0.78
				if _rng.randf() <= fill_chance:
					_cells[y * GRID_W + x] = material
	_dirty = true
	queue_redraw()

func reset_world() -> void:
	_cells.fill(EMPTY)
	_build_world()
	_dirty = true
	queue_redraw()
	_emit_stats()

func _build_world() -> void:
	for x in range(GRID_W):
		_cells[(GRID_H - 1) * GRID_W + x] = STONE
	for y in range(GRID_H):
		_cells[y * GRID_W] = STONE
		_cells[y * GRID_W + GRID_W - 1] = STONE

func _simulate_step() -> void:
	_tick += 1
	_updated.fill(0)
	var reverse: bool = (_tick % 2) == 0
	for y in range(GRID_H - 2, 0, -1):
		for i in range(1, GRID_W - 1):
			var x: int = i if not reverse else GRID_W - 1 - i
			var index: int = y * GRID_W + x
			if _updated[index] != 0:
				continue
			var material: int = _cells[index]
			if material == EMPTY or material == STONE or material == WOOD or material == ICE:
				continue
			if material == SAND or material == SOIL:
				_step_granular(x, y, material)
			elif material == WATER:
				_step_liquid(x, y, material)
			elif material == LAVA:
				if _quench_lava(x, y):
					continue
				_step_liquid(x, y, material)
	_dirty = true

func _step_granular(x: int, y: int, material: int) -> void:
	if _try_move(x, y, x, y + 1, material):
		return
	var dir: int = -1 if _rng.randf() < 0.5 else 1
	if _try_move(x, y, x + dir, y + 1, material):
		return
	_try_move(x, y, x - dir, y + 1, material)

func _step_liquid(x: int, y: int, material: int) -> void:
	if _try_move(x, y, x, y + 1, material):
		return
	var dir: int = -1 if _rng.randf() < 0.5 else 1
	if _try_move(x, y, x + dir, y + 1, material):
		return
	if _try_move(x, y, x - dir, y + 1, material):
		return
	if _try_move(x, y, x + dir, y, material):
		return
	_try_move(x, y, x - dir, y, material)

func _try_move(from_x: int, from_y: int, to_x: int, to_y: int, material: int) -> bool:
	if to_x <= 0 or to_x >= GRID_W - 1 or to_y < 1 or to_y >= GRID_H - 1:
		return false
	var destination: int = to_y * GRID_W + to_x
	if _cells[destination] != EMPTY or _updated[destination] != 0:
		return false
	var source: int = from_y * GRID_W + from_x
	_cells[destination] = material
	_cells[source] = EMPTY
	_updated[destination] = 1
	return true

func _quench_lava(x: int, y: int) -> bool:
	var index: int = y * GRID_W + x
	var neighbour_index: int = index - GRID_W
	if _cells[neighbour_index] == WATER and _rng.randf() < 0.18:
		_cells[index] = STONE
		_cells[neighbour_index] = STONE
		_updated[index] = 1
		_updated[neighbour_index] = 1
		return true
	neighbour_index = index + 1
	if _cells[neighbour_index] == WATER and _rng.randf() < 0.18:
		_cells[index] = STONE
		_cells[neighbour_index] = STONE
		_updated[index] = 1
		_updated[neighbour_index] = 1
		return true
	neighbour_index = index + GRID_W
	if _cells[neighbour_index] == WATER and _rng.randf() < 0.18:
		_cells[index] = STONE
		_cells[neighbour_index] = STONE
		_updated[index] = 1
		_updated[neighbour_index] = 1
		return true
	neighbour_index = index - 1
	if _cells[neighbour_index] == WATER and _rng.randf() < 0.18:
		_cells[index] = STONE
		_cells[neighbour_index] = STONE
		_updated[index] = 1
		_updated[neighbour_index] = 1
		return true
	return false

func _render_world() -> void:
	for y in range(GRID_H):
		for x in range(GRID_W):
			var index: int = y * GRID_W + x
			var material: int = _cells[index]
			var color: Color = _color_for(material)
			if material != EMPTY:
				var noise: int = (x * 17 + y * 31 + (x * y) % 19) % 13
				color = color.lightened(float(noise) * 0.006)
			_image.set_pixel(x, y, color)
	_texture.update(_image)
	_dirty = false
	queue_redraw()

func _color_for(material: int) -> Color:
	match material:
		SAND: return Color("d8b15f")
		SOIL: return Color("865332")
		STONE: return Color("65758a")
		WATER: return Color(0.16, 0.48, 0.88, 0.92)
		WOOD: return Color("95613a")
		ICE: return Color("a9eaff")
		LAVA: return Color("ff6b2e")
		_: return Color(0, 0, 0, 0)

func _emit_stats() -> void:
	var total: int = 0
	var water_count: int = 0
	for cell in _cells:
		if cell != EMPTY and cell != STONE:
			total += 1
		if cell == WATER:
			water_count += 1
	stats_changed.emit(total, water_count)
