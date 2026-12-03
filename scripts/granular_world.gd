extends Node2D
class_name GranularWorld

signal stats_changed(total_particles: int, water_particles: int)

# Perfil de bajo consumo para telefonos Android antiguos.
const GRID_W: int = 128
const GRID_H: int = 48
const CELL_PIXELS: int = 7
const SPRITE_SCALE: int = 2
const SIM_HZ: float = 12.0
const RENDER_HZ: float = 8.0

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
var _material_patterns: Array[PackedByteArray] = []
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
	_build_material_patterns()
	var texture_width: int = GRID_W * SPRITE_SCALE
	var texture_height: int = GRID_H * SPRITE_SCALE
	_pixels.resize(texture_width * texture_height * 4)
	_pixels.fill(0)
	_image = Image.create(texture_width, texture_height, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	_build_world()
	_render_world()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _build_material_patterns() -> void:
	_material_patterns.clear()
	_material_patterns.append(_make_pattern(Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0)))
	_material_patterns.append(_make_pattern(Color("d8b15f"), Color("f2d48a"), Color("ad823a"), Color("dfbb70")))
	_material_patterns.append(_make_pattern(Color("865332"), Color("a66c43"), Color("593722"), Color("8e5a37")))
	_material_patterns.append(_make_pattern(Color("65758a"), Color("8b9bb0"), Color("465569"), Color("74869a")))
	_material_patterns.append(_make_pattern(Color(0.16, 0.48, 0.88, 0.94), Color(0.36, 0.66, 1.0, 0.96), Color(0.08, 0.32, 0.68, 0.96), Color(0.22, 0.56, 0.94, 0.94)))
	_material_patterns.append(_make_pattern(Color("95613a"), Color("b87b48"), Color("714328"), Color("a36a3e")))
	_material_patterns.append(_make_pattern(Color("a9eaff"), Color("e1f8ff"), Color("65badb"), Color("bcefff")))
	_material_patterns.append(_make_pattern(Color("ff6b2e"), Color("ffad3b"), Color("b83225"), Color("ff7b22")))
	_material_patterns.append(_make_pattern(Color("303746"), Color("566274"), Color("202735"), Color("414c5d")))
	_material_patterns.append(_make_pattern(Color("ffb52e"), Color("fff078"), Color("e64b20"), Color("ff8526")))
	_material_patterns.append(_make_pattern(Color("a9b7c7"), Color("d2dbe5"), Color("7d8b9a"), Color("b6c3d1")))

func _make_pattern(base: Color, light: Color, shadow: Color, accent: Color) -> PackedByteArray:
	var pattern := PackedByteArray()
	for color in [base, light, shadow, accent]:
		pattern.append(int(color.r * 255.0))
		pattern.append(int(color.g * 255.0))
		pattern.append(int(color.b * 255.0))
		pattern.append(int(color.a * 255.0))
	return pattern

func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.10)
	if not paused:
		var sim_interval: float = 1.0 / SIM_HZ
		_sim_accum = minf(_sim_accum + dt, sim_interval * 2.0)
		if _sim_accum >= sim_interval:
			_simulate_step()
			_sim_accum -= sim_interval
	else:
		_sim_accum = 0.0

	_render_accum += dt
	if _dirty and _render_accum >= 1.0 / RENDER_HZ:
		_render_accum = 0.0
		_render_world()

	_stats_accum += dt
	if _stats_accum >= 1.5:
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
		draw_arc(_blast_center, lerpf(8.0, 60.0, progress), 0.0, TAU, 24,
			Color(1.0, 0.72, 0.25, _blast_time / 0.22), 3.0)

func paint_screen(position: Vector2, material: int, radius: int) -> void:
	var cx: int = int(position.x / CELL_PIXELS)
	var cy: int = int(position.y / CELL_PIXELS)
	if cx <= 0 or cx >= GRID_W - 1 or cy < 1 or cy >= GRID_H - 1:
		return

	if material == BOMB:
		var bomb_index: int = cy * GRID_W + cx
		_cells[bomb_index] = BOMB
		_life[bomb_index] = 55
		_dirty = true
		queue_redraw()
		return

	var r: int = clampi(radius, 1, 8)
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

	for x in range(30, 66):
		var height: int = 12 - int(absf(float(x - 48)) * 0.55)
		var surface: int = GRID_H - 1 - height
		for y in range(surface, GRID_H - 1):
			_cells[y * GRID_W + x] = SOIL
		if x >= 39 and x <= 56:
			for y in range(surface - 2, surface):
				_cells[y * GRID_W + x] = SAND

	for y in range(GRID_H - 5, GRID_H - 1):
		for x in range(86, 110):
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
	var dir: int = -1 if _rng.randi_range(0, 1) == 0 else 1
	if _try_move(x, y, x + dir, y + 1, material):
		return
	_try_move(x, y, x - dir, y + 1, material)

func _step_liquid(x: int, y: int, material: int) -> void:
	if _try_move(x, y, x, y + 1, material):
		return
	var dir: int = -1 if _rng.randi_range(0, 1) == 0 else 1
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

	var dir: int = -1 if _rng.randi_range(0, 1) == 0 else 1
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
	_blast_center = Vector2(float(x * CELL_PIXELS) + 3.5, float(y * CELL_PIXELS) + 3.5)
	_blast_time = 0.22
	const RADIUS: int = 8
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
			if material == STONE and dist_sq > 22 and _rng.randf() < 0.78:
				continue
			if material == WOOD:
				_ignite_cell(index, 55)
			elif material == WATER:
				_cells[index] = SMOKE
				_life[index] = 25
				_updated[index] = 1
			elif material == EMPTY:
				if dist_sq < 16 and _rng.randf() < 0.30:
					_cells[index] = FIRE
					_life[index] = 22
					_updated[index] = 1
			elif dist_sq < 20 and _rng.randf() < 0.25:
				_ignite_cell(index, 30)
			else:
				_cells[index] = EMPTY
				_life[index] = 0
				_updated[index] = 1
	queue_redraw()

func _render_world() -> void:
	var texture_width: int = GRID_W * SPRITE_SCALE
	for y in range(GRID_H):
		for x in range(GRID_W):
			var pattern: PackedByteArray = _material_patterns[_cells[y * GRID_W + x]]
			var first_pixel: int = ((y * SPRITE_SCALE) * texture_width + x * SPRITE_SCALE) * 4
			for py in range(SPRITE_SCALE):
				for px in range(SPRITE_SCALE):
					var source: int = (py * SPRITE_SCALE + px) * 4
					var target: int = first_pixel + (py * texture_width + px) * 4
					_pixels[target] = pattern[source]
					_pixels[target + 1] = pattern[source + 1]
					_pixels[target + 2] = pattern[source + 2]
					_pixels[target + 3] = pattern[source + 3]
	_image.set_data(texture_width, GRID_H * SPRITE_SCALE, false, Image.FORMAT_RGBA8, _pixels)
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
