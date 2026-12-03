extends Node2D
class_name GranularWorld

signal stats_changed(total_particles: int, water_particles: int)

# 14,208 simulation cells: a deliberate compromise for older Android phones.
const GRID_W: int = 192
const GRID_H: int = 74
const CELL_PIXELS: int = 5
const SIM_HZ: float = 20.0
const RENDER_HZ: float = 15.0

const EMPTY: int = 0
const SAND: int = 1
const SOIL: int = 2
const STONE: int = 3
const WATER: int = 4
const WOOD: int = 5
const ICE: int = 6
const LAVA: int = 7
const BOMB: int = 8
const FIRE: int = 9
const SMOKE: int = 10

var paused: bool = false
var _cells := PackedByteArray()
var _updated := PackedByteArray()
var _life := PackedByteArray()
var _pixels := PackedByteArray()
var _palette: Array[Color] = []
var _image: Image
var _texture: ImageTexture
var _rng := RandomNumberGenerator.new()
var _tick: int = 0
var _sim_accum: float = 0.0
var _render_accum: float = 0.0
var _stats_accum: float = 0.0
var _dirty: bool = true
var _blast_time: float = 0.0
var _blast_center := Vector2.ZERO

func _ready() -> void:
	_rng.randomize()
	_cells.resize(GRID_W * GRID_H)
	_cells.fill(EMPTY)
	_updated.resize(GRID_W * GRID_H)
	_updated.fill(0)
	_life.resize(GRID_W * GRID_H)
	_life.fill(0)
	_pixels.resize(GRID_W * GRID_H * 4)
	_palette = [
		Color(0, 0, 0, 0), Color("d8b15f"), Color("865332"),
		Color("65758a"), Color(0.16, 0.48, 0.88, 0.94),
		Color("95613a"), Color("a9eaff"), Color("ff6b2e"),
		Color("303746"), Color("ffb52e"), Color("a9b7c7")
	]
	_image = Image.create(GRID_W, GRID_H, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	_build_world()
	_render_world()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.10)
	if not paused:
		_sim_accum = minf(_sim_accum + dt, 0.10)
		var steps: int = 0
		while _sim_accum >= 1.0 / SIM_HZ and steps < 2:
			_simulate_step()
			_sim_accum -= 1.0 / SIM_HZ
			steps += 1
	else:
		_sim_accum = 0.0

	_render_accum += dt
	if _dirty and _render_accum >= 1.0 / RENDER_HZ:
		_render_accum = 0.0
		_render_world()

	_stats_accum += dt
	if _stats_accum >= 1.0:
		_stats_accum = 0.0
		_emit_stats()

	if _blast_time > 0.0:
		_blast_time = maxf(0.0, _blast_time - dt)
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0, 0, GRID_W * CELL_PIXELS, GRID_H * CELL_PIXELS), Color("111d30"))
	if _texture != null:
		draw_texture_rect(_texture, Rect2(0, 0, GRID_W * CELL_PIXELS, GRID_H * CELL_PIXELS), false)
	if _blast_time > 0.0:
		var progress: float = 1.0 - _blast_time / 0.22
		draw_arc(_blast_center, lerpf(8.0, 72.0, progress), 0.0, TAU, 48,
			Color(1.0, 0.72, 0.25, _blast_time / 0.22), 4.0)

func paint_screen(position: Vector2, material: int, radius: int) -> void:
	var cx: int = int(position.x / CELL_PIXELS)
	var cy: int = int(position.y / CELL_PIXELS)
	if cx <= 0 or cx >= GRID_W - 1 or cy < 1 or cy >= GRID_H - 1:
		return

	# One charge per tap; painting a brush-sized cluster of bombs is not useful.
	if material == BOMB:
		var bomb_index: int = cy * GRID_W + cx
		_cells[bomb_index] = BOMB
		_life[bomb_index] = 55
		_dirty = true
		queue_redraw()
		return

	var r: int = clampi(radius, 1, 12)
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if dx * dx + dy * dy > r * r:
				continue
			var x: int = cx + dx
			var y: int = cy + dy
			if x <= 0 or x >= GRID_W - 1 or y < 1 or y >= GRID_H - 1:
				continue
			var index: int = y * GRID_W + x
			_cells[index] = material
			_life[index] = 38 if material == FIRE else 0
	_dirty = true
	queue_redraw()

func reset_world() -> void:
	_cells.fill(EMPTY)
	_life.fill(0)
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

	# Starter hill and sand cap so the player sees granular terrain immediately.
	for x in range(54, 98):
		var height: int = 15 - int(absf(float(x - 76)) * 0.55)
		var surface: int = GRID_H - 1 - height
		for y in range(surface, GRID_H - 1):
			_cells[y * GRID_W + x] = SOIL
		if x >= 65 and x <= 88:
			for y in range(surface - 3, surface):
				_cells[y * GRID_W + x] = SAND

	# A shallow pool in the right-hand side.
	for y in range(GRID_H - 5, GRID_H - 1):
		for x in range(132, 158):
			_cells[y * GRID_W + x] = WATER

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
			match _cells[index]:
				EMPTY, STONE, WOOD, ICE:
					continue
				SAND, SOIL:
					_step_granular(x, y, _cells[index])
				BOMB:
					if _life[index] > 0:
						_life[index] -= 1
					if _life[index] == 0:
						_explode(x, y)
					else:
						_step_granular(x, y, BOMB)
				WATER:
					_step_liquid(x, y, WATER)
				LAVA:
					_step_lava(x, y)
				FIRE, SMOKE:
					_step_gas(x, y, _cells[index])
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

func _step_lava(x: int, y: int) -> void:
	var index: int = y * GRID_W + x
	if _lava_contact(index, index - GRID_W) or _lava_contact(index, index + 1) \
			or _lava_contact(index, index + GRID_W) or _lava_contact(index, index - 1):
		return
	_ignite_wood(index)
	_step_liquid(x, y, LAVA)

func _lava_contact(source: int, neighbour: int) -> bool:
	if _cells[neighbour] == WATER:
		_cells[source] = STONE
		_cells[neighbour] = STONE
		_updated[source] = 1
		_updated[neighbour] = 1
		return true
	if _cells[neighbour] == ICE and _rng.randf() < 0.16:
		_cells[neighbour] = WATER
		_updated[neighbour] = 1
	return false

func _ignite_wood(index: int) -> void:
	var n1: int = index - GRID_W
	var n2: int = index + 1
	var n3: int = index + GRID_W
	var n4: int = index - 1
	if _cells[n1] == WOOD and _rng.randf() < 0.02:
		_ignite_cell(n1, 70)
	if _cells[n2] == WOOD and _rng.randf() < 0.02:
		_ignite_cell(n2, 70)
	if _cells[n3] == WOOD and _rng.randf() < 0.02:
		_ignite_cell(n3, 70)
	if _cells[n4] == WOOD and _rng.randf() < 0.02:
		_ignite_cell(n4, 70)

func _ignite_cell(index: int, duration: int) -> void:
	_cells[index] = FIRE
	_life[index] = duration
	_updated[index] = 1

func _step_gas(x: int, y: int, material: int) -> void:
	var index: int = y * GRID_W + x
	if material == FIRE:
		if _touching_water(index):
			_cells[index] = SMOKE
			_life[index] = 24
			_updated[index] = 1
			return
		if _life[index] > 0:
			_life[index] -= 1
		if _life[index] == 0:
			_cells[index] = SMOKE
			_life[index] = 24
			_updated[index] = 1
			return
		_ignite_wood(index)
	else:
		if _life[index] > 0:
			_life[index] -= 1
		if _life[index] == 0:
			_cells[index] = EMPTY
			return

	var dir: int = -1 if _rng.randf() < 0.5 else 1
	if _try_move(x, y, x, y - 1, material):
		return
	if _try_move(x, y, x + dir, y - 1, material):
		return
	if _try_move(x, y, x - dir, y - 1, material):
		return
	if _try_move(x, y, x + dir, y, material):
		return
	_try_move(x, y, x - dir, y, material)

func _touching_water(index: int) -> bool:
	return _cells[index - GRID_W] == WATER or _cells[index + 1] == WATER \
		or _cells[index + GRID_W] == WATER or _cells[index - 1] == WATER

func _try_move(fx: int, fy: int, tx: int, ty: int, material: int) -> bool:
	if tx <= 0 or tx >= GRID_W - 1 or ty < 1 or ty >= GRID_H - 1:
		return false
	var destination: int = ty * GRID_W + tx
	if _cells[destination] != EMPTY or _updated[destination] != 0:
		return false
	var source: int = fy * GRID_W + fx
	_cells[destination] = material
	_cells[source] = EMPTY
	_life[destination] = _life[source]
	_life[source] = 0
	_updated[destination] = 1
	return true

func _explode(x: int, y: int) -> void:
	var center: int = y * GRID_W + x
	_cells[center] = EMPTY
	_life[center] = 0
	_updated[center] = 1
	_blast_center = Vector2(float(x * CELL_PIXELS) + 2.5, float(y * CELL_PIXELS) + 2.5)
	_blast_time = 0.22
	const RADIUS: int = 11
	for dy in range(-RADIUS, RADIUS + 1):
		for dx in range(-RADIUS, RADIUS + 1):
			var dist_sq: int = dx * dx + dy * dy
			if dist_sq > RADIUS * RADIUS:
				continue
			var tx: int = x + dx
			var ty: int = y + dy
			if tx <= 0 or tx >= GRID_W - 1 or ty < 1 or ty >= GRID_H - 1:
				continue
			var index: int = ty * GRID_W + tx
			var material: int = _cells[index]
			if material == BOMB:
				_life[index] = 1
				_updated[index] = 1
				continue
			if material == STONE and dist_sq > 34 and _rng.randf() < 0.78:
				continue
			if material == WOOD:
				_ignite_cell(index, 55)
			elif material == WATER:
				_cells[index] = SMOKE
				_life[index] = 25
				_updated[index] = 1
			elif material == EMPTY:
				if dist_sq < 25 and _rng.randf() < 0.30:
					_cells[index] = FIRE
					_life[index] = 22
					_updated[index] = 1
			elif dist_sq < 24 and _rng.randf() < 0.25:
				_ignite_cell(index, 30)
			else:
				_cells[index] = EMPTY
				_life[index] = 0
				_updated[index] = 1
	queue_redraw()

func _render_world() -> void:
	for index in range(_cells.size()):
		var color: Color = _palette[_cells[index]]
		var offset: int = index * 4
		_pixels[offset] = int(color.r * 255.0)
		_pixels[offset + 1] = int(color.g * 255.0)
		_pixels[offset + 2] = int(color.b * 255.0)
		_pixels[offset + 3] = int(color.a * 255.0)
	_image.set_data(GRID_W, GRID_H, false, Image.FORMAT_RGBA8, _pixels)
	_texture.update(_image)
	_dirty = false
	queue_redraw()

func _emit_stats() -> void:
	var total: int = 0
	var water_count: int = 0
	for cell in _cells:
		if cell != EMPTY:
			total += 1
		if cell == WATER:
			water_count += 1
	stats_changed.emit(total, water_count)
