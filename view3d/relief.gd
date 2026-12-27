class_name Relief
extends RefCounted
## ความสูงของพื้นทั้งแผนที่ ละเอียด STEPS จุดต่อช่อง คิดจากระดับของแต่ละช่อง
## ที่ราบราบทั้งช่อง หน้าผาชันชิดด้านบน ทางลาดและบันไดเป็นทางตรง ภูเขาเป็นสันตะปุ่มตะป่ำ
## ของทุกอย่างในฉากได้ความสูงจาก Grid3D.to_world() ซึ่งอ่านจากที่นี่

const STEPS := 3
## หนึ่งชั้นสูงเท่านี้ ต้องตรงกับ tools/blender/cliffs.py
const RISE := 2.3
const FAR := 2.0 * STEPS
## ขอบเกาะตัดลงทะเลภายในกี่จุด
const FALL_OFF := 2.0

var top := 0.0
var texture: ImageTexture
var _town: Town
var _size: Vector2i
var _across: int
var _heights := PackedFloat32Array()
## 0 ยังไม่รู้ 1 ที่ราบหรือน้ำ 2 ทางลาด
var _kinds := PackedByteArray()
var _stairs: Dictionary[Vector2i, bool] = {}
var _ridges := FastNoiseLite.new()


func _init(town: Town) -> void:
	_town = town
	_size = town.world.size
	_across = _size.x * STEPS + 1
	_ridges.seed = 33
	_ridges.frequency = 0.16
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 3
	_find_stairs()
	_shape()


## ผู้เล่นปรับที่ดิน
func reshape() -> void:
	_find_stairs()
	_shape()


## คืนช่องบันไดที่เพิ่งเพิ่มหรือหายไป พื้นตรงนั้นเปลี่ยนแล้ว
func refresh() -> Array[Vector2i]:
	var before := _stairs
	_find_stairs()
	var changed: Array[Vector2i] = []
	for cell in before.merged(_stairs):
		if before.has(cell) != _stairs.has(cell):
			changed.append(cell)
	if not changed.is_empty():
		_shape()
	return changed


## point หน่วยเป็นช่อง นอกแผนที่ค่อยๆ ลงเป็น 0
func height_at(point: Vector2) -> float:
	var at := (point + Vector2(0.5, 0.5)) * STEPS
	var corner := at.floor()
	var part := at - corner
	var x := int(corner.x)
	var y := int(corner.y)
	return lerpf(lerpf(vertex(x, y), vertex(x + 1, y), part.x), lerpf(vertex(x, y + 1), vertex(x + 1, y + 1), part.x), part.y)


## จุดที่ x y ของตาราง จุด 0 คือขอบแผนที่
func vertex(x: int, y: int) -> float:
	var inside_x := clampi(x, 0, _across - 1)
	var inside_y := clampi(y, 0, _heights.size() / _across - 1)
	var height := _heights[inside_y * _across + inside_x]
	var out := maxi(absi(x - inside_x), absi(y - inside_y))
	return height if out == 0 else height * maxf(0.0, 1.0 - out / FALL_OFF)


func is_flat(rect: Rect2i) -> bool:
	for y in range(rect.position.y * STEPS - 2, rect.end.y * STEPS + 3):
		for x in range(rect.position.x * STEPS - 2, rect.end.x * STEPS + 3):
			if vertex(x, y) != 0.0:
				return false
	return true


func _find_stairs() -> void:
	_stairs = {}
	for cell in _town.road_cells():
		if _town.is_stairs(cell):
			_stairs[cell] = true


func _shape() -> void:
	var world := _town.world
	var down := _size.y * STEPS + 1
	_heights = PackedFloat32Array()
	_heights.resize(_across * down)
	_kinds = PackedByteArray()
	_kinds.resize(_across * down)
	var cliffs: Array[Vector2i] = []
	var ramps: Array[Vector2i] = []
	var peaks: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _size)):
		match world.terrain_at(cell):
			WorldMap.Terrain.CLIFF when _stairs.has(cell):
				ramps.append(cell)
			WorldMap.Terrain.CLIFF:
				cliffs.append(cell)
			WorldMap.Terrain.SLOPE:
				ramps.append(cell)
			WorldMap.Terrain.PEAK:
				peaks.append(cell)
			_:
				_lay_flat(cell, world.level_at(cell))
	for cell in ramps:
		_lay_ramp(cell)
	for cell in peaks:
		_raise_peak(cell)
	for cell in cliffs:
		_lay_cliff(cell)
	top = 0.0
	for i in _heights.size():
		_heights[i] *= RISE
		top = maxf(top, _heights[i])
	var image := Image.create_from_data(_across, down, false, Image.FORMAT_RF, _heights.to_byte_array())
	image.convert(Image.FORMAT_RH)
	if texture:
		texture.update(image)
	else:
		texture = ImageTexture.create_from_image(image)


## ช่องที่ระดับต่างกันมาชนกันตรงๆ มีแต่ที่น้ำตก ขอบนั้นเป็นของช่องบน
func _lay_flat(cell: Vector2i, level: int) -> void:
	for y in STEPS + 1:
		for x in STEPS + 1:
			var index := (cell.y * STEPS + y) * _across + cell.x * STEPS + x
			_heights[index] = maxf(_heights[index], level) if _kinds[index] == 1 else float(level)
			_kinds[index] = 1


func _lay_ramp(cell: Vector2i) -> void:
	var world := _town.world
	var up := world.uphill(cell)
	var low := world.level_at(cell)
	# ทางลาดยาวสองช่อง บันไดช่องเดียว
	var from := 0.0
	var gain := 1.0
	if world.terrain_at(cell) == WorldMap.Terrain.SLOPE:
		gain = 0.5
		from = 0.5 if world.level_at(cell + up) > low else 0.0
	for y in STEPS + 1:
		for x in STEPS + 1:
			var index := (cell.y * STEPS + y) * _across + cell.x * STEPS + x
			if _kinds[index] == 1:
				continue
			var along := (Vector2(x, y) / STEPS - Vector2(0.5, 0.5)).dot(up) + 0.5
			_heights[index] = low + from + gain * along
			_kinds[index] = 2


func _raise_peak(cell: Vector2i) -> void:
	var world := _town.world
	for y in STEPS + 1:
		for x in STEPS + 1:
			var index := (cell.y * STEPS + y) * _across + cell.x * STEPS + x
			if _kinds[index] != 0:
				continue
			var at := Vector2(cell) + Vector2(x, y) / STEPS - Vector2(0.5, 0.5)
			var corner := Vector2i(at.floor())
			var part := at - Vector2(corner)
			var height := lerpf(
				lerpf(world.level_at(corner), world.level_at(corner + Vector2i.RIGHT), part.x),
				lerpf(world.level_at(corner + Vector2i.DOWN), world.level_at(corner + Vector2i.ONE), part.x), part.y)
			# สันเขาชัดขึ้นเมื่อสูงขึ้น
			height += _ridges.get_noise_2dv(at) * clampf((height - 2.4) * 0.34, 0.0, 1.9) + 0.2
			_heights[index] = height
			_kinds[index] = 3


## ชันชิดขอบบน แล้วแผ่ลงเป็นพื้นเกือบราบที่ตีนผา
func _lay_cliff(cell: Vector2i) -> void:
	var low := _town.world.level_at(cell)
	for y in STEPS + 1:
		for x in STEPS + 1:
			var index := (cell.y * STEPS + y) * _across + cell.x * STEPS + x
			if _kinds[index] != 0:
				continue
			var to_low := FAR
			var to_high := FAR
			for dy in range(-STEPS, STEPS + 1):
				for dx in range(-STEPS, STEPS + 1):
					var near := Vector2i(cell.x * STEPS + x + dx, cell.y * STEPS + y + dy)
					if near.x < 0 or near.y < 0 or near.x >= _across or near.y * _across >= _heights.size():
						continue
					var other := near.y * _across + near.x
					if _kinds[other] == 1:
						var gap := Vector2(dx, dy).length()
						if _heights[other] > low:
							to_high = minf(to_high, gap)
						else:
							to_low = minf(to_low, gap)
			_heights[index] = low + smoothstep(0.60, 1.0, to_low / (to_low + to_high))
			_kinds[index] = 0
