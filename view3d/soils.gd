class_name Soils
extends RefCounted
## ผืนดินหลายแบบของแผนที่: หาดทราย หญ้าสูงต่ำ เนินเตี้ยลาดนุ่ม และลำธารเล็กที่ก้าวข้ามได้
## คิดจากน้ำ ผา และป่ารอบช่อง เป็นภาพล้วน ไม่มีผลกับเกมและไม่อยู่ในไฟล์บันทึก เมืองเก่าจึงมีด้วย
## มีของมาสร้างบนเนินเตี้ยแล้วเนินนั้นถูกปรับให้ราบ ลำธารที่มีของมาทับลอดหายไปใต้ของนั้น

const PAD := GroundView.PAD
## หาดกว้างได้กี่ช่อง ริมบ่อเล็กถึงริมทะเล
const BEACH := Vector2(0.3, 1.1)
## เนินเตี้ย: ระยะระหว่างจุดที่ลอง รัศมี และความสูงต่อรัศมี
const KNOLL_GAP := 5
const KNOLL_SIZES := Vector2(2.0, 6.2)
const KNOLL_RISE := Vector2(0.30, 0.46)
## เนินทรายเล็กบนหาด 
const DUNE_GAP := 3
const DUNE_SIZES := Vector2(1.1, 2.3)
const DUNE_RISE := 0.30
## กลางแผนที่ราบไว้ตั้งเมือง
const CLEARING := Brooks.CLEARING
## ร่องลำธาร: จากกลางร่องถึงตลิ่งกี่ช่อง และลึกเท่าไร
const BANK := 0.52
const DEEP := 0.34
const DOTS := 5
## ปรับที่ดินแล้วคิดดินใหม่ห่างออกไปกี่ช่อง ต้องกว้างกว่าหาด
const REACH := 8
## ไม่มีน้ำเปลี่ยน เหลือแค่ระยะที่หน้าผามีผลกับดิน
const DRY_REACH := 4
## ขอบระหว่างโซนค่อยๆ เปลี่ยนในกี่ช่อง และหาดทรายกับความสูงของหญ้าต่างไปในแต่ละโซนแค่ไหน
const ZONE_BLUR := 3
const ZONE_SAND: Dictionary[int, float] = {Biomes.Kind.WETLAND: 0.30, Biomes.Kind.PLAIN: 1.0, Biomes.Kind.FOREST: 0.6, Biomes.Kind.PLATEAU: 0.8, Biomes.Kind.SNOW: 0.0}
const ZONE_TALL: Dictionary[int, float] = {Biomes.Kind.WETLAND: 0.28, Biomes.Kind.PLAIN: 0.0, Biomes.Kind.FOREST: 0.10, Biomes.Kind.PLATEAU: -0.12, Biomes.Kind.SNOW: -0.30}


class Knoll:
	var middle: Vector2
	var radius: float
	var height: float
	var turn: float
	var squash: float
	var phase: float
	var is_levelled := false
	var reach: float

	## point หน่วยเป็นช่อง
	func rise_at(point: Vector2) -> float:
		var off := (point - middle).rotated(turn)
		off.y *= squash
		var angle := off.angle()
		var far := off.length() / (radius * (1.0 + 0.10 * sin(angle * 2.0 + phase) + 0.07 * sin(angle * 3.0 + phase * 2.3)))
		return height * (1.0 - smoothstep(0.0, 1.0, far))


var knolls: Array[Knoll] = []
## ลำธารเป็นของจริงใน sim/brooks.gd ที่นี่แค่วาด
var brooks: Array[Brooks.Brook]:
	get:
		return _town.brooks.all
## สายที่วาดไว้ล่าสุด และท่อนที่ถูกทับตอนนั้น
var _drawn: Dictionary[Brooks.Brook, Array] = {}
var texture: ImageTexture
var brook_texture: ImageTexture
var _town: Town
var _size: Vector2i
## ต่อช่อง 0 ถึง 1
var _sand := PackedFloat32Array()
var _tall := PackedFloat32Array()
## ระยะถึงน้ำที่ใกล้ที่สุด หน่วยเป็นช่อง
var _to_water := PackedFloat32Array()
var _to_cliff := PackedFloat32Array()
## จุดของลำธารที่ยังเห็นอยู่รอบแต่ละช่อง
var _wet_cells: Dictionary[Vector2i, PackedVector2Array] = {}
var _brook_dots := PackedByteArray()
## ช่องที่มีของสร้างอยู่ตอน settle() ครั้งก่อน
var _built: Dictionary[Vector2i, bool] = {}
var _patches := FastNoiseLite.new()
var _zones := PackedFloat32Array()


func _init(town: Town) -> void:
	_town = town
	_size = town.world.size
	_patches.seed = 41
	_patches.frequency = 0.085
	_patches.fractal_octaves = 2
	_lay_all()


func _lay_all() -> void:
	var whole := Rect2i(Vector2i.ZERO, _size)
	for field: PackedFloat32Array in [_sand, _tall, _to_water, _to_cliff]:
		field.resize(_size.x * _size.y)
	_find_soils(whole)
	_find_knolls()
	_built = {}
	settle()
	_paint()


## ผู้เล่นปรับที่ดินตรง changed: คิดดินใหม่เฉพาะรอบๆ เนินและลำธารที่โดนหายไป ที่อื่นอยู่ที่เดิม คืนช่องที่ต้องวาดใหม่
func reshape(changed: Array[Vector2i], is_wet := true) -> Array[Vector2i]:
	var dirty: Dictionary[Vector2i, bool] = {}
	var area := Rect2i(changed[0], Vector2i.ONE)
	for cell in changed:
		area = area.merge(Rect2i(cell, Vector2i.ONE))
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)):
			dirty[near] = true
	area = area.grow(REACH if is_wet else DRY_REACH).intersection(Rect2i(Vector2i.ZERO, _size))
	var is_near := func(point: Vector2, reach: float) -> bool: return changed.any(func(cell: Vector2i) -> bool: return point.distance_to(cell) < reach)
	for knoll: Knoll in knolls.duplicate():
		if is_near.call(knoll.middle, knoll.reach + 1.6):
			knolls.erase(knoll)
			for cell in Town.cells_in(Rect2i(Vector2i(knoll.middle.round()), Vector2i.ONE).grow(ceili(knoll.reach))):
				dirty[cell] = true
	var lost := false
	for brook: Brooks.Brook in _drawn.keys():
		if brook not in brooks:
			_drawn.erase(brook)
			lost = true
			for point in brook.points:
				dirty[Vector2i(point.round())] = true
	var before: Array[PackedFloat32Array] = [_sand.duplicate(), _tall.duplicate()]
	_find_soils(area)
	for cell in Town.cells_in(area):
		var index := cell.y * _size.x + cell.x
		if absf(before[0][index] - _sand[index]) + absf(before[1][index] - _tall[index]) > 0.1:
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
	var built := Brooks.built_cells(_town)
	# ดูเฉพาะเนินที่มีของมาสร้างหรือหายไปใกล้ๆ
	var news := Rect2i()
	for cell in built:
		if not _built.has(cell):
			news = news.merge(Rect2i(cell, Vector2i.ONE)) if news.has_area() else Rect2i(cell, Vector2i.ONE)
	for cell in _built:
		if not built.has(cell):
			news = news.merge(Rect2i(cell, Vector2i.ONE)) if news.has_area() else Rect2i(cell, Vector2i.ONE)
	_built = built
	var changed: Dictionary[Vector2i, bool] = {}
	for knoll in knolls:
		if not news.has_area() or not Rect2(news).grow(knoll.reach + 2.0).has_point(knoll.middle):
			continue
		var box := Rect2i(Vector2i((knoll.middle - Vector2.ONE * knoll.reach).round()), Vector2i.ONE * ceili(knoll.reach * 2.0 + 1.0))
		var is_used := Town.cells_in(box).any(func(cell: Vector2i) -> bool: return built.has(cell) and knoll.rise_at(cell) > 0.02)
		if is_used != knoll.is_levelled:
			knoll.is_levelled = is_used
			for cell in Town.cells_in(box):
				if _town.world.in_bounds(cell):
					changed[cell] = true
	var covered: Array[Vector2i] = []
	for brook in brooks:
		var before: Array = _drawn.get(brook, [])
		if before != brook.covered:
			for i in brook.points.size():
				if i >= before.size() or before[i] != brook.covered[i]:
					covered.append(Vector2i(brook.points[i].round()))
					changed[covered[-1]] = true
			_drawn[brook] = brook.covered.duplicate()
	if not covered.is_empty() or brook_texture == null:
		if brook_texture == null:
			covered.clear()
		_paint_brooks(covered)
	var cells: Array[Vector2i] = []
	cells.assign(changed.keys().filter(_town.world.in_bounds))
	return cells


# ===== ชนิดของดิน

func _find_soils(area: Rect2i) -> void:
	var world := _town.world
	Brooks.measure(_to_water, _size, area, func(cell: Vector2i) -> bool: return world.is_water(cell) and world.level_at(cell) == 0, true)
	Brooks.measure(_to_cliff, _size, area, func(cell: Vector2i) -> bool: return world.terrain_at(cell) in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.PEAK], false)
	var center := world.middle()
	for cell in Town.cells_in(area):
		var index := cell.y * _size.x + cell.x
		_sand[index] = 0.0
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
			_sand[index] *= ZONE_SAND.get(world.zone_at(cell), 1.0)
		var grow := 0.46 + _patches.get_noise_2d(cell.x * 1.1 + 300.0, cell.y * 1.1) * 1.25
		# ริมน้ำที่ไม่ใช่หาดหญ้าขึ้นรก ใกล้ศาลากลางสั้น
		grow += smoothstep(3.0, 1.0, far) * 0.30 * (1.0 - _sand[index])
		grow += ZONE_TALL.get(world.zone_at(cell), 0.0)
		grow = lerpf(0.30, grow, smoothstep(2.0, 6.0, Vector2(cell).distance_to(center)))
		_tall[index] = clampf(grow, 0.0, 1.0) * (1.0 - _sand[index] * 0.7)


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
	var zones := _soft_zones()
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x, y) - Vector2i(PAD, PAD)
			if _town.world.in_bounds(cell):
				image.set_pixel(x, y, Color(sand_at(cell), zones[cell.y * _size.x + cell.x], tall_at(cell), clampf(water_near(cell) / 3.0, 0.0, 1.0)))
			else:
				# ชายฝั่งนอกแผนที่ต่อจากหาดข้างใน
				var inside := cell.clamp(Vector2i.ZERO, _size - Vector2i.ONE)
				var beach := smoothstep(-0.30, 0.10, _patches.get_noise_2d(cell.x * 0.8 + 200.0, cell.y * 0.8))
				image.set_pixel(x, y, Color(maxf(beach, sand_at(inside)), zones[inside.y * _size.x + inside.x], 0.5))
	if texture and texture.get_size() == Vector2(size):
		texture.update(image)
	else:
		texture = ImageTexture.create_from_image(image)


## โซนของทุกช่อง 0 ถึง 1 เกลี่ยขอบให้ไล่สีเข้าหากัน โซนไม่เปลี่ยนระหว่างเล่น
func _soft_zones() -> PackedFloat32Array:
	if not _zones.is_empty():
		return _zones
	_zones.resize(_size.x * _size.y)
	_zones.fill(Biomes.tone(Biomes.Kind.PLAIN))
	if not _town.world.has_zones():
		return _zones
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _size)):
		_zones[cell.y * _size.x + cell.x] = Biomes.tone(_town.world.zone_at(cell))
	for along: int in [1, _size.x, 1, _size.x]:
		var before := _zones.duplicate()
		for y in _size.y:
			for x in _size.x:
				var at := x if along == 1 else y
				var last := (_size.x if along == 1 else _size.y) - 1
				var sum := 0.0
				for step in range(-ZONE_BLUR, ZONE_BLUR + 1):
					sum += before[y * _size.x + x + (clampi(at + step, 0, last) - at) * along]
				_zones[y * _size.x + x] = sum / (ZONE_BLUR * 2 + 1)
	return _zones


# ===== เนินเตี้ย

func _find_knolls() -> void:
	knolls.clear()
	var world := _town.world
	var center := world.middle()
	var rng := RandomNumberGenerator.new()
	# ที่ว่างรอบช่อง จนถึงน้ำ ผา ขอบแผนที่ หรือที่ต่างระดับ
	var room := PackedFloat32Array()
	room.resize(_size.x * _size.y)
	Brooks.measure(room, _size, Rect2i(Vector2i.ZERO, _size), func(cell: Vector2i) -> bool: return not world.is_plain(cell) or cell.x == 0 or cell.y == 0 or cell.x == _size.x - 1 or cell.y == _size.y - 1, false)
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


## 1 กลางลำธาร ลดเป็น 0 เมื่อห่างหนึ่งช่อง cells คือช่องที่ท่อนน้ำเปลี่ยน ว่างคือวาดทั้งแผนที่
func _paint_brooks(cells: Array[Vector2i] = []) -> void:
	var size := (_size + Vector2i(PAD, PAD) * 2) * DOTS
	var area := Rect2i(-PAD, -PAD, _size.x + PAD * 2, _size.y + PAD * 2)
	var is_whole := cells.is_empty() or _brook_dots.is_empty()
	if is_whole:
		_brook_dots = PackedByteArray()
		_brook_dots.resize(size.x * size.y)
		_wet_cells.clear()
	else:
		var box := Rect2i(cells[0], Vector2i.ONE)
		for cell in cells:
			box = box.merge(Rect2i(cell, Vector2i.ONE))
		area = box.grow(2).intersection(area)
		for cell in Town.cells_in(area):
			_wet_cells.erase(cell)
	var clip := Rect2i((area.position + Vector2i(PAD, PAD)) * DOTS, area.size * DOTS)
	if not is_whole:
		for y in range(clip.position.y, clip.end.y):
			for x in range(clip.position.x, clip.end.x):
				_brook_dots[y * size.x + x] = 0
	for brook in brooks:
		for i in brook.points.size():
			if brook.covered[i]:
				continue
			var middle := Vector2i(brook.points[i].round())
			if not area.grow(2).has_point(middle):
				continue
			for cell in Neighborhoods.around(middle):
				if not area.has_point(cell):
					continue
				var near: PackedVector2Array = _wet_cells.get(cell, PackedVector2Array())
				near.append(brook.points[i])
				_wet_cells[cell] = near
			var at := (brook.points[i] + Vector2.ONE * (0.5 + PAD)) * DOTS - Vector2.ONE * 0.5
			var first := Vector2i((at - Vector2.ONE * DOTS).ceil())
			var last := (first + Vector2i.ONE * DOTS * 2).min(clip.end)
			first = first.max(clip.position)
			for y in range(first.y, last.y):
				for x in range(first.x, last.x):
					var value := int(255.0 * brook.strength(i) * (1.0 - at.distance_to(Vector2(x, y)) / DOTS))
					if value > _brook_dots[y * size.x + x]:
						_brook_dots[y * size.x + x] = value
	var image := Image.create_from_data(size.x, size.y, false, Image.FORMAT_L8, _brook_dots)
	if brook_texture:
		brook_texture.update(image)
	else:
		brook_texture = ImageTexture.create_from_image(image)
