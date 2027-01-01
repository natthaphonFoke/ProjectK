class_name Relief
extends RefCounted
## ความสูงของพื้นทั้งแผนที่ ละเอียด STEPS จุดต่อช่อง คิดจากระดับของแต่ละช่อง
## ที่ราบราบทั้งช่อง ขอบผาเป็นเส้นโค้งในช่องหน้าผา ทางลาดและบันไดเป็นทางตรง ภูเขาเป็นสันตะปุ่มตะป่ำ
## ที่ราบเป็นลอนสูงต่ำทั้งแผนที่เหมือนพื้นจริง มนลงหาน้ำ ใต้อาคารใหญ่ปรับเป็นลานราบที่ระดับของตัวเอง
## เนินเตี้ย (Soils.knolls) กับร่องลำธารเล็กซ้อนอยู่บนนั้นอีกที
## ของทุกอย่างในฉากได้ความสูงจาก Grid3D.to_world() ซึ่งอ่านจากที่นี่

## ต้องตรงกับ floor_at() ใน painted/grass.gdshader
## ลานราบใต้ประตูกำแพง ครึ่งความกว้าง (ช่อง)
const GATE_LOT := 2.2
const AGE_AREA := 8.0
const STEPS := 4
## ปรับที่ดินช่องหนึ่งแล้วพื้นรอบๆ เปลี่ยนไปไม่ไกลกว่านี้ (B-spline ถึงสองช่อง)
const REACH := 4
## หนึ่งชั้นสูงเท่านี้ ต้องตรงกับ tools/blender/rocks.py
const RISE := 2.3
## ขอบเกาะตัดลงทะเลภายในกี่จุด
const FALL_OFF := 2.6
## หน้าผาลาดเต็มความกว้างของช่องหน้าผา 0 คือชิดที่สูง 1 คือชิดที่ต่ำ มองหาช่องที่สูงและต่ำไม่ไกลกว่านี้
const LOOK := 2
## ขอบแกว่งเข้าออก และหน้าหินนูนเป็นสันสลับร่อง แรงเท่าไรของความกว้าง
const SWAY := 0.34
const RIBS := Vector2(0.16, 0.42)
## หน้าหินเป็นก้อนตะปุ่มตะป่ำสูงเท่านี้ของหนึ่งชั้น
const LUMPS := 0.13
## ตีนเขาผายออกกี่ช่อง
const PEAK_FOOT := 2.4
## ที่ราบชิดผา: ขอบบนโค้งลง ตีนผาผายขึ้น หน่วยของฉาก ผาจึงลาดกว้างกว่าหนึ่งช่อง
const SHOULDER := 0.62
const SKIRT := 0.66
const PAD := 2
## ลอนของพื้น หน่วยของฉาก: ยกจากน้ำเท่าไร ลอนเล็กกับลอนใหญ่สูงต่ำเท่าไร และถี่แค่ไหน (ต่อช่อง)
## วัดจากกรอบวางของในภาพอ้างอิง: ตลิ่งขึ้นจากน้ำราว 18-25 องศา ทุ่งราว 10-19 องศา แถวบ้านราว 5-20 องศา
const LIFT := 1.25
const SMALL := 0.80
const SMALL_OFTEN := 0.105
const BROAD := 0.95
const BROAD_OFTEN := 0.042
const LOWEST := 0.30
## ลอนโตเต็มที่เมื่อห่างน้ำและห่างผากี่ช่อง
const FROM_WATER := Vector2(-0.1, 2.3)
const FROM_CLIFF := Vector2(0.8, 3.2)
## ฝั่งธรรมชาติลาดลงเป็นหาดถึงผิวน้ำ ต่ำลงเท่านี้ที่ริมน้ำ เริ่มลาดห่างน้ำกี่ช่อง ริมแนวไม้กั้นคลื่นไม่ลาด
const BEACH_DIP := 0.475
const BEACH_CALM := 0.94
## ช่องที่ห่างแนวไม้ไม่เกินนี้พื้นราบถึงแนว
const BEHIND_WALL := 0.95
const BEACH_FROM := Vector2(2.2, 0.7)
## พื้นใต้ทาง: เกลี่ยตามแนวทางกี่รอบ ชันได้ไม่เกินกี่เมตรต่อช่อง (ที่สูงจึงเป็นทางลาดยาวขึ้นเอง) และข้างทางเริ่มกับเลิกปรับที่ค่าไหนของ _spread
const BED_EVEN := 8
const BED_STEEP := 0.72
const BED_ROUNDS := 90
## ทางที่ห่างจากที่เปลี่ยนเกินนี้ (ช่อง) คงความสูงเดิม ไกลพอให้ทางขึ้นที่สูงสุดลาดลงได้หมด
const BED_REACH := 24
const BED_EDGE := Vector2(0.10, 0.46)
## ดินหัวสะพานต่ำกว่าพื้นไม้เท่านี้ ไม้จึงไม่จมดิน
const UNDER_DECK := 0.05
## ทางข้างลำธารบนที่สูงอยู่เหนือผิวน้ำอย่างน้อยเท่านี้
const ABOVE_WATER := 0.10

var top := 0.0
## เพิ่มทุกครั้งที่ความสูงเปลี่ยน และอายุของแต่ละแถบกว้าง AGE_AREA ช่อง (MarksView ใช้ดูว่าต้องคิดใหม่ไหม)
var age := 0
var _ages: Dictionary[Vector2i, int] = {}
var texture: ImageTexture
## ภาพของความสูงทั้งแผนที่ และมีอะไรเปลี่ยนตั้งแต่ส่งครั้งก่อนไหม
var _shown: Image
var _has_news := false
var _has_crags := false
var _holds_back := false
var _town: Town
var _size: Vector2i
var _across: int
var _heights := PackedFloat32Array()
## 0 ยังไม่รู้ 1 ที่ราบหรือน้ำ 2 ทางลาด
var _kinds := PackedByteArray()
var _stairs: Dictionary[Vector2i, bool] = {}
## r เป็นหน้าหินแค่ไหน g ลงมาไกลจากขอบบนแค่ไหน ละเอียดเท่า texture
var crags: ImageTexture
var _crags := PackedByteArray()
## ไหล่ผาและตีนผาต่อช่อง
var _aprons := PackedFloat32Array()
var _ribs := FastNoiseLite.new()
## 1 ช่องที่เป็นตัวผาเอง ไม่นับเป็นที่สูงหรือที่ต่ำของผา 2 ภูเขา มีขอบ PAD
var _faces := PackedByteArray()
var _ridges := FastNoiseLite.new()
var _wobble := FastNoiseLite.new()
static var _banks: FastNoiseLite
## ความสูงก่อนมีเนินเตี้ยและลำธาร
var _bare := PackedFloat32Array()
var _soils: Soils
## ลอนล้วนๆ ของแต่ละจุดก่อนคูณแรงของช่อง ไม่ขึ้นกับแผนที่
var _waves := PackedFloat32Array()
## แรงของลอนต่อช่อง 0 ราบ 1 เต็มที่
var _lifts := PackedFloat32Array()
## ช่องใต้อาคารใหญ่ -> ความสูงของลานนั้น
## หาดลาดลงแค่ไหนต่อช่อง 0 ไม่ใช่หาด 1 ริมน้ำ
var _dips := PackedFloat32Array()
var _shores: Shores
var _lots: Dictionary[Vector2i, float] = {}
## ความสูงของพื้นใต้ทางแต่ละช่อง (Town.has_ramps) และความสูงก่อนปรับ
var _beds: Dictionary[Vector2i, float] = {}
var _land := PackedFloat32Array()
var _beds_key := 0
## กรอบของช่องที่พื้นหรือทางเปลี่ยนตั้งแต่คิดพื้นใต้ทางครั้งก่อน
var _unbedded := Rect2i()
var _is_bedding := false
## กรอบที่ยังไม่ได้ปรับพื้นใต้ทาง
var _unlaid: Array[Rect2i] = []
var _crags_shown := PackedByteArray()
## ลอนที่ปรับใต้อาคารแล้ว บวกอยู่บน _bare
var _swell := PackedFloat32Array()
## ระดับของทุกช่อง มีขอบ PAD รอบแผนที่
var _levels := PackedInt32Array()
var _wide: int
## น้ำหนัก B-spline ของแต่ละเศษในหนึ่งช่อง
var _weights: Array[PackedFloat32Array] = []


func _init(town: Town, soils: Soils = null, shores: Shores = null) -> void:
	_town = town
	_shores = shores
	_soils = soils
	_wobble.seed = 5
	_wobble.frequency = 0.17
	for i in STEPS:
		var t := float(i) / STEPS
		_weights.append(PackedFloat32Array([pow(1.0 - t, 3.0) / 6.0, (3.0 * t * t * t - 6.0 * t * t + 4.0) / 6.0, (-3.0 * t * t * t + 3.0 * t * t + 3.0 * t + 1.0) / 6.0, t * t * t / 6.0]))
	_size = town.world.size
	_across = _size.x * STEPS + 1
	_ridges.seed = 33
	_ridges.frequency = 0.105
	_ridges.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridges.fractal_octaves = 2
	_ridges.fractal_gain = 0.32
	_wide = _size.x + PAD * 2
	_levels.resize(_wide * (_size.y + PAD * 2))
	_faces.resize(_levels.size())
	_ribs.seed = 12
	_ribs.frequency = 0.30
	_ribs.fractal_type = FastNoiseLite.FRACTAL_NONE
	_bare.resize(_across * (_size.y * STEPS + 1))
	_kinds.resize(_bare.size())
	_crags.resize(_bare.size() * 2)
	_find_stairs()
	_shape(Rect2i(Vector2i.ZERO, _size))
	_swell.resize(_bare.size())
	if _soils:
		if town.world.is_vast():
			_waves = wide_waves(_size)
			# สามอย่างนี้ไม่เกี่ยวกัน ทำพร้อมกันได้
			var finds: Array[Callable] = [_find_lifts, _find_dips, _find_aprons]
			WideFields.each(3, func(i: int) -> void: finds[i].call(Rect2i(Vector2i.ZERO, _size)))
		else:
			_waves = _make_waves(_size)
			_find_lifts()
			_find_dips()
			_find_aprons()
		_find_lots()
	settle()
	level_roads()


## ผู้เล่นปรับที่ดิน is_wet คือมีน้ำเปลี่ยน ถ้าไม่มีคิดใหม่เฉพาะรอบๆ changed คือช่องที่เปลี่ยน redo คือช่องที่เนินเตี้ยหรือลำธารเปลี่ยนตามไปด้วย คืนทุกช่องที่พื้นอาจเปลี่ยน
func reshape(changed: Array[Vector2i], redo: Array[Vector2i], is_wet := true) -> Array[Vector2i]:
	_find_stairs()
	var area := Rect2i(changed[0], Vector2i.ONE)
	for cell in changed:
		area = area.merge(Rect2i(cell, Vector2i.ONE))
	_shape(area.grow(REACH).intersection(Rect2i(Vector2i.ZERO, _size)))
	var cells := redo.duplicate()
	for cell in Town.cells_in(area.grow(REACH)):
		if _town.world.in_bounds(cell):
			cells.append(cell)
	if _soils:
		var part := Rect2i(Vector2i.ZERO, _size) if is_wet else area.grow(REACH + 1).intersection(Rect2i(Vector2i.ZERO, _size))
		cells.append_array(_find_lifts(part))
		cells.append_array(_find_dips(part))
		cells.append_array(_find_aprons(part))
		cells.append_array(_find_lots())
	settle(cells)
	cells.append_array(level_roads())
	return cells


## เรียกเมื่อเมืองเปลี่ยน อาคารใหญ่หลังใหม่ได้ลานราบ คืนช่องที่พื้นเปลี่ยน
func level_lots() -> Array[Vector2i]:
	return _find_lots() if _soils else [] as Array[Vector2i]


## เรียกเมื่อเมืองเปลี่ยน พื้นใต้ทางเรียบตลอดแนว และที่สูงเป็นทางลาด คืนช่องที่พื้นเปลี่ยน
func level_roads() -> Array[Vector2i]:
	var changed: Array[Vector2i] = []
	if not _town.has_ramps:
		return changed
	# เกมที่มีแต่ทาง พื้นใต้สะพานเสมอกันทั้งช่อง ตลิ่งข้างๆ จึงไม่เกยแผ่นไม้
	var roads: Array[Vector2i] = _town.road_cells().filter(func(cell: Vector2i) -> bool: return _town.is_simple or not _town.is_water(cell))
	if hash(roads) == _beds_key and not _unbedded.has_area():
		return changed
	var before := _beds
	# ทางที่อยู่ไกลจากที่เปลี่ยนคงเดิม เมืองใหญ่จึงไม่ช้าลง
	for cell in roads:
		if not before.has(cell):
			_unbedded = _unbedded.merge(Rect2i(cell, Vector2i.ONE)) if _unbedded.has_area() else Rect2i(cell, Vector2i.ONE)
	var is_road: Dictionary[Vector2i, bool] = {}
	for cell in roads:
		is_road[cell] = true
	for cell in before:
		if not is_road.has(cell):
			_unbedded = _unbedded.merge(Rect2i(cell, Vector2i.ONE)) if _unbedded.has_area() else Rect2i(cell, Vector2i.ONE)
	var area := _unbedded.grow(BED_REACH)
	_unbedded = Rect2i()
	_beds = _find_beds(roads.filter(area.has_point), before)
	for cell in roads:
		if not area.has_point(cell):
			_beds[cell] = before[cell]
	for cell in before.merged(_beds):
		if not _beds.has(cell) or absf(before.get(cell, INF) - _beds[cell]) > 0.02:
			changed.append(cell)
		else:
			_beds[cell] = before[cell]
	if not changed.is_empty():
		var around: Array[Vector2i] = []
		for cell in changed:
			_add_around(cell, around)
		changed = around
		# อยู่ไกลกันแยกกรอบ จะได้ไม่คิดทั้งเมือง
		var boxes: Array[Rect2i] = []
		for cell in changed:
			var box := Rect2i(Vector2i((Vector2(cell) / AGE_AREA).floor()) * int(AGE_AREA), Vector2i.ONE * int(AGE_AREA))
			if box not in boxes:
				boxes.append(box)
		for box in boxes:
			if box not in _unlaid:
				_unlaid.append(box)
		if not _holds_back:
			lay_roads()
	_beds_key = hash(roads)
	return changed


## ปรับพื้นใต้ทางของกรอบที่รออยู่ most คือเวลาที่ให้ (ไมโครวินาที) 0 คือทำจนหมด คืนจริงเมื่อยังเหลือ
func lay_roads(most := 0) -> bool:
	var from := Time.get_ticks_usec()
	_is_bedding = true
	while not _unlaid.is_empty():
		var box: Rect2i = _unlaid.pop_back()
		settle([box.position, box.end - Vector2i.ONE] as Array[Vector2i])
		if most > 0 and Time.get_ticks_usec() - from > most:
			break
	_is_bedding = false
	return not _unlaid.is_empty()


## พื้นสะพานเหนือช่องน้ำนี้สูงเท่าไร ท้องน้ำริมหาดยุบลงแต่สะพานไม่ยุบตาม
func deck_level(cell: Vector2i) -> float:
	return maxf(_land[(cell.y * STEPS + STEPS / 2) * _across + cell.x * STEPS + STEPS / 2], 0.0)


## ทางช่องนี้ต่ำได้แค่ไหนน้ำข้างๆ จึงไม่ท่วม แผ่นน้ำยื่นเข้าใต้ตลิ่งรอบช่องของมัน (HighWater._add_pool)
func _above_water(cell: Vector2i) -> float:
	var least := -INF
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
		if not _town.is_water(near) or _town.has_road(near) or _town.world.level_at(near) == 0:
			continue
		# ที่ปากน้ำตกแผ่นน้ำไม่ยื่นออกข้าง ช่องที่เฉียงกันจึงไม่โดน
		if absi(near.x - cell.x) + absi(near.y - cell.y) == 2 and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return _town.is_water(near + step) and _town.world.level_at(near + step) < _town.world.level_at(near)):
			continue
		least = maxf(least, HighWater.surface_at(_town.world, near) + ABOVE_WATER)
	return least


## known คือความสูงที่คิดไว้แล้วของทางนอก roads ทางที่ต่อกับมันต้องเสมอกัน
func _find_beds(roads: Array[Vector2i], known: Dictionary[Vector2i, float] = {}) -> Dictionary[Vector2i, float]:
	var high: Dictionary[Vector2i, float] = {}
	var held: Dictionary[Vector2i, bool] = {}
	var least: Dictionary[Vector2i, float] = {}
	var pairs: Array[Array] = []
	for cell in roads:
		var middle := (cell.y * STEPS + STEPS / 2) * _across + cell.x * STEPS + STEPS / 2
		high[cell] = (_land[middle] * 2.0 + _land[middle - 1] + _land[middle + 1] + _land[middle - _across] + _land[middle + _across]) / 6.0
	for cell in roads:
		# หัวสะพานและในประตูกำแพงอยู่ที่เดิม
		if _town.is_water(cell):
			held[cell] = true
			high[cell] = deck_level(cell) - UNDER_DECK
			continue
		if _town.building_at(cell) or _town.is_gateway(cell):
			held[cell] = true
			continue
		for step in Town.NEIGHBORS:
			if _town.is_water(cell + step) and _town.has_road(cell + step):
				held[cell] = true
				# ทางลงมาเสมอพื้นสะพาน ตลิ่งสูงกลายเป็นบันไดถัดจากสะพานไป
				if _town.is_simple:
					high[cell] = deck_level(cell + step) - UNDER_DECK
		if _town.is_simple and not held.has(cell):
			least[cell] = _above_water(cell)
			high[cell] = maxf(high[cell], least[cell])
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if high.has(cell + step):
				pairs.append([cell, cell + step])
	for cell in roads:
		for step in Town.NEIGHBORS:
			if known.has(cell + step) and not high.has(cell + step) and _town.has_road(cell + step):
				high[cell + step] = known[cell + step]
				held[cell + step] = true
				pairs.append([cell, cell + step])
	for i in BED_EVEN:
		var sums: Dictionary[Vector2i, Vector2] = {}
		for pair in pairs:
			sums[pair[0]] = sums.get(pair[0], Vector2.ZERO) + Vector2(high[pair[1]], 1.0)
			sums[pair[1]] = sums.get(pair[1], Vector2.ZERO) + Vector2(high[pair[0]], 1.0)
		for cell in sums:
			if not held.has(cell):
				high[cell] = maxf(lerpf(high[cell], sums[cell].x / sums[cell].y, 0.5), least.get(cell, -INF))
	for i in BED_ROUNDS:
		var worst := 0.0
		for pair in pairs:
			var a: Vector2i = pair[0]
			var b: Vector2i = pair[1]
			var gap := high[b] - high[a]
			var over := absf(gap) - BED_STEEP
			if over <= 0.0 or held.has(a) and held.has(b):
				continue
			worst = maxf(worst, over)
			var move := signf(gap) * over
			high[a] += 0.0 if held.has(a) else move if held.has(b) else move / 2.0
			high[b] -= 0.0 if held.has(b) else move if held.has(a) else move / 2.0
			high[a] = maxf(high[a], least.get(a, -INF))
			high[b] = maxf(high[b], least.get(b, -INF))
		if worst < 0.02:
			break
	return high


## จุดใต้แผ่นไม้หัวสะพานจนถึงกลางช่องบนฝั่ง สูงได้ไม่เกินนี้ ทางเริ่มขึ้นถัดจากแผ่นไม้
func _under_sills(area: Rect2i) -> Dictionary[Vector2i, float]:
	var found: Dictionary[Vector2i, float] = {}
	if not _town.is_simple:
		return found
	for cell in _beds:
		if not area.has_point(cell) or _town.is_water(cell):
			continue
		for step in Town.NEIGHBORS:
			if not _beds.has(cell + step) or not _town.is_water(cell + step):
				continue
			var top := deck_level(cell + step) - UNDER_DECK
			for out in STEPS / 2 + 1:
				for side in range(-STEPS / 2, STEPS / 2 + 1):
					found[cell * STEPS + Vector2i.ONE * (STEPS / 2) + step * out + Vector2i(step.y, step.x) * side] = top
	return found


## ปรับพื้นใต้ทางให้เสมอกันเต็มความกว้าง แล้วลาดกลับไปหาพื้นเดิมข้างทาง ใต้อาคารไม่แตะ
func _lay_beds(box: Rect2i) -> void:
	if not _town.has_ramps:
		return
	_land.resize(_heights.size())
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			_land[y * _across + x] = _heights[y * _across + x]
			_crags_shown[(y * _across + x) * 2] = _crags[(y * _across + x) * 2]
	var area := Rect2i(box.position / STEPS, box.size / STEPS + Vector2i.ONE).grow(1)
	if not _beds.keys().any(func(cell: Vector2i) -> bool: return area.has_point(cell)):
		return
	var share := _spread(func(cell: Vector2i) -> float: return 1.0 if _beds.has(cell) else 0.0, box)
	var high := _spread(func(cell: Vector2i) -> float: return _beds.get(cell, 0.0), box)
	var built: Dictionary[Vector2i, bool] = {}
	for cell in Town.cells_in(area):
		if _town.building_at(cell) and not _beds.has(cell):
			built[cell] = true
	var sills := _under_sills(area)
	var is_rock := false
	for y in box.size.y:
		for x in box.size.x:
			var i := y * box.size.x + x
			var much := smoothstep(BED_EDGE.x, BED_EDGE.y, share[i])
			if much <= 0.0:
				continue
			var spot := box.position + Vector2i(x, y)
			# จุดบนขอบช่องเป็นของช่องข้างๆ ด้วย
			var last := (spot - Vector2i.ONE) / STEPS
			var cell := spot / STEPS
			if not built.is_empty() and (built.has(cell) or built.has(last) or built.has(Vector2i(cell.x, last.y)) or built.has(Vector2i(last.x, cell.y))):
				continue
			var index := spot.y * _across + spot.x
			_heights[index] = minf(lerpf(_land[index], high[i] / share[i], much), sills.get(spot, INF))
			if _crags[index * 2] > 0:
				is_rock = true
				_crags_shown[index * 2] = int(_crags[index * 2] * (1.0 - much))
	if is_rock:
		_has_crags = true


## เรียกเมื่อแนวไม้กั้นน้ำเปลี่ยน หลังแนวไม้พื้นราบ ที่เหลือเป็นหาด คืนช่องที่พื้นเปลี่ยน
func meet_shores() -> Array[Vector2i]:
	return _find_dips() if _soils else [] as Array[Vector2i]


func _find_dips(area := Rect2i(Vector2i.ZERO, _size)) -> Array[Vector2i]:
	var before := _dips
	_dips = _emptied(before, area)
	var walled: Dictionary[Vector2i, bool] = {}
	if _shores:
		for wall in _shores.walls:
			for i in range(1, wall.size()):
				var steps := maxi(ceili(wall[i].distance_to(wall[i - 1]) * 2.0), 1)
				for k in steps + 1:
					var spot := wall[i - 1].lerp(wall[i], float(k) / steps)
					for near in Town.cells_in(Rect2i(Vector2i(spot.round()), Vector2i.ONE).grow(1)):
						if spot.distance_to(near) < BEHIND_WALL:
							walled[near] = true
	var world := _town.world
	for cell in Town.cells_in(area.grow(2).intersection(Rect2i(Vector2i.ZERO, _size))):
		if walled.has(cell) or not world.is_plain(cell) or world.level_at(cell) != 0:
			continue
		var far := _soils.water_near(cell)
		if far >= BEACH_FROM.x:
			continue
		if area.has_point(cell):
			_dips[cell.y * _size.x + cell.x] = smoothstep(BEACH_FROM.x, BEACH_FROM.y, far)
		if far > 1.6:
			continue
		# ท้องน้ำข้างๆ ต่ำเท่ากัน หาดจึงลงน้ำต่อเนื่อง
		for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)):
			if area.has_point(near) and world.is_water(near) and world.level_at(near) == 0 and not walled.has(near):
				var index := near.y * _size.x + near.x
				_dips[index] = maxf(_dips[index], 1.0 if maxi(absi(near.x - cell.x), absi(near.y - cell.y)) < 2 else 0.6)
	var changed: Array[Vector2i] = []
	if before.size() == _dips.size():
		for cell in Town.cells_in(area):
			if before[cell.y * _size.x + cell.x] != _dips[cell.y * _size.x + cell.x]:
				_add_around(cell, changed)
	return changed


## ที่ราบชิดผาโค้งลงที่ขอบบนและผายขึ้นที่ตีน กว้างแคบไม่เท่ากัน ข้างบันไดราบตามเดิม คืนช่องที่เปลี่ยน
func _find_aprons(area := Rect2i(Vector2i.ZERO, _size)) -> Array[Vector2i]:
	var before := _aprons
	_aprons = _emptied(before, area)
	var near_area := area.grow(1).intersection(Rect2i(Vector2i.ZERO, _size))
	var world := _town.world
	for cell in Town.cells_in(near_area):
		if world.terrain_at(cell) != WorldMap.Terrain.CLIFF or _stairs.has(cell):
			continue
		var low := world.level_at(cell)
		for near in Neighborhoods.around(cell):
			if not area.has_point(near) or not world.is_plain(near):
				continue
			var much := 0.62 + 0.38 * _ribs.get_noise_2d(near.x * 0.8 + 70.0, near.y * 0.8)
			var index := near.y * _size.x + near.x
			if world.level_at(near) == low:
				_aprons[index] = maxf(_aprons[index], SKIRT * much)
			elif world.level_at(near) == low + 1 and _aprons[index] <= 0.0:
				_aprons[index] = -SHOULDER * much
	for cell in Town.cells_in(near_area):
		if _stairs.has(cell) or world.terrain_at(cell) == WorldMap.Terrain.SLOPE:
			for near in Neighborhoods.around(cell):
				if area.has_point(near):
					_aprons[near.y * _size.x + near.x] = 0.0
	for brook in _soils.brooks:
		for point in brook.points:
			for near in Neighborhoods.around(Vector2i(point.round())):
				if area.has_point(near):
					_aprons[near.y * _size.x + near.x] = 0.0
	var changed: Array[Vector2i] = []
	if before.size() == _aprons.size():
		for cell in Town.cells_in(area):
			if before[cell.y * _size.x + cell.x] != _aprons[cell.y * _size.x + cell.x]:
				_add_around(cell, changed)
	return changed


## ลอนไม่ขึ้นกับแผนที่ โลกใบใหญ่คิดครั้งเดียวต่อการเปิดเกม คิดล่วงหน้าระหว่างปั้นแผ่นดินได้
static var _kept_waves := PackedFloat32Array()


static func wide_waves(map_size: Vector2i) -> PackedFloat32Array:
	if _kept_waves.size() != (map_size.x * STEPS + 1) * (map_size.y * STEPS + 1):
		_kept_waves = _make_waves(map_size)
	return _kept_waves


static func _make_waves(map_size: Vector2i) -> PackedFloat32Array:
	var small := FastNoiseLite.new()
	small.seed = 71
	small.frequency = SMALL_OFTEN
	small.fractal_type = FastNoiseLite.FRACTAL_NONE
	var broad := FastNoiseLite.new()
	broad.seed = 72
	broad.frequency = BROAD_OFTEN
	broad.fractal_type = FastNoiseLite.FRACTAL_NONE
	var across := map_size.x * STEPS + 1
	var high := map_size.y * STEPS + 1
	var rows: Array[PackedFloat32Array] = []
	rows.resize(WideFields.bands(high, WideFields.BAND * STEPS))
	WideFields.each(rows.size(), func(band: int) -> void:
		var from := band * WideFields.BAND * STEPS
		var row := PackedFloat32Array()
		row.resize((mini(from + WideFields.BAND * STEPS, high) - from) * across)
		for i in row.size():
			var at := Vector2(i % across, from + i / across) / STEPS
			row[i] = LIFT + small.get_noise_2dv(at) * SMALL + broad.get_noise_2dv(at) * BROAD
		rows[band] = row)
	var waves := PackedFloat32Array()
	for row in rows:
		waves.append_array(row)
	return waves


## ลอนแรงแค่ไหนในแต่ละช่อง ริมน้ำ ริมผา และริมลำธารราบลง คืนช่องที่เปลี่ยน
func _find_lifts(area := Rect2i(Vector2i.ZERO, _size)) -> Array[Vector2i]:
	var before := _lifts
	_lifts = _emptied(before, area)
	for cell in Town.cells_in(area):
		_lifts[cell.y * _size.x + cell.x] = 0.0 if _town.world.is_water(cell) else smoothstep(FROM_WATER.x, FROM_WATER.y, _soils.water_near(cell)) * smoothstep(FROM_CLIFF.x, FROM_CLIFF.y, _soils.cliff_near(cell))
	for brook in _soils.brooks:
		var last := Vector2i.MAX
		for point in brook.points:
			var middle := Vector2i(point.round())
			if middle == last:
				continue
			last = middle
			for cell in Town.cells_in(Rect2i(middle, Vector2i.ONE).grow(2)):
				if area.has_point(cell):
					var index := cell.y * _size.x + cell.x
					_lifts[index] = minf(_lifts[index], smoothstep(0.9, 3.2, Vector2(cell - middle).length()) * 0.8)
	var changed: Array[Vector2i] = []
	if before.size() == _lifts.size():
		for cell in Town.cells_in(area):
			if before[cell.y * _size.x + cell.x] != _lifts[cell.y * _size.x + cell.x]:
				_add_around(cell, changed)
	return changed


## อาคารที่โมเดลมีลานในตัวยืนบนลานราบ บ้านในย่านยืนตามพื้นได้เองจึงไม่ต้องปรับ
func _find_lots() -> Array[Vector2i]:
	var before := _lots
	_lots = {}
	for building: Building in _town.buildings.values():
		if _town.site_of(building):
			continue
		var cells := building.cells()
		if building.type == BuildingTypes.RAMPART:
			# แนวยาวยืนตามพื้น ราบเฉพาะใต้ประตู
			cells = building.passage + cells.filter(func(cell: Vector2i) -> bool: return absf(Ramparts.inside(building, cell).x) <= GATE_LOT)
		var sum := 0.0
		for cell in cells:
			sum += _roll_at((cell.y * STEPS + STEPS / 2) * _across + cell.x * STEPS + STEPS / 2, _lifts[cell.y * _size.x + cell.x])
		for cell in cells:
			_lots[cell] = maxf(sum / cells.size(), 0.0)
	var changed: Array[Vector2i] = []
	for cell in before.merged(_lots):
		if before.get(cell, -1.0) != _lots.get(cell, -1.0):
			_add_around(cell, changed)
	return changed


## สำเนาของค่าต่อช่องที่ล้างเฉพาะใน area
func _emptied(before: PackedFloat32Array, area: Rect2i) -> PackedFloat32Array:
	var made := before.duplicate()
	made.resize(_size.x * _size.y)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			made[y * _size.x + x] = 0.0
	return made


func _add_around(cell: Vector2i, cells: Array[Vector2i]) -> void:
	for near in Neighborhoods.around(cell):
		if _town.world.in_bounds(near):
			cells.append(near)
	cells.append(cell)


func _roll_at(index: int, lift: float) -> float:
	return lift * maxf(_waves[index], LOWEST)


## ค่าต่อช่องเกลี่ยเป็นค่าต่อจุดแบบ B-spline เฉพาะจุดใน box คิดทีละแกนจึงเร็ว
func _spread(value_at: Callable, box: Rect2i) -> PackedFloat32Array:
	var from := Vector2i((Vector2(box.position - Vector2i.ONE * (STEPS / 2)) / STEPS).floor()) - Vector2i.ONE
	var to := Vector2i((Vector2(box.end - Vector2i.ONE * (STEPS / 2)) / STEPS).floor()) + Vector2i.ONE * 3
	var wide := to.x - from.x
	var values := PackedFloat32Array()
	values.resize(wide * (to.y - from.y))
	for y in to.y - from.y:
		for x in wide:
			values[y * wide + x] = value_at.call((from + Vector2i(x, y)).clamp(Vector2i.ZERO, _size - Vector2i.ONE))
	var rows := PackedFloat32Array()
	rows.resize(box.size.x * (to.y - from.y))
	for x in box.size.x:
		var at := box.position.x + x - STEPS / 2
		var cell := floori(float(at) / STEPS)
		var w := _weights[at - cell * STEPS]
		var first := cell - 1 - from.x
		for y in to.y - from.y:
			var i := y * wide + first
			rows[y * box.size.x + x] = values[i] * w[0] + values[i + 1] * w[1] + values[i + 2] * w[2] + values[i + 3] * w[3]
	var spots := PackedFloat32Array()
	spots.resize(box.size.x * box.size.y)
	for y in box.size.y:
		var at := box.position.y + y - STEPS / 2
		var cell := floori(float(at) / STEPS)
		var w := _weights[at - cell * STEPS]
		var i := (cell - 1 - from.y) * box.size.x
		for x in box.size.x:
			spots[y * box.size.x + x] = rows[i + x] * w[0] + rows[i + box.size.x + x] * w[1] + rows[i + box.size.x * 2 + x] * w[2] + rows[i + box.size.x * 3 + x] * w[3]
	return spots


## มีค่าที่ไม่ใช่ศูนย์ในช่องที่กรอบนี้ใช้ไหม
func _has_any(values: PackedFloat32Array, box: Rect2i) -> bool:
	var area := Rect2i(box.position / STEPS, box.size / STEPS + Vector2i.ONE).grow(3).intersection(Rect2i(Vector2i.ZERO, _size))
	for y in range(area.position.y, area.end.y):
		for i in range(y * _size.x + area.position.x, y * _size.x + area.end.x):
			if values[i] != 0.0:
				return true
	return false


func _raise_swell(box: Rect2i) -> void:
	var lift := _spread(func(cell: Vector2i) -> float: return _lifts[cell.y * _size.x + cell.x], box)
	# ห่างหาดและห่างผาสองค่านี้เป็นศูนย์ทั้งกรอบ ไม่ต้องเกลี่ย
	var has_dips := _has_any(_dips, box)
	var has_aprons := _has_any(_aprons, box)
	var dip := _spread(func(cell: Vector2i) -> float: return _dips[cell.y * _size.x + cell.x], box) if has_dips else PackedFloat32Array()
	var apron := _spread(func(cell: Vector2i) -> float: return _aprons[cell.y * _size.x + cell.x], box) if has_aprons else PackedFloat32Array()
	var has_lots := _lots.keys().any(func(cell: Vector2i) -> bool: return box.grow(STEPS * 2).has_point(cell * STEPS))
	var share := PackedFloat32Array()
	var level := PackedFloat32Array()
	if not has_lots and not has_dips and not has_aprons:
		for y in box.size.y:
			var index := (box.position.y + y) * _across + box.position.x
			for i in range(y * box.size.x, (y + 1) * box.size.x):
				var rise := lift[i] * maxf(_waves[index], LOWEST)
				_swell[index] = rise
				_heights[index] += rise
				index += 1
		return
	if not has_dips:
		dip.resize(lift.size())
	if not has_aprons:
		apron.resize(lift.size())
	if has_lots:
		share = _spread(func(cell: Vector2i) -> float: return 1.0 if _lots.has(cell) else 0.0, box)
		level = _spread(func(cell: Vector2i) -> float: return _lots.get(cell, 0.0), box)
	for y in box.size.y:
		for x in box.size.x:
			var i := y * box.size.x + x
			var index := (box.position.y + y) * _across + box.position.x + x
			# ริมหาดลอนแบนลงด้วย พื้นจึงค่อยๆ ลาดจากทุ่งถึงน้ำเป็นผืนเดียว ไม่มีสัน
			var high := _roll_at(index, lift[i]) * (1.0 - dip[i] * BEACH_CALM) - dip[i] * BEACH_DIP + apron[i]
			if has_lots and share[i] > 0.0:
				# ลานราบเต็มผืนอาคาร แล้วลาดกลับไปหาลอนภายในช่องเดียว
				# ริมหาดลานแคบแค่พอดีตัวอาคาร หาดจึงลาดต่อได้
				high = lerpf(high, level[i] / share[i], smoothstep(lerpf(0.02, 0.12, dip[i]), lerpf(0.24, 0.46, dip[i]), share[i]))
			_swell[index] = high
			_heights[index] += high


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
	if _town.has_ramps:
		return
	for cell in _town.road_cells():
		if _town.is_stairs(cell):
			_stairs[cell] = true


## คิดความสูงของช่องใน area ใหม่ จุดบนขอบของ area เป็นของช่องข้างนอกด้วยจึงคงไว้
func _shape(area: Rect2i) -> void:
	var world := _town.world
	if world.is_vast() and area.size == _size:
		_shape_wide()
		return
	# ขอบแผนที่มีขอบเผื่อรอบนอกด้วย
	var known := Rect2i(Vector2i.ZERO, _size).grow(PAD).intersection(area.grow(PAD))
	for y in range(known.position.y, known.end.y):
		for x in range(known.position.x, known.end.x):
			var cell := Vector2i(x, y)
			_levels[(y + PAD) * _wide + x + PAD] = world.level_at(cell)
			var terrain := world.terrain_at(cell) if world.in_bounds(cell) else WorldMap.Terrain.WATER
			_faces[(y + PAD) * _wide + x + PAD] = 2 if terrain == WorldMap.Terrain.PEAK else int(terrain == WorldMap.Terrain.CLIFF or terrain == WorldMap.Terrain.SLOPE)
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
				_crags[index * 2] = 0
				_crags[index * 2 + 1] = 0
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
	_crags_shown = _crags.duplicate()
	_tell_crags()


## ปั้นพื้นเปล่าของโลกใบใหญ่ แบ่งเป็นแถบทำพร้อมกันหลายแกน แถบคู่ก่อนแถบคี่ เพราะแถบติดกันใช้จุดตรงรอยต่อร่วมกัน
func _shape_wide() -> void:
	var world := _town.world
	rockiness(Vector2.ZERO)
	WideFields.rows(_size.y + PAD * 2, func(from: int, to: int) -> void:
		for y in range(from, to):
			for x in _wide:
				var cell := Vector2i(x - PAD, y - PAD)
				var terrain := world.terrain_at(cell)
				_levels[y * _wide + x] = world.level_at(cell)
				_faces[y * _wide + x] = 2 if terrain == WorldMap.Terrain.PEAK else int(terrain == WorldMap.Terrain.CLIFF or terrain == WorldMap.Terrain.SLOPE))
	var kept := _heights
	_heights = _bare
	# ให้ _heights เป็นเจ้าของคนเดียว เขียนพร้อมกันหลายแกนได้โดยไม่ถูกทำสำเนา
	_bare = PackedFloat32Array()
	var count := WideFields.bands(_size.y)
	for lay: Callable in [_lay_flats, _lay_ramps, _lay_cliffs]:
		for odd in 2:
			WideFields.each((count + 1 - odd) / 2, func(i: int) -> void:
				var band := i * 2 + odd
				lay.call(band * WideFields.BAND, mini((band + 1) * WideFields.BAND, _size.y)))
	WideFields.rows(_size.y * STEPS + 1, func(from: int, to: int) -> void:
		for i in range(from * _across, to * _across):
			_heights[i] *= RISE, WideFields.BAND * STEPS)
	_bare = _heights
	_heights = kept
	_crags_shown = WideFields.own(_crags)
	_tell_crags()


func _lay_flats(from: int, to: int) -> void:
	for y in range(from, to):
		for x in _size.x:
			var at := (y + PAD) * _wide + x + PAD
			if _faces[at] == 0:
				_lay_flat(Vector2i(x, y), _levels[at])


func _lay_ramps(from: int, to: int) -> void:
	for y in range(from, to):
		for x in _size.x:
			var kind := _faces[(y + PAD) * _wide + x + PAD]
			if kind == 1 and _town.world.terrain_at(Vector2i(x, y)) == WorldMap.Terrain.SLOPE:
				_lay_ramp(Vector2i(x, y))
	for y in range(from, to):
		for x in _size.x:
			if _faces[(y + PAD) * _wide + x + PAD] == 2:
				_raise_peak(Vector2i(x, y))


func _lay_cliffs(from: int, to: int) -> void:
	for y in range(from, to):
		for x in _size.x:
			if _faces[(y + PAD) * _wide + x + PAD] == 1 and _town.world.terrain_at(Vector2i(x, y)) == WorldMap.Terrain.CLIFF:
				_lay_cliff(Vector2i(x, y))


func _tell_crags() -> void:
	var image := Image.create_from_data(_across, _size.y * STEPS + 1, false, Image.FORMAT_RG8, _crags_shown)
	if crags:
		crags.update(image)
	else:
		crags = ImageTexture.create_from_image(image)


## วางเนินเตี้ยและร่องลำธารบนที่ราบ cells คือช่องที่เปลี่ยน ว่างคือทั้งแผนที่
func settle(cells: Array[Vector2i] = []) -> void:
	var whole := Rect2i(Vector2i.ZERO, _size * STEPS + Vector2i.ONE)
	var box := whole
	if not cells.is_empty():
		box = Rect2i(cells[0], Vector2i.ZERO)
		for cell in cells:
			box = box.expand(cell)
		box = Rect2i((box.position - Vector2i.ONE) * STEPS, (box.size + Vector2i.ONE * 3) * STEPS).intersection(whole)
	_grow_old(box)
	if not _is_bedding:
		var land := Rect2i(box.position / STEPS, box.size / STEPS + Vector2i.ONE)
		_unbedded = _unbedded.merge(land) if _unbedded.has_area() else land
	if box == whole and _town.world.is_vast():
		_settle_wide()
	else:
		if box == whole:
			_heights = _bare.duplicate()
		top = maxf(top, _settle_box(box, box == whole))
	_draw_heights(box)
	if not _holds_back:
		show_changes()


## เนินเตี้ยและลำธารที่แตะแต่ละผืนกว้าง GROUP ช่อง โลกใบใหญ่มีเป็นพัน ไล่ดูทั้งหมดทุกผืนช้า
const GROUP := 16
var _knolls_in: Dictionary[Vector2i, Array] = {}
var _brooks_in: Dictionary[Vector2i, Array] = {}


func _group_soils() -> void:
	_knolls_in.clear()
	_brooks_in.clear()
	for knoll in _soils.knolls:
		_join_group(_knolls_in, Rect2(knoll.middle, Vector2.ZERO).grow(knoll.reach + 1.5), knoll)
	for brook in _soils.brooks:
		var box := Rect2(brook.points[0], Vector2.ZERO)
		for point in brook.points:
			box = box.expand(point)
		_join_group(_brooks_in, box.grow(Soils.BANK + 1.5), brook)


static func _join_group(groups: Dictionary[Vector2i, Array], box: Rect2, thing: Variant) -> void:
	for y in range(floori(box.position.y / GROUP), floori(box.end.y / GROUP) + 1):
		for x in range(floori(box.position.x / GROUP), floori(box.end.x / GROUP) + 1):
			groups.get_or_add(Vector2i(x, y), []).append(thing)


## ทั้งโลกใบใหญ่ ผืนละ GROUP ช่องพร้อมกันหลายแกน
func _settle_wide() -> void:
	_group_soils()
	_heights = WideFields.own(_bare)
	_land.resize(_bare.size())
	_crags_shown = WideFields.own(_crags)
	var high := _size.y * STEPS + 1
	const BLOCK := GROUP * STEPS
	var wide := WideFields.bands(_across, BLOCK)
	var tops := PackedFloat32Array()
	tops.resize(wide * WideFields.bands(high, BLOCK))
	WideFields.each(tops.size(), func(i: int) -> void:
		var box := Rect2i(Vector2i(i % wide, i / wide) * BLOCK, Vector2i(BLOCK, BLOCK)).intersection(Rect2i(0, 0, _across, high))
		# กลางทะเลพื้นเป็นศูนย์ทั้งผืน
		if not _is_open_sea(Rect2i(box.position / STEPS, box.size / STEPS + Vector2i.ONE).grow(5)):
			tops[i] = _settle_box(box, true))
	if _town.has_ramps and _beds.is_empty():
		_land = _heights.duplicate()
	top = 0.0
	for one in tops:
		top = maxf(top, one)


func _is_open_sea(area: Rect2i) -> bool:
	area = area.intersection(Rect2i(Vector2i.ZERO, _size))
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if _town.world.terrain_at(Vector2i(x, y)) != WorldMap.Terrain.WATER:
				return false
	return true


## คืนความสูงของจุดที่สูงสุดในกรอบ is_bare คือ _heights ในกรอบเป็นพื้นเปล่าอยู่แล้ว
func _settle_box(box: Rect2i, is_bare: bool) -> float:
	if not is_bare:
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				_heights[y * _across + x] = _bare[y * _across + x]
	if _soils:
		_raise_swell(box)
		# ผืนเดียวพอดีของโลกใบใหญ่ใช้รายชื่อของผืนนั้น
		var group := box.position / STEPS / GROUP
		var is_group := is_bare and _town.world.is_vast()
		for knoll: Soils.Knoll in _knolls_in.get(group, []) if is_group else _soils.knolls:
			if not knoll.is_levelled:
				_raise_knoll(knoll, box)
		for brook: Brooks.Brook in _brooks_in.get(group, []) if is_group else _soils.brooks:
			_dig(brook, box)
	if not (is_bare and _town.world.is_vast() and _beds.is_empty()):
		_lay_beds(box)
	# เนินที่ลดลงแล้วไม่ต้องลด top ใช้แค่เริ่มหาจุดที่เมาส์ชี้
	var highest := 0.0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			highest = maxf(highest, _heights[y * _across + x])
	return highest


## เขียนความสูงใน box ลงภาพ ที่เหลือของภาพคงเดิม
func _draw_heights(box: Rect2i) -> void:
	if _shown == null:
		_shown = Image.create_empty(_across, _size.y * STEPS + 1, false, Image.FORMAT_RH)
	var rows := _heights
	if box.size.x < _across:
		rows = PackedFloat32Array()
		for y in range(box.position.y, box.end.y):
			rows.append_array(_heights.slice(y * _across + box.position.x, y * _across + box.end.x))
	else:
		box = Rect2i(0, 0, _across, _size.y * STEPS + 1)
	var part := Image.create_from_data(box.size.x, box.size.y, false, Image.FORMAT_RF, rows.to_byte_array())
	part.convert(Image.FORMAT_RH)
	_shown.blit_rect(part, Rect2i(Vector2i.ZERO, box.size), box.position)
	_has_news = true


## ส่งภาพที่เปลี่ยนให้การ์ดจอครั้งเดียว hold_back() ไว้ก่อนเมื่อจะปรับพื้นหลายที่ติดกัน
func show_changes() -> void:
	_holds_back = false
	if _has_crags:
		_has_crags = false
		_tell_crags()
	if not _has_news:
		return
	_has_news = false
	if texture:
		texture.update(_shown)
	else:
		texture = ImageTexture.create_from_image(_shown)


func hold_back() -> void:
	_holds_back = true


## box หน่วยเป็นจุดของตาราง เผื่อขอบไว้หนึ่งช่องเพราะช่องข้างๆ ใช้จุดร่วมกัน
func _grow_old(box: Rect2i) -> void:
	age += 1
	var area := Rect2i(box.position / STEPS, box.size / STEPS + Vector2i.ONE).grow(1)
	var from := Vector2i((Vector2(area.position) / AGE_AREA).floor())
	var to := Vector2i((Vector2(area.end) / AGE_AREA).floor())
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			_ages[Vector2i(x, y)] = age


func age_at(cell: Vector2i) -> int:
	return _ages.get(Vector2i(floori(cell.x / AGE_AREA), floori(cell.y / AGE_AREA)), 0)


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


func _dig(brook: Brooks.Brook, within: Rect2i) -> void:
	# ปากน้ำตกอยู่ในช่องหน้าผา ขอบดินตรงนั้นต้องเว้าลงด้วย ไม่งั้นขวางทางน้ำ
	var lip := 0.0
	var foot := 0.0
	var mouth := Vector2.ZERO
	if brook.fall >= 0:
		var before := (brook.points[0] + Vector2(0.5, 0.5)) * STEPS
		lip = _bare[roundi(before.y) * _across + roundi(before.x)]
		foot = lip - RISE
		mouth = brook.points[brook.fall]
	for i in brook.points.size():
		if brook.covered[i]:
			continue
		var point := brook.points[i]
		var deep := Soils.DEEP * brook.strength(i)
		var box := _near(point, Soils.BANK, within)
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				var index := y * _across + x
				var at := Vector2(x, y) / STEPS - Vector2(0.5, 0.5)
				var far := point.distance_to(at)
				if _kinds[index] == 0 and brook.fall >= 0 and i > brook.fall:
					# ร่องใต้น้ำตก เว้าเข้าไปในไหล่ผาถึงระดับพื้นล่าง
					if (at - mouth).dot(brook.out) > 0.06:
						_heights[index] = minf(_heights[index], lerpf(_heights[index], foot - deep, smoothstep(Soils.BANK, Soils.BANK * 0.5, far)))
					continue
				var is_lip := _kinds[index] == 0 and i <= brook.fall
				if _kinds[index] == 1 or is_lip:
					_heights[index] = minf(_heights[index], (lip if is_lip else _bare[index] + _swell[index]) - deep * smoothstep(Soils.BANK, Soils.BANK * 0.35, far))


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


## ระดับเฉลี่ยแบบ B-spline ของช่องรอบจุด
func _smooth_level(x: int, y: int) -> float:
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
			sum += _levels[row * _wide + clampi(cell_x - 1 + i, -PAD, _size.x + PAD - 1) + PAD] * across[i] * down[j]
	return sum


## ระยะถึงที่ราบหรือน้ำที่ใกล้ที่สุดเป็นช่อง กับระดับของช่องนั้น at หน่วยเป็นช่อง
func _nearest_plain(at: Vector2) -> Vector2:
	var middle := Vector2i(at.round())
	var best := Vector2(PEAK_FOOT * PEAK_FOOT, 0.0)
	var reach := ceili(PEAK_FOOT)
	for y in range(maxi(middle.y - reach, -PAD), mini(middle.y + reach, _size.y + PAD - 1) + 1):
		var off_y := maxf(absf(at.y - y) - 0.5, 0.0)
		for x in range(maxi(middle.x - reach, -PAD), mini(middle.x + reach, _size.x + PAD - 1) + 1):
			var off_x := maxf(absf(at.x - x) - 0.5, 0.0)
			var far := off_x * off_x + off_y * off_y
			var index := (y + PAD) * _wide + x + PAD
			if _faces[index] < 2 and (far < best.x or (far == best.x and _levels[index] < best.y)):
				best = Vector2(far, _levels[index])
	return Vector2(sqrt(best.x), best.y)


## รอบช่องนี้เป็นภูเขาไกลเกินระยะตีนเขาทุกด้าน
func _is_deep_peak(cell: Vector2i) -> bool:
	const REACH_OUT := 3
	if cell.x < REACH_OUT or cell.y < REACH_OUT or cell.x >= _size.x - REACH_OUT or cell.y >= _size.y - REACH_OUT:
		return false
	for y in range(cell.y - REACH_OUT, cell.y + REACH_OUT + 1):
		for x in range(cell.x - REACH_OUT, cell.x + REACH_OUT + 1):
			if _faces[(y + PAD) * _wide + x + PAD] < 2:
				return false
	return true


func _raise_peak(cell: Vector2i) -> void:
	var is_deep := _is_deep_peak(cell)
	for y in STEPS + 1:
		for x in STEPS + 1:
			var index := (cell.y * STEPS + y) * _across + cell.x * STEPS + x
			if _kinds[index] != 0:
				continue
			var at := Vector2(cell) + Vector2(x, y) / STEPS - Vector2(0.5, 0.5)
			var height := _smooth_level(cell.x * STEPS + x, cell.y * STEPS + y)
			# สันกับร่องใหญ่ไม่กี่สัน ชัดขึ้นเมื่อสูงขึ้น ผิวเป็นก้อนมน
			var much := clampf((height - 1.8) * 0.42, 0.0, 1.7)
			height += _ridges.get_noise_2dv(at) * much + _ribs.get_noise_2dv(at * 1.1) * much * 0.22 + 0.2
			# ตีนเขาผายออกหาที่ราบ ไม่ตั้งขึ้นจากพื้นทันที
			var foot := Vector2(PEAK_FOOT, 0.0) if is_deep else _nearest_plain(at)
			var rise := clampf(foot.x / PEAK_FOOT, 0.0, 1.0)
			height = lerpf(foot.y, maxf(height, foot.y + rise), rise * (0.55 + 0.45 * rise))
			_heights[index] = height
			_kinds[index] = 3


## จุดของตารางลงมาจากที่สูงระดับ level ไกลแค่ไหน 0 ชิดที่สูง 1 ชิดที่ต่ำ คิดจากระยะถึงช่องที่ใกล้ที่สุดของสองฝั่ง
func _fall(level: int, x: int, y: int) -> float:
	var at_x := x / float(STEPS) - 0.5
	var at_y := y / float(STEPS) - 0.5
	var near_x := roundi(at_x)
	var near_y := roundi(at_y)
	var high := (LOOK - 0.5) * (LOOK - 0.5)
	var low := high
	for cell_y in range(maxi(near_y - LOOK, -PAD), mini(near_y + LOOK, _size.y + PAD - 1) + 1):
		var off_y := maxf(absf(at_y - cell_y) - 0.5, 0.0)
		for cell_x in range(maxi(near_x - LOOK, -PAD), mini(near_x + LOOK, _size.x + PAD - 1) + 1):
			var off_x := maxf(absf(at_x - cell_x) - 0.5, 0.0)
			var far := off_x * off_x + off_y * off_y
			if far >= high and far >= low:
				continue
			var index := (cell_y + PAD) * _wide + cell_x + PAD
			if _levels[index] >= level:
				high = minf(high, far)
			elif _faces[index] != 1 or _levels[index] < level - 1:
				low = minf(low, far)
	if high <= 0.0:
		return 0.0
	return sqrt(high) / (sqrt(high) + sqrt(low))


## _fall ที่แกว่งแล้ว ปลายสองข้างคงที่จึงต่อกับที่ราบสนิท
func _swayed_fall(level: int, x: int, y: int, rocky: float) -> float:
	var fall := _fall(level, x, y)
	var room := 4.0 * fall * (1.0 - fall)
	var at := Vector2(x, y) / STEPS + Vector2(level * 40.0, 0.0)
	return clampf(fall + room * (_wobble.get_noise_2dv(at) * SWAY + _ribs.get_noise_2dv(at) * lerpf(RIBS.x, RIBS.y, rocky)), 0.0, 1.0)


## บวกคือบนขอบผา ลบคือพ้นขอบออกมา
func _over_brink(level: int, x: int, y: int) -> float:
	return 0.5 - _swayed_fall(level, x, y, rockiness(Vector2(x, y) / STEPS))


## 1 ช่วงของขอบผาที่เป็นหน้าหิน 0 เป็นตลิ่งหญ้า point หน่วยเป็นช่อง
static func rockiness(point: Vector2) -> float:
	if _banks == null:
		_banks = FastNoiseLite.new()
		_banks.seed = 8
		_banks.frequency = 0.075
	return smoothstep(-0.13, -0.08, _banks.get_noise_2dv(point))


## ไหล่มนที่ขอบบน ลาดลงเต็มช่อง แล้วผายออกที่ตีนผา หน้าหินเป็นก้อนใหญ่มีสันมีร่อง
func _lay_cliff(cell: Vector2i) -> void:
	var low := _town.world.level_at(cell)
	for y in range(cell.y * STEPS, (cell.y + 1) * STEPS + 1):
		for x in range(cell.x * STEPS, (cell.x + 1) * STEPS + 1):
			var index := y * _across + x
			var at := Vector2(x, y) / STEPS
			var rocky := rockiness(at)
			if _kinds[index] != 0:
				# ขอบที่ใช้ร่วมกับที่ราบ หินไล่หายไปตรงนี้
				_crags[index * 2] = maxi(_crags[index * 2], int(rocky * 120.0))
				_crags[index * 2 + 1] = maxi(_crags[index * 2 + 1], int(_fall(low + 1, x, y) * 255.0))
				continue
			var fall := _swayed_fall(low + 1, x, y, rocky)
			var slope := lerpf(1.0 - fall, 1.0 - smoothstep(0.0, 1.0, fall), 0.62)
			slope += LUMPS * rocky * 4.0 * fall * (1.0 - fall) * _ribs.get_noise_2d(at.x * 2.1 + 300.0, at.y * 2.1)
			_heights[index] = maxf(_heights[index], low + slope)
			_crags[index * 2] = int(rocky * 255.0)
			_crags[index * 2 + 1] = int(fall * 255.0)


## เส้นขอบผาทุกเส้น จุดเป็นหน่วยช่อง ด้านต่ำอยู่ทางซ้ายมือของทิศเดิน (y, -x) ของทิศเดิน
## สองจุดติดกันห่างกันไม่เกินครึ่งช่อง
func brinks(area := Rect2i(Vector2i.ZERO, _size)) -> Array[PackedVector2Array]:
	var world := _town.world
	var next: Dictionary[Vector2i, Vector2i] = {}
	for cell in Town.cells_in(area):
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
