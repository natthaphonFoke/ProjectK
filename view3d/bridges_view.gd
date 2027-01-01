class_name BridgesView
extends Node3D
## สะพานไม้โค้ง ท่าเรือ และขอบไม้ของทางดิน ตามเส้นที่ผู้เล่นลาก (RoadLine) ข้ามน้ำกว้างยิ่งโก่งสูงจนเรือลอดได้
## คนเดินบนพื้นสะพานจริง ความสูงอยู่ใน Grid3D.decks

const FINE := 0.1
## พื้นสะพานเริ่มบนฝั่งก่อนถึงน้ำกี่ช่อง
const LEAD := 0.62
## โก่งกี่ส่วนของความยาวที่เกิน SHORT หน่วยเป็นหน่วยของฉาก
const ARCH := 0.13
const SHORT := 2.4
const HIGHEST := 1.75
const LOW := 0.12
const PLANK := 0.165
## กว้างราวหนึ่งคนครึ่ง ราวสูงครึ่งตัวคน
const HALF := 0.55
const RAIL := 0.43
const POST_EVERY := 0.85
const PILE_EVERY := 2.4
const BED := -1.9
const SEEN := 260.0
## เรือที่ผูกข้างท่าหนึ่งแห่งไม่เกินกี่ลำ
const BOATS := 4
const CARGO: Array[Color] = [Color(0.72, 0.50, 0.12), Color(0.16, 0.42, 0.18), Color(0.12, 0.20, 0.36), Color(0.42, 0.28, 0.58), Color(0.62, 0.55, 0.42)]
const WOOD := Color(0.84, 0.84, 0.86)
const OLD := Color(0.88, 0.96, 0.96)

var _sim: Simulation
## สะพานของแต่ละเส้น null ถ้าไม่ข้ามน้ำ
var _bridges: Dictionary[RoadLine, MeshInstance3D] = {}
## ชิ้นที่ผู้เล่นเห็นของแต่ละเส้น คือสะพาน หรือผืนทางที่เส้นนั้นอยู่ (PavingView)
var _spans: Dictionary[RoadLine, MeshInstance3D] = {}
## ผืนของทางที่วางตามช่อง
var _grid_planks: MeshInstance3D
var _others: Array[RoadLine] = []
var _paving := PavingView.new()
## กรอบของช่องที่พื้นเปลี่ยนความสูงตั้งแต่วาดครั้งก่อน ว่างคือทั้งแผนที่
var _touched := Rect2i()
## เรือของเส้นที่กำลังสร้าง [ชิ้น, ที่จอด]
var _boats: Array = []


## พื้นสะพานหนึ่งแห่ง
class Deck:
	var points := PackedVector3Array()
	var half := HALF
	var is_pier := false

	## ความสูงของพื้นที่จุดนี้ -INF คือไม่ได้อยู่บนสะพาน
	func height_at(place: Vector2) -> float:
		var best := INF
		var high := -INF
		for i in range(1, points.size()):
			var a := Vector2(points[i - 1].x, points[i - 1].z)
			var way := Vector2(points[i].x, points[i].z) - a
			var part := clampf((place - a).dot(way) / way.length_squared(), 0.0, 1.0)
			var far := (a + way * part).distance_to(place)
			if far < best:
				best = far
				high = lerpf(points[i - 1].y, points[i].y, part)
		return high if best <= half + 0.35 else -INF


func setup(sim: Simulation) -> void:
	_sim = sim
	add_child(_paving, false, Node.INTERNAL_MODE_BACK)
	_paving.setup(sim)
	refresh()
	_paving.is_patient = true


## พื้นใต้ทางเปลี่ยนความสูง สร้างสะพาน ขอบไม้ และทางเดินไม้ใหม่ทั้งหมด
## บอกช่องที่เปลี่ยนผ่าน touch() ไว้ก่อน จะสร้างใหม่เฉพาะสะพานแถวนั้น ขอบทางดูเองจากความสูงของพื้น (PavingView)
func reshape() -> void:
	for line: RoadLine in _bridges.keys():
		if _touched.has_area() and not line.box.intersects(Rect2(_touched)):
			continue
		if _bridges[line]:
			_bridges[line].queue_free()
		_bridges.erase(line)
		_others.erase(line)
	if not _touched.has_area():
		_paving.clear()
	_touched = Rect2i()
	refresh()


func touch(cells: Array[Vector2i]) -> void:
	for cell in cells:
		var near := Rect2i(cell, Vector2i.ONE).grow(2)
		_touched = _touched.merge(near) if _touched.has_area() else near


## ขอบทางที่ยังปูไม่เสร็จ ปูต่ออีกนิด คืนจริงเมื่อยังเหลือ
func carry_on() -> bool:
	return _paving.carry_on()


## ทางไม้ตรงช่องเหล่านี้กำลังจะเปลี่ยนเป็นทางแบบอื่น ซ่อนไว้ก่อน
func cover(cells: Dictionary[Vector2i, bool]) -> void:
	if cells != _paving.covered:
		_paving.covered = cells
		_paving.refresh()


## เรียกเมื่อเมืองเปลี่ยน สร้างใหม่เฉพาะเส้นที่เปลี่ยน
func refresh() -> void:
	var lines := _sim.town.lines
	if lines != _others:
		# ราวของสะพานเว้นตรงที่ทางอื่นมาต่อ จึงสร้างเส้นที่อยู่ใกล้เส้นที่เปลี่ยนด้วย
		var changed: Array[RoadLine] = []
		for line in lines + _others:
			if line not in lines or line not in _others:
				changed.append(line)
		for line: RoadLine in _bridges.keys():
			if line not in lines or changed.any(func(other: RoadLine) -> bool: return other.box.intersects(line.box)):
				if _bridges[line]:
					_bridges[line].queue_free()
				_bridges.erase(line)
		_others = lines.duplicate()
		Grid3D.decks.clear()
		for line in lines:
			var decks := _decks_of(line)
			for deck in decks:
				for point in deck.points:
					for cell in Town.cells_in(Rect2i(Grid3D.to_cell(point), Vector2i.ONE).grow(1)):
						var here: Array = Grid3D.decks.get_or_add(cell, [])
						if deck not in here:
							here.append(deck)
			if not _bridges.has(line):
				_bridges[line] = _build(line, decks)
	_paving.refresh()
	_spans.clear()
	for line in lines:
		_spans[line] = _bridges[line] if _bridges.get(line) else _paving.patch_of(line)
	_grid_planks = _paving.old_patch()


## ช่วงของเส้นที่อยู่เหนือน้ำ รวมชายฝั่งสองข้าง
func _decks_of(line: RoadLine) -> Array[Deck]:
	var town := _sim.town
	var fine := RoadLine.even(line.points, FINE)
	var is_wet := func(i: int) -> bool: return town.is_water(Vector2i(fine[i].round()))
	var found: Array[Deck] = []
	var lead := roundi(LEAD / FINE)
	var i := 0
	while i < fine.size():
		if not is_wet.call(i):
			i += 1
			continue
		var first := i
		var last := i
		# เกาะเล็กกว่าชายฝั่งสองข้างอยู่ใต้สะพานเดียวกัน
		while i < fine.size() and i - last <= lead * 2:
			if is_wet.call(i):
				last = i
			i += 1
		var deck := Deck.new()
		deck.half = maxf(line.width * Grid3D.CELL / 2.0 - 0.45, HALF)
		var from := maxi(first - lead, 0)
		var to := mini(last + lead, fine.size() - 1)
		deck.is_pier = is_wet.call(from) or is_wet.call(to)
		var long := (to - from) * FINE * Grid3D.CELL
		var arch := 0.0 if deck.is_pier else clampf((long - SHORT) * ARCH, 0.10, HIGHEST)
		var low := Grid3D.height_at(fine[from]) if not is_wet.call(from) else 0.0
		var high := Grid3D.height_at(fine[to]) if not is_wet.call(to) else 0.0
		for k in range(from, to + 1):
			var part := float(k - from) / maxi(to - from, 1)
			var bow := 1.0 - pow(absf(part * 2.0 - 1.0), 2.2)
			deck.points.append(Vector3(fine[k].x * Grid3D.CELL, lerpf(low, high, part) + LOW + arch * bow, fine[k].y * Grid3D.CELL))
		if deck.points.size() > 2:
			found.append(deck)
	return found


func _build(line: RoadLine, decks: Array[Deck]) -> MeshInstance3D:
	var work := Carpentry.new()
	work.rng.seed = hash(line.points[0])
	for deck in decks:
		_lay(work, line, deck)
	for deck in decks:
		if deck.is_pier:
			_moor(work, deck)
	if work.is_empty():
		return null
	var span := MeshInstance3D.new()
	span.mesh = work.mesh()
	span.material_override = BuildingModels.thing_material()
	span.visibility_range_end = SEEN
	WaterMirror.hide_from(span)
	add_child(span)
	for boat: Array in _boats:
		var hull := MeshInstance3D.new()
		hull.mesh = HomeBuilder.mesh_of(boat[0])
		hull.material_override = BuildingModels.thing_material()
		hull.transform = boat[1]
		hull.visibility_range_end = SEEN
		span.add_child(hull)
	_boats.clear()
	return span


## เรือพายบรรทุกของกับเรือใบผูกอยู่ข้างท่า ตรงที่น้ำโล่งพอ
func _moor(work: Carpentry, deck: Deck) -> void:
	var rng := work.rng
	var long := 0.0
	for i in range(1, deck.points.size()):
		long += deck.points[i - 1].distance_to(deck.points[i])
	var taken := PackedVector2Array()
	var far := long - 0.5
	var side := 1.0 if rng.randf() < 0.5 else -1.0
	while far > 1.6 and taken.size() < BOATS:
		var here := _at(deck.points, far)
		var across := here[1].cross(Vector3.UP).normalized() * side
		var spot := here[0] + across * (deck.half + rng.randf_range(0.42, 0.55))
		var place := Vector2(spot.x, spot.z)
		var ends := [spot + here[1] * 1.0, spot - here[1] * 1.0, spot + across * 0.5]
		var is_free := ends.all(func(end: Vector3) -> bool: return _sim.town.is_open_water(Grid3D.to_cell(end))) and not Array(taken).any(func(other: Vector2) -> bool: return other.distance_to(place) < 2.0)
		if is_free:
			var is_sail := taken.is_empty()
			var turn := atan2(-here[1].z, here[1].x) + rng.randf_range(-0.12, 0.12) + (PI if rng.randf() < 0.5 else 0.0)
			var float_at := Transform3D(Basis(Vector3.UP, turn), Vector3(spot.x, GroundView.WATER_HEIGHT + 0.02, spot.z))
			_boats.append([&"q_sailboat" if is_sail else &"q_boat", float_at])
			if not is_sail:
				_load_boat(work, float_at)
			taken.append(place)
		side = -side
		far -= rng.randf_range(0.7, 1.3)


## หีบและห่อของสีสดในเรือ
func _load_boat(work: Carpentry, boat: Transform3D) -> void:
	var rng := work.rng
	for i in rng.randi_range(1, 3):
		var size := Vector3(rng.randf_range(0.18, 0.26), rng.randf_range(0.16, 0.26), rng.randf_range(0.16, 0.22))
		var at := boat * Vector3(-0.34 + 0.30 * i, 0.10 + size.y / 2.0, rng.randf_range(-0.05, 0.05))
		work.box(at, boat.basis.rotated(Vector3.UP, rng.randf_range(-0.3, 0.3)), size, Carpentry.Tone.CLOTH, rng.randf_range(0.8, 1.0), CARGO[rng.randi() % CARGO.size()])


## จุดบนพื้นสะพานที่ระยะ far จากต้น และทิศที่เส้นไป
static func _at(points: PackedVector3Array, far: float) -> Array[Vector3]:
	var left := far
	for i in range(1, points.size()):
		var step := points[i - 1].distance_to(points[i])
		if left <= step or i == points.size() - 1:
			return [points[i - 1].lerp(points[i], clampf(left / step, 0.0, 1.0)), (points[i] - points[i - 1]).normalized()]
		left -= step
	return [points[0], Vector3.RIGHT]


func _lay(work: Carpentry, line: RoadLine, deck: Deck) -> void:
	var rng := work.rng
	var points := deck.points
	var long := 0.0
	for i in range(1, points.size()):
		long += points[i - 1].distance_to(points[i])
	# แผ่นกระดานขวางทาง ยาวไม่เท่ากันนิดหน่อย
	var count := maxi(2, roundi(long / PLANK))
	for i in count:
		var here := _at(points, long * (i + 0.5) / count)
		var across := here[1].cross(Vector3.UP).normalized()
		var up := across.cross(here[1])
		var basis := Basis(across, up, -here[1]).rotated(up, rng.randf_range(-0.03, 0.03))
		work.box(here[0] - up * 0.035 + across * rng.randf_range(-0.03, 0.03), basis, Vector3(deck.half * 2.0 + rng.randf_range(-0.02, 0.10), 0.07, long / count * 0.90),
			Carpentry.Tone.WOOD, rng.randf_range(0.82, 1.06), WOOD)
	# คานโค้งใต้พื้นสองข้าง
	var parts := maxi(2, roundi(long / 0.55))
	for side: float in [-1.0, 1.0]:
		var before := Vector3.ZERO
		for i in parts + 1:
			var here := _at(points, long * i / parts)
			var across := here[1].cross(Vector3.UP).normalized()
			var spot := here[0] + across * side * (deck.half - 0.10) - Vector3.UP * 0.15
			if i > 0:
				work.pole(before, spot, 0.075, Carpentry.Tone.DARK, 0.95, WOOD)
			before = spot
	_add_piles(work, deck, long)
	_add_rails(work, line, deck, long)


## จุดบนเส้น 2D ที่ระยะ far จากต้น และทิศที่เส้นไป ไล่ทิศนุ่มตรงโค้ง (หน่วยเป็นช่อง)
static func _sample(points: PackedVector2Array, far: float) -> Array[Vector2]:
	var left := far
	for i in range(1, points.size()):
		var diff := points[i] - points[i - 1]
		var step := diff.length()
		if step < 0.0001:
			continue
		if left <= step or i == points.size() - 1:
			var part := clampf(left / step, 0.0, 1.0)
			var dir := diff / step
			if part < 0.5 and i > 1:
				var prev := points[i - 1] - points[i - 2]
				if prev.length_squared() > 1e-8:
					var blended := dir.lerp(prev.normalized(), 0.5 - part)
					if blended.length_squared() > 1e-6:
						dir = blended.normalized()
			elif part > 0.5 and i < points.size() - 1:
				var nxt := points[i + 1] - points[i]
				if nxt.length_squared() > 1e-8:
					var blended := dir.lerp(nxt.normalized(), part - 0.5)
					if blended.length_squared() > 1e-6:
						dir = blended.normalized()
			return [points[i - 1].lerp(points[i], part), dir]
		left -= step
	return [points[0], Vector2.RIGHT]


## เสาคู่ลงน้ำ สะพานสูงมีไม้ไขว้ค้ำ
func _add_piles(work: Carpentry, deck: Deck, long: float) -> void:
	var rng := work.rng
	var count := maxi(1, roundi(long / PILE_EVERY))
	for i in count + 1:
		var far := clampf(long * i / count, LEAD * Grid3D.CELL * 0.9, long - (0.12 if deck.is_pier else LEAD * Grid3D.CELL * 0.9))
		if count == 1 and not deck.is_pier and long < 4.0:
			break
		var here := _at(deck.points, far)
		if not _sim.town.is_water(Grid3D.to_cell(here[0])):
			continue
		var across := here[1].cross(Vector3.UP).normalized()
		var feet: Array[Vector3] = []
		var heads: Array[Vector3] = []
		for side: float in [-1.0, 1.0]:
			var head := here[0] + across * side * (deck.half - 0.06) - Vector3.UP * 0.12
			# เสาสูงกางออกที่โคน
			var spread := 0.10 + 0.09 * maxf(head.y, 0.0)
			var foot := Vector3(head.x, BED, head.z) + across * side * spread + Vector3(rng.randf_range(-0.06, 0.06), 0, rng.randf_range(-0.06, 0.06))
			work.pole(foot, head, 0.085, Carpentry.Tone.DARK, rng.randf_range(0.90, 1.1), OLD, 0.07)
			feet.append(foot)
			heads.append(head)
		work.pole(heads[0], heads[1], 0.06, Carpentry.Tone.DARK, 0.85, OLD)
		if here[0].y > 0.6:
			var level := func(side: int, height: float) -> Vector3: return feet[side].lerp(heads[side], inverse_lerp(BED, heads[side].y, height))
			work.pole(level.call(0, 0.15), level.call(1, heads[1].y * 0.86), 0.036, Carpentry.Tone.DARK, 0.92, OLD)
			work.pole(level.call(1, 0.15), level.call(0, heads[0].y * 0.86), 0.036, Carpentry.Tone.DARK, 0.92, OLD)


## ราวสองข้าง เว้นตรงที่ทางอื่นมาต่อ
func _add_rails(work: Carpentry, line: RoadLine, deck: Deck, long: float) -> void:
	var rng := work.rng
	var count := maxi(2, roundi(long / POST_EVERY))
	for side: float in [-1.0, 1.0]:
		var before: Array[Vector3] = []
		for i in count + 1:
			var here := _at(deck.points, clampf(long * i / count, 0.10, long - 0.10))
			var across := here[1].cross(Vector3.UP).normalized()
			var foot := here[0] + across * side * (deck.half - 0.02)
			var spot := Vector2(foot.x, foot.z) / Grid3D.CELL
			var is_open := _others.any(func(other: RoadLine) -> bool:
				return other != line and other.box.has_point(spot) and other.nearest(spot).distance_to(spot) < other.width / 2.0 + 0.02)
			if is_open or (deck.is_pier and i % 2 == 1):
				if not deck.is_pier:
					before = []
				continue
			var head := foot + Vector3(rng.randf_range(-0.03, 0.03), RAIL + rng.randf_range(-0.02, 0.05), rng.randf_range(-0.03, 0.03))
			if deck.is_pier:
				# ท่าเรือมีแต่หัวเสาไว้ผูกเรือ
				work.pole(foot - Vector3.UP * 0.2, foot + Vector3.UP * 0.30, 0.075, Carpentry.Tone.WOOD, 0.95, WOOD)
				continue
			work.pole(foot - Vector3.UP * 0.18, head, 0.036, Carpentry.Tone.WOOD, rng.randf_range(0.88, 1.02), WOOD)
			if before:
				work.pole(before[1], head - Vector3.UP * 0.03, 0.030, Carpentry.Tone.WOOD, 1.02, WOOD)
				work.pole(before[0].lerp(before[1], 0.52), foot.lerp(head, 0.52), 0.020, Carpentry.Tone.WOOD, 0.94, WOOD)
			before = [foot, head - Vector3.UP * 0.03]
