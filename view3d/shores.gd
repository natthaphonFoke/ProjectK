class_name Shores
extends RefCounted
## แนวไม้กั้นน้ำรอบชายฝั่งที่มีบ้านหรือทางอยู่ติดน้ำ บางช่วงเว้นเป็นหาดธรรมชาติ และระยะถึงฝั่งของน้ำทั้งแผนที่
## คิดจากช่องของเมือง ไม่มีผลกับเกมและไม่อยู่ในไฟล์บันทึก

const PAD := GroundView.PAD
const DOTS := 8
## ภาพ walls แต่งขอบน้ำไกลจากแนวไม้กี่ช่อง
const REACH := 1.3
## ช่วงสั้นกว่านี้ไม่คุ้มก่อ ช่องโหว่สั้นกว่านี้ก่อต่อกัน หน่วยเป็นขอบช่อง
const SHORTEST := 3
const LARGEST_GAP := 2
## ยิ่งต่ำยิ่งมีแนวไม้มาก
const WILD := -0.24
const STRAIGHTEN := 0.30
## โค้งที่มุมเริ่มห่างจากมุมกี่ช่อง และแบ่งเป็นกี่ท่อน
const BEND := 1.15
const BENDS := 7
## ระยะในน้ำที่ภาพ far แยกได้ หน่วยเป็นช่อง
const FAR := 10.0
## น้ำที่ล้อมด้วยแผ่นดินไม่เกินกี่ช่องเป็นบ่อ
const POND := 90

## แนวละหลายจุด หน่วยเป็นช่อง แผ่นดินอยู่ซ้ายมือเมื่อเดินตามแนว วงปิดมีจุดแรกซ้ำที่ปลาย
var walls: Array[PackedVector2Array] = []
## r อยู่ใกล้แนวไม้แค่ไหน g ระยะจากแนว 0.5 คือบนแนว มากกว่านั้นคือฝั่งน้ำ ±1 ช่อง
var texture: ImageTexture
## ต่อช่อง r ระยะถึงฝั่ง g เป็นบ่อ b น้ำไหลแรงแค่ไหน
var far_texture: ImageTexture
var currents: Currents
var _town: Town
var _size: Vector2i
## ช่องที่มีคนใช้ตอนหาแนวไม้ครั้งก่อน ไม่เปลี่ยนก็ไม่ต้องหาใหม่ ว่างคือต้องหา
var _last_used: Dictionary[Vector2i, bool] = {}
var _dots := PackedByteArray()
var _stretches := FastNoiseLite.new()
var _ponds: Dictionary[Vector2i, bool] = {}


func _init(town: Town) -> void:
	_town = town
	# โลกใบใหญ่ไม่มีแนวไม้ ภาพว่างจุดเดียวพอ
	_size = Vector2i.ONE if town.world.is_vast() else (town.world.size + Vector2i(PAD, PAD) * 2) * DOTS
	_stretches.seed = 53
	_stretches.frequency = 0.11
	_dots.resize(_size.x * _size.y * 2)
	texture = ImageTexture.create_from_image(_image())
	refresh()
	measure()


func _image() -> Image:
	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RG8, _dots)


func is_pond(cell: Vector2i) -> bool:
	return _ponds.has(cell)


## เรียกเมื่อเมืองเปลี่ยน คืนจริงเมื่อแนวไม้เปลี่ยน
func refresh() -> bool:
	var used := _used_cells()
	if not used.is_empty() and used == _last_used:
		return false
	_last_used = used
	var found := _find_walls(used)
	if found == walls:
		return false
	walls = found
	_paint()
	return true


func _is_shore_water(cell: Vector2i) -> bool:
	return not _town.world.in_bounds(cell) or (_town.world.is_water(cell) and _town.world.level_at(cell) == 0)


## ช่องที่มีคนใช้ ตลิ่งข้างๆ จึงต้องกั้นไม่ให้พัง
func _used_cells() -> Dictionary[Vector2i, bool]:
	var used: Dictionary[Vector2i, bool] = {}
	for building: Building in _town.buildings.values():
		for cell in building.cells():
			used[cell] = true
	if _town.quarter.plan:
		used.merge(_town.quarter.plan.lanes)
		used.merge(_town.quarter.plan.greens)
	for cell in _town.road_cells():
		used[cell] = true
	return used


func _find_walls(used: Dictionary[Vector2i, bool]) -> Array[PackedVector2Array]:
	# เกมที่มีแต่พื้นดินกับทาง ฝั่งเป็นธรรมชาติทั้งหมด แนวไม้จะได้ไม่พาดทับสะพาน
	if _town.is_simple or _town.world.is_vast():
		return []
	var world := _town.world
	# ขอบ (ช่องดิน, ทิศที่เป็นน้ำ) -> ก่อหรือไม่
	var edges: Dictionary[Vector4i, bool] = {}
	var near: Dictionary[Vector2i, bool] = {}
	for cell in used:
		for around in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(3)):
			near[around] = true
	for cell in near:
		if not world.is_plain(cell) or world.level_at(cell) != 0:
			continue
		for step in Town.NEIGHBORS:
			if _is_shore_water(cell + step) and world.in_bounds(cell + step):
				var is_used := Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).any(func(other: Vector2i) -> bool: return used.has(other) and not _town.is_water(other))
				edges[Vector4i(cell.x, cell.y, step.x, step.y)] = is_used and _stretches.get_noise_2dv(cell) > WILD
	var found: Array[PackedVector2Array] = []
	var left := edges.duplicate()
	while not left.is_empty():
		var first: Vector4i = left.keys()[0]
		# ถอยไปหาต้นสาย ถ้าวนกลับมาที่เดิมคือเกาะ
		var chain: Array[Vector4i] = [first]
		left.erase(first)
		var next := _step(first, true)
		while left.has(next):
			chain.append(next)
			left.erase(next)
			next = _step(next, true)
		var is_loop := next == first
		if not is_loop:
			next = _step(first, false)
			while left.has(next):
				chain.push_front(next)
				left.erase(next)
				next = _step(next, false)
		_cut_runs(chain, edges, is_loop, found)
	return found


## ขอบถัดไปตามแนวน้ำ แผ่นดินอยู่ซ้ายมือเมื่อ is_ahead
func _step(edge: Vector4i, is_ahead: bool) -> Vector4i:
	var cell := Vector2i(edge.x, edge.y)
	var out := Vector2i(edge.z, edge.w)
	var way := Vector2i(-out.y, out.x) if is_ahead else Vector2i(out.y, -out.x)
	if not _is_shore_water(cell + way + out):
		return _edge(cell + way + out, -way)
	if not _is_shore_water(cell + way):
		return _edge(cell + way, out)
	return _edge(cell, way)


static func _edge(cell: Vector2i, out: Vector2i) -> Vector4i:
	return Vector4i(cell.x, cell.y, out.x, out.y)


func _cut_runs(chain: Array[Vector4i], edges: Dictionary[Vector4i, bool], is_loop: bool, found: Array[PackedVector2Array]) -> void:
	var count := chain.size()
	var built: Array[bool] = []
	for edge in chain:
		built.append(edges[edge])
	# ช่องโหว่สั้นๆ ก่อต่อกัน ช่วงสั้นๆ ไม่ก่อ
	for pass_index in 2:
		var want := pass_index == 1
		var most := SHORTEST - 1 if want else LARGEST_GAP
		var i := 0
		while i < count:
			if built[i] != want:
				i += 1
				continue
			var to := i
			while to < count and built[to] == want:
				to += 1
			if to - i <= most and (want or (i > 0 and to < count)):
				for k in range(i, to):
					built[k] = not want
			i = to
	if is_loop and built.all(func(one: bool) -> bool: return one):
		var loop := _line_of(chain, 0, count)
		loop.append(loop[0])
		found.append(_rounded(_straight(loop)))
		return
	# วงที่ก่อไม่ครบเริ่มอ่านจากช่องโหว่ แนวจะได้ไม่ขาดตรงรอยต่อ
	if is_loop and built.any(func(one: bool) -> bool: return one):
		var from := built.find(false)
		chain = chain.slice(from) + chain.slice(0, from)
		built = built.slice(from) + built.slice(0, from)
	var i := 0
	while i < count:
		if not built[i]:
			i += 1
			continue
		var to := i
		while to < count and built[to]:
			to += 1
		if to - i >= SHORTEST:
			found.append(_rounded(_straight(_line_of(chain, i, to))))
		i = to


## จุดกลางของขอบแต่ละช่อง มุมจึงตัดเฉียงเอง
static func _line_of(chain: Array[Vector4i], from: int, to: int) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in range(from, to):
		line.append(Vector2(chain[i].x, chain[i].y) + Vector2(chain[i].z, chain[i].w) * 0.5)
	return line


## ฝั่งขรุขระเป็นแนวตรงหลายท่อน (Douglas-Peucker)
static func _straight(line: PackedVector2Array) -> PackedVector2Array:
	if line.size() < 3:
		return line
	var a := line[0]
	var b := line[-1]
	var worst := 0.0
	var at := 0
	for i in range(1, line.size() - 1):
		var far := line[i].distance_to(a) if a.is_equal_approx(b) else line[i].distance_to(Geometry2D.get_closest_point_to_segment(line[i], a, b))
		if far > worst:
			worst = far
			at = i
	if worst <= STRAIGHTEN:
		return PackedVector2Array([a, b])
	var first := _straight(line.slice(0, at + 1))
	first.append_array(_straight(line.slice(at)).slice(1))
	return first


## มุมทุกมุมของแนวเป็นโค้งมน
static func _rounded(line: PackedVector2Array) -> PackedVector2Array:
	var is_loop := line[0].is_equal_approx(line[-1])
	var count := line.size()
	if count < 3:
		return line
	var soft := PackedVector2Array()
	if not is_loop:
		soft.append(line[0])
	for i in range(0 if is_loop else 1, count - 1):
		var middle := line[i]
		var before := line[i - 1] if i > 0 else line[count - 2]
		var after := line[i + 1]
		var from := middle + (before - middle).limit_length(minf(BEND, before.distance_to(middle) * 0.5))
		var to := middle + (after - middle).limit_length(minf(BEND, after.distance_to(middle) * 0.5))
		for k in BENDS + 1:
			var t := float(k) / BENDS
			var at := from.lerp(middle, t).lerp(middle.lerp(to, t), t)
			if soft.is_empty() or soft[-1].distance_to(at) > 0.02:
				soft.append(at)
	var end := soft[0] if is_loop else line[-1]
	if soft[-1].distance_to(end) > 0.02:
		soft.append(end)
	elif soft.size() >= 2:
		soft[-1] = end
	return soft


## ระยะจากแนวไม้ของทุกจุดรอบแนว ให้พื้นราบถึงแนวแล้วตกลงน้ำทันที
func _paint() -> void:
	_dots.fill(0)
	var best: Dictionary[int, float] = {}
	for wall in walls:
		var is_loop := wall[0].is_equal_approx(wall[-1])
		for i in range(1, wall.size()):
			var a := (wall[i - 1] + Vector2.ONE * (0.5 + PAD)) * DOTS
			var way := (wall[i] - wall[i - 1]) * DOTS
			var long := way.length_squared()
			if is_zero_approx(long):
				continue
			# แผ่นดินอยู่ซ้าย น้ำอยู่ขวา
			var out := Vector2(way.y, -way.x).normalized()
			var first := Vector2i((a.min(a + way) - Vector2.ONE * REACH * DOTS).ceil()).max(Vector2i.ZERO)
			var last := Vector2i((a.max(a + way) + Vector2.ONE * REACH * DOTS).floor()).min(_size - Vector2i.ONE)
			for y in range(first.y, last.y + 1):
				for x in range(first.x, last.x + 1):
					var off := Vector2(x + 0.5, y + 0.5) - a
					var part := off.dot(way) / long
					var near := off - way * clampf(part, 0.0, 1.0)
					var far := near.length() / DOTS
					if far > REACH:
						continue
					var index := (y * _size.x + x) * 2
					# ที่มุม สองท่อนห่างเท่ากัน ใช้ท่อนที่จุดนี้อยู่ตรงข้างมากกว่า
					var rank := far - 0.02 * absf(near.normalized().dot(out))
					if best.get(index, INF) <= rank:
						continue
					best[index] = rank
					var strength := 1.0 - smoothstep(REACH - 0.45, REACH, far)
					if not is_loop and ((i == 1 and part < 0.0) or (i == wall.size() - 1 and part > 1.0)):
						strength *= 1.0 - smoothstep(0.05, 0.75, far)
					_dots[index] = int(strength * 255.0)
					_dots[index + 1] = int(clampf(0.5 + 0.5 * far * (1.0 if near.dot(out) > 0.0 else -1.0), 0.0, 1.0) * 255.0)
	texture.update(_image())


## ระยะถึงฝั่งของทุกช่องน้ำ และช่องที่เป็นบ่อ เรียกเมื่อแผ่นดินเปลี่ยน
func measure() -> void:
	_last_used = {}
	var world := _town.world
	if world.is_vast():
		_measure_wide()
		return
	var size := world.size + Vector2i(PAD, PAD) * 2
	var far := PackedFloat32Array()
	far.resize(size.x * size.y)
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x - PAD, y - PAD)
			far[y * size.x + x] = FAR if not world.in_bounds(cell) or world.is_water(cell) else 0.0
	const SLANT := 1.414
	for way: int in [1, -1]:
		for j in size.y:
			var y := j if way == 1 else size.y - 1 - j
			for i in size.x:
				var x := i if way == 1 else size.x - 1 - i
				var index := y * size.x + x
				var least := far[index]
				if x - way >= 0 and x - way < size.x:
					least = minf(least, far[index - way] + 1.0)
				if y - way >= 0 and y - way < size.y:
					least = minf(least, far[index - way * size.x] + 1.0)
					if x > 0:
						least = minf(least, far[index - way * size.x - 1] + SLANT)
					if x < size.x - 1:
						least = minf(least, far[index - way * size.x + 1] + SLANT)
				far[index] = least
	_ponds = ponds_of(world)
	currents = Currents.new(world)
	# ริมบ่อก็ต้องเป็นสีบ่อ
	var calm: Dictionary[Vector2i, bool] = {}
	for cell in _ponds:
		calm[cell] = true
		for near in Neighborhoods.around(cell):
			calm[near] = true
	var image := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for y in size.y:
		for x in size.x:
			var cell := Vector2i(x - PAD, y - PAD)
			image.set_pixel(x, y, Color(far[y * size.x + x] / FAR, float(calm.has(cell)), currents.seen_at(cell)))
	far_texture = ImageTexture.create_from_image(image)


## โลกใบใหญ่ นอกแผนที่เป็นทะเลลึก
func _measure_wide() -> void:
	var world := _town.world
	var size := world.size + Vector2i(PAD, PAD) * 2
	var far := WideFields.far_from(world.codes(), WideFields.table(func(terrain: int, _level: int) -> bool: return terrain != WorldMap.Terrain.WATER), world.size)
	_ponds = ponds_of(world)
	currents = Currents.new(world)
	var calm := PackedByteArray()
	calm.resize(far.size())
	for cell in _ponds:
		for y in range(cell.y - 1, cell.y + 2):
			for x in range(cell.x - 1, cell.x + 2):
				calm[y * world.size.x + x] = 255
	var bytes := PackedByteArray()
	bytes.resize(size.x * size.y * 3)
	WideFields.rows(size.y, func(from: int, to: int) -> void:
		for y in range(from, to):
			var inside := clampi(y - PAD, 0, world.size.y - 1) * world.size.x
			for x in size.x:
				var i := inside + clampi(x - PAD, 0, world.size.x - 1)
				var at := (y * size.x + x) * 3
				bytes[at] = int(minf(far[i] / FAR, 1.0) * 255.0)
				bytes[at + 1] = calm[i]
				bytes[at + 2] = int(currents.seen_wide(i) * 255.0))
	far_texture = ImageTexture.create_from_image(Image.create_from_data(size.x, size.y, false, Image.FORMAT_RGB8, bytes))


static func _wide_ponds(world: WorldMap) -> Dictionary[Vector2i, bool]:
	var ponds: Dictionary[Vector2i, bool] = {}
	var wide := world.size.x
	var wet := world.codes()
	for i in wet.size():
		wet[i] = int(wet[i] & 7 == WorldMap.Terrain.WATER)
	# ขอบโลกเป็นทะเลเสมอ เริ่มจากทะเลจึงเหลือแต่น้ำในแผ่นดิน
	var first := wet.find(1)
	while first >= 0:
		var body := PackedInt32Array([first])
		wet[first] = 0
		var head := 0
		while head < body.size():
			var at := body[head]
			head += 1
			for step: int in [1, -1, wide, -wide]:
				var next := at + step
				if next >= 0 and next < wet.size() and wet[next]:
					wet[next] = 0
					body.append(next)
		if body.size() <= POND:
			for i in body:
				ponds[Vector2i(i % wide, i / wide)] = true
		first = wet.find(1, first)
	return ponds


## ช่องของน้ำผืนเล็กที่ไม่ต่อกับทะเล
static func ponds_of(world: WorldMap) -> Dictionary[Vector2i, bool]:
	if world.is_vast():
		return _wide_ponds(world)
	var ponds: Dictionary[Vector2i, bool] = {}
	var seen: Dictionary[Vector2i, bool] = {}
	for start in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		if seen.has(start) or not world.is_water(start):
			continue
		var body: Array[Vector2i] = [start]
		seen[start] = true
		var head := 0
		var is_open := false
		while head < body.size():
			for step in Town.NEIGHBORS:
				var next := body[head] + step
				if not world.in_bounds(next):
					is_open = true
				elif world.is_water(next) and not seen.has(next):
					seen[next] = true
					body.append(next)
			head += 1
		if not is_open and body.size() <= POND:
			for cell in body:
				ponds[cell] = true
	return ponds
