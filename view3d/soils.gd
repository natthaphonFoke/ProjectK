class_name Soils
extends RefCounted
## ผืนดินหลายแบบของแผนที่: หาดทราย หย่อมดิน หญ้าสูงต่ำ เนินเตี้ยลาดนุ่ม และลำธารเล็กที่ก้าวข้ามได้
## คิดจากน้ำ ผา และป่ารอบช่อง เป็นภาพล้วน ไม่มีผลกับเกมและไม่อยู่ในไฟล์บันทึก เมืองเก่าจึงมีด้วย
## มีของมาสร้างบนเนินเตี้ยแล้วเนินนั้นถูกปรับให้ราบ ลำธารที่มีของมาทับลอดหายไปใต้ของนั้น

const PAD := GroundView.PAD
## หาดกว้างได้กี่ช่อง ริมบ่อเล็กถึงริมทะเล
const BEACH := Vector2(0.3, 3.4)
const EARTH_AT := 0.44
## เนินเตี้ย: ระยะระหว่างจุดที่ลอง รัศมี และความสูงต่อรัศมี
const KNOLL_GAP := 5
const KNOLL_SIZES := Vector2(2.0, 6.2)
const KNOLL_RISE := Vector2(0.30, 0.46)
## เนินทรายเล็กบนหาด และเนินดินที่หญ้าไม่ขึ้น
const DUNE_GAP := 3
const DUNE_SIZES := Vector2(1.1, 2.3)
const DUNE_RISE := 0.30
const BALD_CHANCE := 0.20
## กลางแผนที่ราบไว้ตั้งเมือง
const CLEARING := 6.0
## ร่องลำธาร: จากกลางร่องถึงตลิ่งกี่ช่อง และลึกเท่าไร
const BANK := 0.52
const DEEP := 0.34
const BROOK_FALLS := 4
const BROOK_SPRINGS := 4
const BROOKS_APART := 9.0
const SHORTEST := 4
const LONGEST := 34
## จุดของลำธารห่างกันกี่ช่อง
const BEAT := 0.25
const SHORTEST_RUN := 6
const DOTS := 5
## ปรับที่ดินแล้วคิดดินใหม่ห่างออกไปกี่ช่อง ต้องกว้างกว่าหาด
const REACH := 8


class Knoll:
	var middle: Vector2
	var radius: float
	var height: float
	var turn: float
	var squash: float
	var phase: float
	var is_levelled := false
	var is_bald := false
	var reach: float

	## point หน่วยเป็นช่อง
	func rise_at(point: Vector2) -> float:
		var off := (point - middle).rotated(turn)
		off.y *= squash
		var angle := off.angle()
		var far := off.length() / (radius * (1.0 + 0.10 * sin(angle * 2.0 + phase) + 0.07 * sin(angle * 3.0 + phase * 2.3)))
		return height * (1.0 - smoothstep(0.0, 1.0, far))


class Brook:
	## จากต้นน้ำถึงปลาย หน่วยเป็นช่อง
	var points := PackedVector2Array()
	var covered: Array[bool] = []
	## จุดที่ตกผา -1 คือไม่มีน้ำตก
	var fall := -1
	## ทิศที่น้ำตกออกไป
	var out := Vector2.ZERO

	## ต้นน้ำเพิ่งผุดจากดิน ร่องยังตื้นและแคบ
	func strength(i: int) -> float:
		return smoothstep(0.0, 7.0, i + 1)


var knolls: Array[Knoll] = []
var brooks: Array[Brook] = []
var texture: ImageTexture
var brook_texture: ImageTexture
var _town: Town
var _size: Vector2i
## ต่อช่อง 0 ถึง 1
var _sand := PackedFloat32Array()
var _earth := PackedFloat32Array()
var _tall := PackedFloat32Array()
## ระยะถึงน้ำที่ใกล้ที่สุด หน่วยเป็นช่อง
var _to_water := PackedFloat32Array()
var _to_cliff := PackedFloat32Array()
## จุดของลำธารที่ยังเห็นอยู่รอบแต่ละช่อง
var _wet_cells: Dictionary[Vector2i, PackedVector2Array] = {}
var _patches := FastNoiseLite.new()


func _init(town: Town) -> void:
	_town = town
	_size = town.world.size
	_patches.seed = 41
	_patches.frequency = 0.085
	_patches.fractal_octaves = 2
	_lay_all()


func _lay_all() -> void:
	var whole := Rect2i(Vector2i.ZERO, _size)
	for field: PackedFloat32Array in [_sand, _earth, _tall, _to_water, _to_cliff]:
		field.resize(_size.x * _size.y)
	_find_soils(whole)
	_find_brooks()
	_find_knolls()
	settle()
	_paint()


## ผู้เล่นปรับที่ดินตรง changed: คิดดินใหม่เฉพาะรอบๆ เนินและลำธารที่โดนหายไป ที่อื่นอยู่ที่เดิม คืนช่องที่ต้องวาดใหม่
func reshape(changed: Array[Vector2i]) -> Array[Vector2i]:
	var dirty: Dictionary[Vector2i, bool] = {}
	var area := Rect2i(changed[0], Vector2i.ONE)
	for cell in changed:
		area = area.merge(Rect2i(cell, Vector2i.ONE))
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)):
			dirty[near] = true
	area = area.grow(REACH).intersection(Rect2i(Vector2i.ZERO, _size))
	var is_near := func(point: Vector2, reach: float) -> bool: return changed.any(func(cell: Vector2i) -> bool: return point.distance_to(cell) < reach)
	for knoll: Knoll in knolls.duplicate():
		if is_near.call(knoll.middle, knoll.reach + 1.6):
			knolls.erase(knoll)
			for cell in Town.cells_in(Rect2i(Vector2i(knoll.middle.round()), Vector2i.ONE).grow(ceili(knoll.reach))):
				dirty[cell] = true
				if knoll.is_bald:
					area = area.expand(cell).intersection(Rect2i(Vector2i.ZERO, _size))
	var lost := false
	for brook: Brook in brooks.duplicate():
		if Array(brook.points).any(func(point: Vector2) -> bool: return is_near.call(point, 1.8)):
			brooks.erase(brook)
			lost = true
			for point in brook.points:
				dirty[Vector2i(point.round())] = true
	var before: Array[PackedFloat32Array] = [_sand.duplicate(), _earth.duplicate(), _tall.duplicate()]
	_find_soils(area)
	for knoll in knolls:
		if knoll.is_bald:
			_bare_top(knoll, area)
	for cell in Town.cells_in(area):
		var index := cell.y * _size.x + cell.x
		if absf(before[0][index] - _sand[index]) + absf(before[1][index] - _earth[index]) + absf(before[2][index] - _tall[index]) > 0.1:
			dirty[cell] = true
	for cell in settle():
		dirty[cell] = true
	if lost:
		_paint_brooks()
	_paint()
	var cells: Array[Vector2i] = []
	cells.assign(dirty.keys().filter(_town.world.in_bounds))
	return cells


func sand_at(cell: Vector2i) -> float:
	return _sand[cell.y * _size.x + cell.x]


func earth_at(cell: Vector2i) -> float:
	return _earth[cell.y * _size.x + cell.x]


## 0 หญ้าสั้นเกรียน 1 ทุ่งหญ้าสูง
func tall_at(cell: Vector2i) -> float:
	return _tall[cell.y * _size.x + cell.x]


func water_near(cell: Vector2i) -> float:
	return _to_water[cell.y * _size.x + cell.x]


func cliff_near(cell: Vector2i) -> float:
	return _to_cliff[cell.y * _size.x + cell.x]


## จุดนี้ (หน่วยเป็นช่อง) อยู่ห่างกลางลำธารที่ยังเห็นอยู่ไม่ถึง reach ช่องหรือไม่ reach ไม่เกิน 1
func is_by_brook(point: Vector2, reach: float) -> bool:
	for spot in _wet_cells.get(Vector2i(point.round()), PackedVector2Array()) as PackedVector2Array:
		if spot.distance_squared_to(point) < reach * reach:
			return true
	return false


## เมืองเปลี่ยน: ปรับเนินที่มีของมาสร้างให้ราบ และซ่อนลำธารที่ถูกทับ คืนช่องที่พื้นเปลี่ยนรูป
func settle() -> Array[Vector2i]:
	var built := _built_cells()
	var changed: Dictionary[Vector2i, bool] = {}
	for knoll in knolls:
		var box := Rect2i(Vector2i((knoll.middle - Vector2.ONE * knoll.reach).round()), Vector2i.ONE * ceili(knoll.reach * 2.0 + 1.0))
		var is_used := Town.cells_in(box).any(func(cell: Vector2i) -> bool: return built.has(cell) and knoll.rise_at(cell) > 0.02)
		if is_used != knoll.is_levelled:
			knoll.is_levelled = is_used
			for cell in Town.cells_in(box):
				if _town.world.in_bounds(cell):
					changed[cell] = true
	var was_covered := false
	for brook in brooks:
		var before := brook.covered.duplicate()
		_cover(brook, built)
		if before != brook.covered:
			was_covered = true
			for i in brook.points.size():
				changed[Vector2i(brook.points[i].round())] = true
	if was_covered or brook_texture == null:
		_paint_brooks()
	var cells: Array[Vector2i] = []
	cells.assign(changed.keys().filter(_town.world.in_bounds))
	return cells


## ช่องที่มีอาคาร ซอย หรือลาน
func _built_cells() -> Dictionary[Vector2i, bool]:
	var built: Dictionary[Vector2i, bool] = {}
	for building: Building in _town.buildings.values():
		for cell in building.cells():
			built[cell] = true
	if _town.quarter.plan:
		built.merge(_town.quarter.plan.lanes)
		built.merge(_town.quarter.plan.greens)
	for court in _town.courts().courts:
		for cell in court.cells:
			built[cell] = true
	for yard in _town.yards:
		built[yard.cell] = true
	for cell in _town.decor_cells():
		built[cell] = true
	return built


## ใต้ถนนน้ำลอดท่อ ท่อนสั้นๆ ที่เหลืออยู่ดูเหมือนแอ่งน้ำขังจึงซ่อนด้วย
func _cover(brook: Brook, built: Dictionary[Vector2i, bool]) -> void:
	var count := brook.points.size()
	brook.covered.resize(count)
	for i in count:
		var cell := Vector2i(brook.points[i].round())
		brook.covered[i] = built.has(cell) or _town.has_road(cell)
	var from := 0
	while from < count:
		var to := from
		while to < count and brook.covered[to] == brook.covered[from]:
			to += 1
		if not brook.covered[from] and to - from < SHORTEST_RUN:
			for i in range(from, to):
				brook.covered[i] = true
		from = to


# ===== ชนิดของดิน

func _find_soils(area: Rect2i) -> void:
	var world := _town.world
	_spread(_to_water, area, func(cell: Vector2i) -> bool: return world.is_water(cell) and world.level_at(cell) == 0, true)
	_spread(_to_cliff, area, func(cell: Vector2i) -> bool: return world.terrain_at(cell) in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.PEAK], false)
	var center := Vector2(_size - Vector2i.ONE) / 2.0
	for cell in Town.cells_in(area):
		var index := cell.y * _size.x + cell.x
		_sand[index] = 0.0
		_earth[index] = 0.0
		var terrain := world.terrain_at(cell)
		var far := _to_water[index]
		if world.level_at(cell) == 0 and far < BEACH.y + 1.0 and terrain in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST]:
			# น้ำกว้างหาดกว้าง บางช่วงของฝั่งเป็นหญ้าถึงน้ำ
			var open := _openness(cell)
			# เกาะเล็กเป็นตลิ่งหญ้า หาดกว้างมีแต่ริมแผ่นดินใหญ่
			open = maxf(open, _smallness(cell))
			var width := lerpf(BEACH.x, BEACH.y, smoothstep(0.10, 0.42, open) * smoothstep(0.62, 0.46, open)) * smoothstep(-0.22, 0.30, _patches.get_noise_2d(cell.x * 0.8 + 200.0, cell.y * 0.8))
			_sand[index] = smoothstep(width + 0.7, width - 0.5, far) if width > 0.35 else 0.0
			if terrain == WorldMap.Terrain.FOREST:
				_sand[index] *= 0.5
		if terrain == WorldMap.Terrain.GRASS or terrain == WorldMap.Terrain.SLOPE or terrain == WorldMap.Terrain.CLIFF:
			var bare := _patches.get_noise_2d(cell.x * 1.5 + 70.0, cell.y * 1.5 + 30.0)
			_earth[index] = smoothstep(EARTH_AT - 0.06, EARTH_AT + 0.10, bare) * smoothstep(3.5, 6.0, Vector2(cell).distance_to(center))
			# ตีนผามีดินกับเศษหิน
			if terrain == WorldMap.Terrain.CLIFF and Relief.rockiness(cell) < 0.8:
				_earth[index] = 0.0
			else:
				_earth[index] = maxf(_earth[index], smoothstep(1.9, 0.8, _to_cliff[index]) * smoothstep(-0.10, 0.20, bare) * 0.7)
			# เกาะเล็กเป็นหญ้าเต็มเกาะ เห็นทรายแค่ริมน้ำ
			if _earth[index] > 0.0 and _to_water[index] < 6.0:
				_earth[index] *= 1.0 - _smallness(cell) / 0.7
			_earth[index] *= 1.0 - _sand[index]
		var grow := 0.46 + _patches.get_noise_2d(cell.x * 1.1 + 300.0, cell.y * 1.1) * 1.25
		# ริมน้ำที่ไม่ใช่หาดหญ้าขึ้นรก ใกล้ศาลากลางสั้น
		grow += smoothstep(3.0, 1.0, far) * 0.30 * (1.0 - _sand[index])
		grow = lerpf(0.30, grow, smoothstep(2.0, 6.0, Vector2(cell).distance_to(center)))
		_tall[index] = clampf(grow, 0.0, 1.0) * (1.0 - _sand[index] * 0.7)


## ใส่ระยะถึงช่องที่ is_source ใกล้ที่สุดลงใน far เฉพาะใน area from_edge ให้ขอบแผนที่เป็นชายทะเล
func _spread(far: PackedFloat32Array, area: Rect2i, is_source: Callable, from_edge: bool) -> void:
	const DIAGONAL := 1.414
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			var edge := mini(mini(x, y), mini(_size.x - 1 - x, _size.y - 1 - y)) + 2.6
			far[y * _size.x + x] = 0.0 if is_source.call(Vector2i(x, y)) else edge if from_edge else 99.0
	for way: int in [1, -1]:
		for j in area.size.y:
			var y := area.position.y + j if way == 1 else area.end.y - 1 - j
			for i in area.size.x:
				var x := area.position.x + i if way == 1 else area.end.x - 1 - i
				var index := y * _size.x + x
				var best := far[index]
				if x - way >= 0 and x - way < _size.x:
					best = minf(best, far[index - way] + 1.0)
				if y - way >= 0 and y - way < _size.y:
					best = minf(best, far[index - way * _size.x] + 1.0)
					if x - 1 >= 0:
						best = minf(best, far[index - way * _size.x - 1] + DIAGONAL)
					if x + 1 < _size.x:
						best = minf(best, far[index - way * _size.x + 1] + DIAGONAL)
				far[index] = best


## 0 ลำธารแคบ 1 ทะเลหรือทะเลสาบใหญ่ รอบช่องนี้
func _openness(cell: Vector2i) -> float:
	var wet := 0
	for step: Vector2i in Town.cells_in(Rect2i(-2, -2, 5, 5)):
		var near := cell + step * 2
		wet += int(not _town.world.in_bounds(near) or _town.world.is_water(near))
	return wet / 25.0


## เกาะที่น้ำล้อมใกล้ทุกด้านได้ค่ามาก ไม่มีหาดกว้าง 0 คือแผ่นดินใหญ่
func _smallness(cell: Vector2i) -> float:
	var wet := 0
	for step: Vector2i in [Vector2i(9, 0), Vector2i(-9, 0), Vector2i(0, 9), Vector2i(0, -9), Vector2i(6, 6), Vector2i(-6, 6), Vector2i(6, -6), Vector2i(-6, -6)]:
		var near := cell + step
		wet += int(not _town.world.in_bounds(near) or _town.world.is_water(near))
	return smoothstep(3.5, 5.5, wet) * 0.7


func _paint() -> void:
	var size := _size + Vector2i(PAD, PAD) * 2
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y) - Vector2i(PAD, PAD)
			if _town.world.in_bounds(cell):
				image.set_pixel(x, y, Color(sand_at(cell), earth_at(cell), tall_at(cell), clampf(water_near(cell) / 3.0, 0.0, 1.0)))
			else:
				# ชายฝั่งนอกแผนที่ต่อจากหาดข้างใน
				var inside := cell.clamp(Vector2i.ZERO, _size - Vector2i.ONE)
				var beach := smoothstep(-0.30, 0.10, _patches.get_noise_2d(cell.x * 0.8 + 200.0, cell.y * 0.8))
				image.set_pixel(x, y, Color(maxf(beach, sand_at(inside)), 0.0, 0.5))
	if texture and texture.get_size() == Vector2(size):
		texture.update(image)
	else:
		texture = ImageTexture.create_from_image(image)


# ===== เนินเตี้ย

func _find_knolls() -> void:
	knolls.clear()
	var world := _town.world
	var center := Vector2(_size - Vector2i.ONE) / 2.0
	var rng := RandomNumberGenerator.new()
	# ที่ว่างรอบช่อง จนถึงน้ำ ผา ขอบแผนที่ หรือที่ต่างระดับ
	var room := PackedFloat32Array()
	room.resize(_size.x * _size.y)
	_spread(room, Rect2i(Vector2i.ZERO, _size), func(cell: Vector2i) -> bool: return not world.is_plain(cell) or cell.x == 0 or cell.y == 0 or cell.x == _size.x - 1 or cell.y == _size.y - 1, false)
	for y in range(KNOLL_GAP / 2, _size.y, KNOLL_GAP):
		for x in range(KNOLL_GAP / 2, _size.x, KNOLL_GAP):
			rng.seed = hash(Vector2i(x, y)) + 17
			var middle := Vector2(x, y) + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8))
			var cell := Vector2i(middle.round())
			if not world.in_bounds(cell):
				continue
			var knoll := Knoll.new()
			knoll.middle = middle
			knoll.squash = rng.randf_range(1.0, 1.45)
			knoll.turn = rng.randf() * TAU
			knoll.phase = rng.randf() * TAU
			var wish := lerpf(KNOLL_SIZES.x, KNOLL_SIZES.y, pow(rng.randf(), 0.7))
			knoll.radius = minf(wish, minf((room[cell.y * _size.x + cell.x] - 0.8) / 1.17, (middle.distance_to(center) - CLEARING) / 1.17))
			knoll.radius = minf(knoll.radius, (_to_brook(middle) - BANK) / 1.17)
			knoll.height = knoll.radius * rng.randf_range(KNOLL_RISE.x, KNOLL_RISE.y)
			knoll.reach = knoll.radius * 1.17
			if knoll.radius >= KNOLL_SIZES.x:
				knolls.append(knoll)
				if rng.randf() < BALD_CHANCE:
					knoll.is_bald = true
					_bare_top(knoll, Rect2i(Vector2i.ZERO, _size))
	for y in range(1, _size.y, DUNE_GAP):
		for x in range(1, _size.x, DUNE_GAP):
			rng.seed = hash(Vector2i(x, y)) + 29
			var middle := Vector2(x, y) + Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0))
			var cell := Vector2i(middle.round())
			if not world.in_bounds(cell) or sand_at(cell) < 0.55 or middle.distance_to(center) < CLEARING:
				continue
			var dune := Knoll.new()
			dune.middle = middle
			dune.radius = minf(rng.randf_range(DUNE_SIZES.x, DUNE_SIZES.y), minf(room[cell.y * _size.x + cell.x] - 0.3, _to_brook(middle) - BANK) / 1.17)
			dune.height = dune.radius * DUNE_RISE
			dune.reach = dune.radius * 1.17
			dune.squash = rng.randf_range(1.1, 1.6)
			dune.turn = rng.randf() * TAU
			dune.phase = rng.randf() * TAU
			if dune.radius >= DUNE_SIZES.x:
				knolls.append(dune)


## ห่างจากลำธารที่ใกล้ที่สุดกี่ช่อง นับแม้ท่อนที่ถูกทับอยู่
func _to_brook(point: Vector2) -> float:
	var best := INF
	for brook in brooks:
		for spot in brook.points:
			best = minf(best, spot.distance_squared_to(point))
	return sqrt(best)


## ยอดเนินเป็นดินเปลือย
func _bare_top(knoll: Knoll, area: Rect2i) -> void:
	for cell in Town.cells_in(Rect2i(Vector2i(knoll.middle.round()), Vector2i.ONE).grow(ceili(knoll.reach))):
		if area.has_point(cell):
			var index := cell.y * _size.x + cell.x
			_earth[index] = maxf(_earth[index], smoothstep(0.25, 0.55, knoll.rise_at(cell) / knoll.height))
			_tall[index] *= 1.0 - _earth[index] * 0.6


# ===== ลำธาร

func _find_brooks() -> void:
	brooks.clear()
	var world := _town.world
	var center := Vector2(_size - Vector2i.ONE) / 2.0
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, _size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	grid.update()
	for cell in Town.cells_in(grid.region):
		var is_wet := world.is_water(cell)
		if not is_wet and (world.terrain_at(cell) not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] or Vector2(cell).distance_to(center) < CLEARING):
			grid.set_point_solid(cell)
		# อ้อมไปตามที่ต่ำ จึงคดเคี้ยว
		grid.set_point_weight_scale(cell, 1.0 + absf(_patches.get_noise_2d(cell.x * 2.6 + 500.0, cell.y * 2.6)) * 14.0)
	var starts: Array[Array] = []
	for cell in Town.cells_in(grid.region):
		if world.terrain_at(cell) == WorldMap.Terrain.CLIFF:
			var up := world.uphill(cell)
			if up != Vector2i.ZERO and world.is_plain(cell + up * 2) and world.level_at(cell + up * 2) == world.level_at(cell) + 1 and not grid.is_point_solid(cell - up) \
					and [Vector2i(up.y, up.x), -Vector2i(up.y, up.x)].all(func(side: Vector2i) -> bool: return world.terrain_at(cell + side) == WorldMap.Terrain.CLIFF):
				starts.append([cell - up, up, hash(cell) % 1000])
		elif not grid.is_point_solid(cell) and not world.is_water(cell) and _to_water[cell.y * _size.x + cell.x] > SHORTEST + 1 \
				and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return world.terrain_at(cell + step) == WorldMap.Terrain.ROCK and world.in_bounds(cell + step)):
			starts.append([cell, Vector2i.ZERO, hash(cell) % 1000])
	# น้ำตกก่อน แล้วค่อยตาน้ำข้างโขดหิน
	starts.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2] if (a[1] == Vector2i.ZERO) == (b[1] == Vector2i.ZERO) else b[1] == Vector2i.ZERO)
	var made: Array[Vector2i] = []
	var falls := 0
	var springs := 0
	var tries := 0
	for start in starts:
		var is_fall: bool = start[1] != Vector2i.ZERO
		if (falls >= BROOK_FALLS if is_fall else springs >= BROOK_SPRINGS) or tries > 60:
			continue
		var from: Vector2i = start[0]
		if made.any(func(other: Vector2i) -> bool: return Vector2(other - from).length() < BROOKS_APART):
			continue
		tries += 1
		var way := _way_to_water(grid, from)
		if way.size() < SHORTEST or way.size() > LONGEST:
			continue
		made.append(from)
		_add_brook(way, start[1])
		if is_fall:
			falls += 1
		else:
			springs += 1
		# ลำธารอื่นไม่ไหลทับ
		for cell in way:
			if not world.is_water(cell):
				grid.set_point_solid(cell)


## ถึงน้ำที่ใกล้ที่สุดในระดับเดียวกัน ช่องสุดท้ายเป็นน้ำ
func _way_to_water(grid: AStarGrid2D, from: Vector2i) -> Array[Vector2i]:
	var world := _town.world
	var goals: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(from, Vector2i.ONE).grow(20)):
		if world.is_water(cell) and world.level_at(cell) == world.level_at(from) and not world.is_fall(cell):
			goals.append(cell)
	goals.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - from).length_squared() < (b - from).length_squared() if (a - from).length_squared() != (b - from).length_squared() else a < b)
	for goal in goals.slice(0, 3):
		var way := grid.get_id_path(from, goal)
		if way.is_empty() or way.any(func(cell: Vector2i) -> bool: return world.level_at(cell) != world.level_at(from)):
			continue
		var wet := 0
		while not world.is_water(way[wet]):
			wet += 1
		return way.slice(0, wet + 1)
	return []


func _add_brook(way: Array[Vector2i], up: Vector2i) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(way[0])
	var line := PackedVector2Array()
	var foot := Vector2.ZERO
	if up != Vector2i.ZERO:
		# บนเนินมีลำธารสั้นๆ จากตาน้ำมาถึงปากผา
		var side := Vector2(up.y, up.x)
		var back := Vector2(way[0] + up)
		var length := 1
		while length < 5 and _is_dry(way[0] + up * (length + 2), _town.world.level_at(way[0]) + 1):
			length += 1
		var bend := rng.randf_range(-0.7, 0.7)
		for i in range(length, 0, -1):
			line.append(back + Vector2(up) * i + side * bend * (sin(i * 1.4) if i > 1 else 0.0) * 0.7)
		# ตกที่ปากผาด้านบน แล้วไหลในร่องที่เว้าเข้าไปในไหล่ผา
		foot = back + Vector2(up) * 0.26
	for i in way.size():
		var wander := Vector2(rng.randf_range(-0.28, 0.28), rng.randf_range(-0.28, 0.28)) if i > 0 and i < way.size() - 1 else Vector2.ZERO
		line.append(Vector2(way[i]) + wander)
	for i in 3:
		line = _soften(line)
	var brook := Brook.new()
	brook.points = even(line)
	if up != Vector2i.ZERO:
		brook.out = -Vector2(up)
		var best := INF
		for i in brook.points.size():
			if brook.points[i].distance_to(foot) < best:
				best = brook.points[i].distance_to(foot)
				brook.fall = i
	brooks.append(brook)


func _is_dry(cell: Vector2i, level: int) -> bool:
	return _town.world.is_plain(cell) and _town.world.level_at(cell) == level and _town.world.terrain_at(cell) != WorldMap.Terrain.ROCK


## ตัดมุมให้โค้ง ปลายสองข้างอยู่ที่เดิม
static func _soften(line: PackedVector2Array) -> PackedVector2Array:
	var smooth := PackedVector2Array([line[0]])
	for i in line.size() - 1:
		smooth.append(line[i].lerp(line[i + 1], 0.25))
		smooth.append(line[i].lerp(line[i + 1], 0.75))
	smooth.append(line[-1])
	return smooth


## จุดที่ห่างกันเท่าๆ กันไปตามเส้น
static func even(line: PackedVector2Array, beat := BEAT) -> PackedVector2Array:
	var points := PackedVector2Array([line[0]])
	var left := beat
	for i in line.size() - 1:
		var from := line[i]
		var gap := from.distance_to(line[i + 1])
		while gap >= left:
			from = from.move_toward(line[i + 1], left)
			gap -= left
			points.append(from)
			left = beat
		left -= gap
	return points


## 1 กลางลำธาร ลดเป็น 0 เมื่อห่างหนึ่งช่อง
func _paint_brooks() -> void:
	var size := (_size + Vector2i(PAD, PAD) * 2) * DOTS
	var dots := PackedByteArray()
	dots.resize(size.x * size.y)
	_wet_cells.clear()
	for brook in brooks:
		for i in brook.points.size():
			if brook.covered[i]:
				continue
			for cell in Neighborhoods.around(Vector2i(brook.points[i].round())):
				var near: PackedVector2Array = _wet_cells.get(cell, PackedVector2Array())
				near.append(brook.points[i])
				_wet_cells[cell] = near
			var at := (brook.points[i] + Vector2.ONE * (0.5 + PAD)) * DOTS - Vector2.ONE * 0.5
			var first := Vector2i((at - Vector2.ONE * DOTS).ceil())
			for y in range(first.y, first.y + DOTS * 2):
				for x in range(first.x, first.x + DOTS * 2):
					var value := int(255.0 * brook.strength(i) * (1.0 - at.distance_to(Vector2(x, y)) / DOTS))
					if value > dots[y * size.x + x]:
						dots[y * size.x + x] = value
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, dots)
	if brook_texture:
		brook_texture.update(image)
	else:
		brook_texture = ImageTexture.create_from_image(image)
