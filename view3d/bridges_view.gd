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
## ขอนริมทางดินยาวกี่ช่อง และร่นจากขอบเส้นเท่าไร
const LOG_LONG := Vector2(0.45, 0.85)
const LOG_IN := 0.20
## ทางเดินไม้: ความกว้างครึ่งทาง ระยะระหว่างแผ่น ความสูงพ้นพื้น ความหนาแผ่น และระยะหัวเสา (หน่วยเป็นหน่วยของฉาก)
const BOARDWALK_HALF := 0.56
const BOARDWALK_STEP := 0.27
const BOARDWALK_LIFT := 0.06
const BOARDWALK_THICK := 0.13
const BOARDWALK_POST_EVERY := 1.85
## เรือที่ผูกข้างท่าหนึ่งแห่งไม่เกินกี่ลำ
const BOATS := 4
const CARGO: Array[Color] = [Color(0.72, 0.50, 0.12), Color(0.16, 0.42, 0.18), Color(0.12, 0.20, 0.36), Color(0.42, 0.28, 0.58), Color(0.62, 0.55, 0.42)]
const WOOD := Color(0.84, 0.84, 0.86)
const OLD := Color(0.88, 0.96, 0.96)

var _sim: Simulation
var _spans: Dictionary[RoadLine, MeshInstance3D] = {}
var _others: Array[RoadLine] = []
var _grid_planks: MeshInstance3D
var _grid_cells: Array[Vector2i] = []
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
	refresh()


## พื้นใต้ทางเปลี่ยนความสูง สร้างสะพาน ขอบไม้ และทางเดินไม้ใหม่ทั้งหมด
func reshape() -> void:
	for span: MeshInstance3D in _spans.values():
		if span:
			span.queue_free()
	_spans.clear()
	_others.clear()
	if _grid_planks:
		_grid_planks.queue_free()
		_grid_planks = null
	_grid_cells.clear()
	refresh()


## เรียกเมื่อเมืองเปลี่ยน สร้างใหม่เฉพาะเส้นที่เปลี่ยน
func refresh() -> void:
	var lines := _sim.town.lines
	if lines != _others:
		# ราวของสะพานเว้นตรงที่ทางอื่นมาต่อ จึงสร้างเส้นที่อยู่ใกล้เส้นที่เปลี่ยนด้วย
		var changed: Array[RoadLine] = []
		for line in lines + _others:
			if line not in lines or line not in _others:
				changed.append(line)
		for line: RoadLine in _spans.keys():
			if line not in lines or changed.any(func(other: RoadLine) -> bool: return other.box.intersects(line.box)):
				if _spans[line]:
					_spans[line].queue_free()
				_spans.erase(line)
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
			if not _spans.has(line):
				_spans[line] = _build(line, decks)
	_refresh_grid_planks()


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
	if line.way == Streets.Way.LOGS:
		_edge(work, line)
	elif line.way == Streets.Way.PLANKS:
		_boardwalk(work, line, decks)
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


## ท่อนไม้วางเรียงสองข้างทางดิน ยาวไม่เท่ากันและไม่ตรงนัก เว้นตรงที่ทางอื่นมาต่อ
func _edge(work: Carpentry, line: RoadLine) -> void:
	var rng := work.rng
	var long := RoadLine.length_of(line.points)
	for side: float in [-1.0, 1.0]:
		var far := rng.randf_range(0.0, 0.2)
		while far < long - 0.15:
			var size := rng.randf_range(LOG_LONG.x, LOG_LONG.y)
			var ends: Array[Vector3] = []
			var is_open := false
			for at: float in [far, minf(far + size, long)]:
				var spot := _beside(line.points, at, side * (line.width / 2.0 - LOG_IN + rng.randf_range(-0.03, 0.03)))
				is_open = is_open or _sim.town.is_water(Vector2i(spot.round())) or _sim.town.building_at(Vector2i(spot.round())) != null or _others.any(func(other: RoadLine) -> bool:
					return other != line and other.box.has_point(spot) and other.nearest(spot).distance_to(spot) < other.width / 2.0 - 0.1)
				ends.append(Grid3D.to_world(spot) + Vector3.UP * rng.randf_range(0.03, 0.07))
			if not is_open and rng.randf() < 0.94:
				var thick := rng.randf_range(0.065, 0.095)
				work.pole(ends[0], ends[1], thick, Carpentry.Tone.WOOD, rng.randf_range(0.86, 1.04), WOOD, thick * rng.randf_range(0.8, 1.0))
			far += size + rng.randf_range(0.01, 0.05)


## จุดข้างเส้นที่ระยะ far จากต้น หน่วยเป็นช่อง
static func _beside(points: PackedVector2Array, far: float, off: float) -> Vector2:
	var left := far
	for i in range(1, points.size()):
		var step := points[i - 1].distance_to(points[i])
		if left <= step or i == points.size() - 1:
			return points[i - 1].lerp(points[i], clampf(left / step, 0.0, 1.0)) + (points[i] - points[i - 1]).normalized().orthogonal() * off
		left -= step
	return points[0]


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


## ทางเดินไม้ตามเส้นที่ผู้เล่นลาก แผ่นไม้วางขวางทาง บิดนิดๆ ไม่เท่ากัน โค้งและเอียงตามเนิน พร้อมหัวเสาเป็นระยะ
func _boardwalk(work: Carpentry, line: RoadLine, decks: Array[Deck]) -> void:
	var half := maxf(line.width * Grid3D.CELL / 2.0 - 0.34, BOARDWALK_HALF)
	_boardwalk_run(work, line.points, half, decks, line)


func _boardwalk_run(work: Carpentry, points: PackedVector2Array, half: float, decks: Array[Deck], owner: RoadLine) -> void:
	var rng := work.rng
	var long_cells := RoadLine.length_of(points)
	var long := long_cells * Grid3D.CELL
	if long < 0.15:
		return
	var is_blocked := func(spot: Vector2) -> bool:
		var cell := Vector2i(spot.round())
		if _sim.town.is_water(cell) or _sim.town.is_stairs(cell) or _sim.town.building_at(cell) != null:
			return true
		var world_xz := spot * Grid3D.CELL
		for deck in decks:
			for pt in deck.points:
				if Vector2(pt.x, pt.z).distance_squared_to(world_xz) < 0.06:
					return true
		return false
	var count := maxi(2, roundi(long / BOARDWALK_STEP))
	var half_cells := half / Grid3D.CELL
	var step_cells := BOARDWALK_STEP / Grid3D.CELL * 0.5
	var rail_off := (half - 0.14) / Grid3D.CELL
	var left_rail := Vector3.ZERO
	var right_rail := Vector3.ZERO
	var has_rail := false
	for i in count:
		var far := long_cells * (i + 0.5) / count
		var sample := _sample(points, far)
		var spot: Vector2 = sample[0]
		var fwd2: Vector2 = sample[1]
		var across2 := Vector2(-fwd2.y, fwd2.x)
		if is_blocked.call(spot):
			has_rail = false
			continue
		var h_mid := Grid3D.height_at(spot)
		var h_l := Grid3D.height_at(spot - across2 * half_cells)
		var h_r := Grid3D.height_at(spot + across2 * half_cells)
		var h_b := Grid3D.height_at(spot - fwd2 * step_cells)
		var h_f := Grid3D.height_at(spot + fwd2 * step_cells)
		var p_l := Vector3((spot.x - across2.x * half_cells) * Grid3D.CELL, h_l, (spot.y - across2.y * half_cells) * Grid3D.CELL)
		var p_r := Vector3((spot.x + across2.x * half_cells) * Grid3D.CELL, h_r, (spot.y + across2.y * half_cells) * Grid3D.CELL)
		var p_b := Vector3((spot.x - fwd2.x * step_cells) * Grid3D.CELL, h_b, (spot.y - fwd2.y * step_cells) * Grid3D.CELL)
		var p_f := Vector3((spot.x + fwd2.x * step_cells) * Grid3D.CELL, h_f, (spot.y + fwd2.y * step_cells) * Grid3D.CELL)
		var dir_fwd := (p_f - p_b).normalized()
		var dir_across := (p_r - p_l).normalized()
		var up := dir_across.cross(dir_fwd).normalized()
		var across := dir_fwd.cross(up).normalized()
		var fwd := up.cross(across).normalized()
		var lift := BOARDWALK_LIFT + rng.randf_range(-0.008, 0.012)
		var top_y := maxf(h_mid, maxf((h_l + h_r) * 0.5, (h_b + h_f) * 0.5)) + lift
		var thick := BOARDWALK_THICK + rng.randf_range(-0.01, 0.015)
		var center := Vector3(spot.x * Grid3D.CELL, top_y, spot.y * Grid3D.CELL) - up * (thick * 0.5)
		var basis := Basis(across, up, -fwd)
		basis = basis.rotated(up, rng.randf_range(-0.055, 0.055))
		basis = basis.rotated(across, rng.randf_range(-0.018, 0.018))
		basis = basis.rotated(fwd, rng.randf_range(-0.018, 0.018))
		var width := half * 2.0 + rng.randf_range(-0.08, 0.14)
		var depth := (long / count) * rng.randf_range(0.76, 0.86)
		var tint := WOOD.lerp(OLD, rng.randf_range(0.0, 0.35))
		work.box(center + across * rng.randf_range(-0.04, 0.04), basis, Vector3(width, thick, depth),
			Carpentry.Tone.WOOD, rng.randf_range(0.80, 1.06), tint)
		# คานรองไม้เตี้ยๆ สองข้างใต้แผ่นไม้ เชื่อมแผ่นให้ยึดกับพื้นบนเนิน
		var left_pt := Vector3((spot.x - across2.x * rail_off) * Grid3D.CELL, h_l + lift - thick * 0.62, (spot.y - across2.y * rail_off) * Grid3D.CELL)
		var right_pt := Vector3((spot.x + across2.x * rail_off) * Grid3D.CELL, h_r + lift - thick * 0.62, (spot.y + across2.y * rail_off) * Grid3D.CELL)
		if not has_rail:
			left_rail = left_pt
			right_rail = right_pt
			has_rail = true
		elif i % 3 == 0 or i == count - 1:
			work.pole(left_rail, left_pt, 0.048, Carpentry.Tone.DARK, 0.90, OLD)
			work.pole(right_rail, right_pt, 0.048, Carpentry.Tone.DARK, 0.90, OLD)
			left_rail = left_pt
			right_rail = right_pt
	# หัวเสาเตี้ยเป็นระยะริมทาง เว้นตรงทางแยก น้ำ และอาคาร
	var own_cells: Dictionary[Vector2i, bool] = {}
	if owner:
		for cell in owner.cells():
			own_cells[cell] = true
	var post_count := maxi(1, roundi(long / BOARDWALK_POST_EVERY))
	for k in post_count + 1:
		var far := clampf(long_cells * k / post_count, 0.08, maxf(long_cells - 0.08, 0.08))
		var sample := _sample(points, far)
		var spot: Vector2 = sample[0]
		var fwd2: Vector2 = sample[1]
		var across2 := Vector2(-fwd2.y, fwd2.x)
		if is_blocked.call(spot):
			continue
		var mid_cell := Vector2i(spot.round())
		for side: float in [-1.0, 1.0]:
			var jitter := rng.randf_range(-0.08, 0.08) / Grid3D.CELL
			var post_spot := spot + fwd2 * jitter + across2 * side * ((half + 0.03) / Grid3D.CELL)
			var post_cell := Vector2i(post_spot.round())
			var hits_other_grid := post_cell != mid_cell and _sim.town.has_road(post_cell) and not own_cells.has(post_cell) and not _sim.town.is_drawn(post_cell)
			var is_open := _sim.town.is_water(post_cell) or _sim.town.is_stairs(post_cell) or _sim.town.building_at(post_cell) != null or hits_other_grid or _others.any(func(other: RoadLine) -> bool:
				return other != owner and other.box.has_point(post_spot) and other.nearest(post_spot).distance_to(post_spot) < other.width / 2.0 + 0.04)
			if is_open:
				continue
			var ground := Grid3D.height_at(post_spot)
			var foot := Vector3(post_spot.x * Grid3D.CELL, ground - 0.24, post_spot.y * Grid3D.CELL)
			var head := Vector3(post_spot.x * Grid3D.CELL, ground + BOARDWALK_LIFT + rng.randf_range(0.24, 0.34), post_spot.y * Grid3D.CELL) + Vector3(rng.randf_range(-0.025, 0.025), 0.0, rng.randf_range(-0.025, 0.025))
			var thick := rng.randf_range(0.078, 0.096)
			work.pole(foot, head, thick, Carpentry.Tone.WOOD, rng.randf_range(0.88, 1.08), WOOD.lerp(OLD, 0.18), thick * 0.88)


## ทางเดินไม้ที่วางแบบตามช่อง (ไม่ได้ลากเป็นเส้น)
func _refresh_grid_planks() -> void:
	var town := _sim.town
	var cells: Array[Vector2i] = []
	for cell in town.road_cells():
		if town.way_of(cell) == Streets.Way.PLANKS and not town.is_drawn(cell) and not town.is_water(cell) and not town.is_stairs(cell):
			cells.append(cell)
	cells.sort()
	if cells == _grid_cells:
		return
	_grid_cells = cells
	if _grid_planks:
		_grid_planks.queue_free()
		_grid_planks = null
	if cells.is_empty():
		return
	var have: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		have[cell] = true
	var shape := town.road_shape()
	var work := Carpentry.new()
	work.rng.seed = hash(cells[0])
	var empty_decks: Array[Deck] = []
	for cell in cells:
		var spot := shape.spot(cell)
		var joined := false
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if have.has(cell + step):
				joined = true
				_boardwalk_run(work, PackedVector2Array([spot, shape.spot(cell + step)]), BOARDWALK_HALF, empty_decks, null)
		if not joined and not have.has(cell + Vector2i.LEFT) and not have.has(cell + Vector2i.UP):
			_boardwalk_run(work, PackedVector2Array([spot - Vector2(0.45, 0.0), spot + Vector2(0.45, 0.0)]), BOARDWALK_HALF, empty_decks, null)
	if work.is_empty():
		return
	_grid_planks = MeshInstance3D.new()
	_grid_planks.mesh = work.mesh()
	_grid_planks.material_override = BuildingModels.thing_material()
	_grid_planks.visibility_range_end = SEEN
	WaterMirror.hide_from(_grid_planks)
	add_child(_grid_planks)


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
