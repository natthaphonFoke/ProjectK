class_name Relief
extends RefCounted
## ความสูงของพื้นทั้งแผนที่ ละเอียด STEPS จุดต่อช่อง คิดจากระดับของแต่ละช่อง
## ที่ราบราบทั้งช่อง ขอบผาเป็นเส้นโค้งในช่องหน้าผา ทางลาดและบันไดเป็นทางตรง ภูเขาเป็นสันตะปุ่มตะป่ำ
## เนินเตี้ย (Soils.knolls) กับร่องลำธารเล็กซ้อนอยู่บนที่ราบ
## ของทุกอย่างในฉากได้ความสูงจาก Grid3D.to_world() ซึ่งอ่านจากที่นี่

## ต้องตรงกับ floor_at() ใน painted/grass.gdshader
const STEPS := 4
## ปรับที่ดินช่องหนึ่งแล้วพื้นรอบๆ เปลี่ยนไปไม่ไกลกว่านี้ (B-spline ถึงสองช่อง)
const REACH := 4
## หนึ่งชั้นสูงเท่านี้ ต้องตรงกับ tools/blender/rocks.py
const RISE := 2.3
## ขอบเกาะตัดลงทะเลภายในกี่จุด
const FALL_OFF := 2.6
## ขอบผาคือเส้นที่ค่าถ่วงของช่องสูงรอบจุดนั้น (B-spline) เท่ากับค่านี้ แกว่งไปมาระหว่างสองค่า
## ที่ 0.25 เส้นผ่านมุมของช่องสูงพอดี จึงโค้งได้โดยไม่กินที่ราบ
const BRINK := Vector2(0.15, 0.25)
## ลงถึงตีนผาเมื่อค่าลดลงอีกเท่านี้ ช่วงที่เป็นหน้าหิน และช่วงที่เป็นตลิ่งหญ้าลาดกว่า
const DROP := Vector2(0.075, 0.150)
## ตลิ่งหญ้ามนตั้งแต่ก่อนถึงขอบเท่านี้
const ROUND := 0.13
const PAD := 2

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
var _wobble := FastNoiseLite.new()
static var _banks: FastNoiseLite
## ความสูงก่อนมีเนินเตี้ยและลำธาร
var _bare := PackedFloat32Array()
var _soils: Soils
## ระดับของทุกช่อง มีขอบ PAD รอบแผนที่
var _levels := PackedInt32Array()
var _wide: int
## น้ำหนัก B-spline ของแต่ละเศษในหนึ่งช่อง
var _weights: Array[PackedFloat32Array] = []


func _init(town: Town, soils: Soils = null) -> void:
	_town = town
	_soils = soils
	_wobble.seed = 5
	_wobble.frequency = 0.17
	for i in STEPS:
		var t := float(i) / STEPS
		_weights.append(PackedFloat32Array([pow(1.0 - t, 3.0) / 6.0, (3.0 * t * t * t - 6.0 * t * t + 4.0) / 6.0, (-3.0 * t * t * t + 3.0 * t * t + 3.0 * t + 1.0) / 6.0, t * t * t / 6.0]))
	_size = town.world.size
	_across = _size.x * STEPS + 1
	_ridges.seed = 33
	_ridges.frequency = 0.16
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 3
	_wide = _size.x + PAD * 2
	_levels.resize(_wide * (_size.y + PAD * 2))
	_bare.resize(_across * (_size.y * STEPS + 1))
	_kinds.resize(_bare.size())
	_find_stairs()
	_shape(Rect2i(Vector2i.ZERO, _size))
	settle()


## ผู้เล่นปรับที่ดิน changed คือช่องที่เปลี่ยน redo คือช่องที่เนินเตี้ยหรือลำธารเปลี่ยนตามไปด้วย
func reshape(changed: Array[Vector2i], redo: Array[Vector2i]) -> void:
	_find_stairs()
	var area := Rect2i(changed[0], Vector2i.ONE)
	for cell in changed:
		area = area.merge(Rect2i(cell, Vector2i.ONE))
	_shape(area.grow(REACH).intersection(Rect2i(Vector2i.ZERO, _size)))
	var cells := redo.duplicate()
	for cell in Town.cells_in(area.grow(REACH)):
		if _town.world.in_bounds(cell):
			cells.append(cell)
	settle(cells)


## คืนช่องบันไดที่เพิ่งเพิ่มหรือหายไป พื้นตรงนั้นเปลี่ยนแล้ว
func refresh() -> Array[Vector2i]:
	var before := _stairs
	_find_stairs()
	var changed: Array[Vector2i] = []
	for cell in before.merged(_stairs):
		if before.has(cell) != _stairs.has(cell):
			changed.append(cell)
	if not changed.is_empty():
		_shape(Rect2i(Vector2i.ZERO, _size))
		settle()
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


## คิดความสูงของช่องใน area ใหม่ จุดบนขอบของ area เป็นของช่องข้างนอกด้วยจึงคงไว้
func _shape(area: Rect2i) -> void:
	var world := _town.world
	for y in range(-PAD, _size.y + PAD):
		for x in range(-PAD, _size.x + PAD):
			_levels[(y + PAD) * _wide + x + PAD] = world.level_at(Vector2i(x, y))
	var whole := Rect2i(Vector2i.ZERO, _size * STEPS + Vector2i.ONE)
	var spots := Rect2i(area.position * STEPS, area.size * STEPS + Vector2i.ONE)
	var inner := spots if spots == whole else spots.grow(-1)
	# ตัววางพื้นทุกตัวเขียนลง _heights จึงสลับให้เขียนลงพื้นเปล่าก่อน
	var kept := _heights
	_heights = _bare
	for y in range(spots.position.y, spots.end.y):
		for x in range(spots.position.x, spots.end.x):
			var index := y * _across + x
			if inner.has_point(Vector2i(x, y)):
				_heights[index] = 0.0
				_kinds[index] = 0
			else:
				_heights[index] /= RISE
	var cliffs: Array[Vector2i] = []
	var ramps: Array[Vector2i] = []
	var peaks: Array[Vector2i] = []
	for cell in Town.cells_in(area):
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
	for y in range(spots.position.y, spots.end.y):
		for x in range(spots.position.x, spots.end.x):
			_heights[y * _across + x] *= RISE
	_heights = kept


## วางเนินเตี้ยและร่องลำธารบนที่ราบ cells คือช่องที่เปลี่ยน ว่างคือทั้งแผนที่
func settle(cells: Array[Vector2i] = []) -> void:
	var whole := Rect2i(Vector2i.ZERO, _size * STEPS + Vector2i.ONE)
	var box := whole
	if not cells.is_empty():
		box = Rect2i(cells[0], Vector2i.ZERO)
		for cell in cells:
			box = box.expand(cell)
		box = Rect2i((box.position - Vector2i.ONE) * STEPS, (box.size + Vector2i.ONE * 3) * STEPS).intersection(whole)
	if box == whole:
		_heights = _bare.duplicate()
	else:
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				_heights[y * _across + x] = _bare[y * _across + x]
	if _soils:
		for knoll in _soils.knolls:
			if not knoll.is_levelled:
				_raise_knoll(knoll, box)
		for brook in _soils.brooks:
			_dig(brook, box)
	top = 0.0
	for height in _heights:
		top = maxf(top, height)
	var image := Image.create_from_data(_across, _size.y * STEPS + 1, false, Image.FORMAT_RF, _heights.to_byte_array())
	image.convert(Image.FORMAT_RH)
	if texture:
		texture.update(image)
	else:
		texture = ImageTexture.create_from_image(image)


## จุดของตารางใน within ที่อยู่ในระยะ reach ช่องจาก middle
func _near(middle: Vector2, reach: float, within: Rect2i) -> Rect2i:
	var from := Vector2i(((middle - Vector2.ONE * (reach - 0.5)) * STEPS).ceil())
	var to := Vector2i(((middle + Vector2.ONE * (reach + 0.5)) * STEPS).floor())
	return Rect2i(from, to - from + Vector2i.ONE).intersection(within)


func _raise_knoll(knoll: Soils.Knoll, within: Rect2i) -> void:
	var box := _near(knoll.middle, knoll.reach * 1.02, within)
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			_heights[y * _across + x] += knoll.rise_at(Vector2(x, y) / STEPS - Vector2(0.5, 0.5))


func _dig(brook: Soils.Brook, within: Rect2i) -> void:
	# ปากน้ำตกอยู่ในช่องหน้าผา ขอบดินตรงนั้นต้องเว้าลงด้วย ไม่งั้นขวางทางน้ำ
	var lip := 0.0
	if brook.fall >= 0:
		var before := (brook.points[0] + Vector2(0.5, 0.5)) * STEPS
		lip = _bare[roundi(before.y) * _across + roundi(before.x)]
	for i in brook.points.size():
		if brook.covered[i]:
			continue
		var point := brook.points[i]
		var deep := Soils.DEEP * brook.strength(i)
		var box := _near(point, Soils.BANK, within)
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var index := y * _across + x
				var is_lip := _kinds[index] == 0 and i <= brook.fall + 2
				if _kinds[index] == 1 or is_lip:
					var far := point.distance_to(Vector2(x, y) / STEPS - Vector2(0.5, 0.5))
					_heights[index] = minf(_heights[index], (lip if is_lip else _bare[index]) - deep * smoothstep(Soils.BANK, Soils.BANK * 0.35, far))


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


## ค่าถ่วงของช่องที่สูงถึง level รอบจุดของตาราง ตรงขอบตรงๆ คือ 0.5 ลดลงเมื่อห่างออกไป
func _pull(level: int, x: int, y: int) -> float:
	var at_x := x - STEPS / 2
	var at_y := y - STEPS / 2
	var cell_x := floori(float(at_x) / STEPS)
	var cell_y := floori(float(at_y) / STEPS)
	var across := _weights[at_x - cell_x * STEPS]
	var down := _weights[at_y - cell_y * STEPS]
	var sum := 0.0
	for j in 4:
		var row := clampi(cell_y - 1 + j, -PAD, _size.y + PAD - 1) + PAD
		for i in 4:
			if _levels[row * _wide + clampi(cell_x - 1 + i, -PAD, _size.x + PAD - 1) + PAD] >= level:
				sum += across[i] * down[j]
	return sum


## บวกคือบนขอบผา ลบคือพ้นขอบออกมา
func _over_brink(level: int, x: int, y: int) -> float:
	return _pull(level, x, y) - lerpf(BRINK.x, BRINK.y, clampf(0.5 + _wobble.get_noise_2d(x / float(STEPS) + level * 40.0, y / float(STEPS)) * 1.1, 0.0, 1.0))


## 1 ช่วงของขอบผาที่เป็นหน้าหิน 0 เป็นตลิ่งหญ้า point หน่วยเป็นช่อง
static func rockiness(point: Vector2) -> float:
	if _banks == null:
		_banks = FastNoiseLite.new()
		_banks.seed = 8
		_banks.frequency = 0.075
	return smoothstep(-0.13, -0.08, _banks.get_noise_2dv(point))


## ชันที่ขอบบน แล้วแผ่ลงเป็นพื้นเกือบราบที่ตีนผา
func _lay_cliff(cell: Vector2i) -> void:
	var low := _town.world.level_at(cell)
	for y in range(cell.y * STEPS, (cell.y + 1) * STEPS + 1):
		for x in range(cell.x * STEPS, (cell.x + 1) * STEPS + 1):
			var index := y * _across + x
			if _kinds[index] == 0:
				var rocky := rockiness(Vector2(x, y) / STEPS)
				_heights[index] = maxf(_heights[index], low + smoothstep(-lerpf(DROP.y, DROP.x, rocky), lerpf(ROUND, 0.01, rocky), _over_brink(low + 1, x, y)))


## เส้นขอบผาทุกเส้น จุดเป็นหน่วยช่อง ด้านต่ำอยู่ทางซ้ายมือของทิศเดิน (y, -x) ของทิศเดิน
## สองจุดติดกันห่างกันไม่เกินครึ่งช่อง
func brinks() -> Array[PackedVector2Array]:
	var world := _town.world
	var next: Dictionary[Vector2i, Vector2i] = {}
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _size)):
		if world.terrain_at(cell) == WorldMap.Terrain.CLIFF and not _stairs.has(cell):
			_trace(cell, world.level_at(cell) + 1, next)
	var lines: Array[PackedVector2Array] = []
	var ends: Dictionary[Vector2i, bool] = {}
	for from in next:
		ends[next[from]] = true
	# เส้นเปิดเริ่มจากปลาย เส้นที่เหลือเป็นวง
	var starts := next.keys().filter(func(from: Vector2i) -> bool: return not ends.has(from))
	starts.append_array(next.keys())
	for start: Vector2i in starts:
		var at := start
		var line := PackedVector2Array()
		while next.has(at):
			line.append(Vector2(at) / 256.0)
			var to := next[at]
			next.erase(at)
			at = to
		if not line.is_empty():
			line.append(Vector2(at) / 256.0)
			lines.append(line)
	return lines


## marching squares ในช่องเดียว
func _trace(cell: Vector2i, level: int, next: Dictionary[Vector2i, Vector2i]) -> void:
	const AROUND: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]
	var row := STEPS + 1
	var values := PackedFloat32Array()
	for y in row:
		for x in row:
			values.append(_over_brink(level, cell.x * STEPS + x, cell.y * STEPS + y))
	for y in STEPS:
		for x in STEPS:
			var leaving := Vector2i.MAX
			var first_in := Vector2i.MAX
			for i in 4:
				var a := Vector2i(x, y) + AROUND[i]
				var b := Vector2i(x, y) + AROUND[(i + 1) % 4]
				var here := values[a.y * row + a.x]
				var there := values[b.y * row + b.x]
				if (here >= 0.0) == (there >= 0.0):
					continue
				# คิดจากมุมที่เล็กกว่าเสมอ สองช่องที่ใช้ขอบร่วมกันจึงได้จุดเดียวกัน
				var is_swapped := b < a
				var part := there / (there - here) if is_swapped else here / (here - there)
				var from := b if is_swapped else a
				var to := a if is_swapped else b
				var spot := Vector2i((((Vector2(from).lerp(to, part)) / STEPS + Vector2(cell) - Vector2(0.5, 0.5)) * 256.0).round())
				if here >= 0.0:
					leaving = spot
				elif leaving != Vector2i.MAX:
					next[leaving] = spot
					leaving = Vector2i.MAX
				else:
					first_in = spot
			if leaving != Vector2i.MAX and first_in != Vector2i.MAX:
				next[leaving] = first_in
