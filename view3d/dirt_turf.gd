class_name DirtTurf
extends RefCounted
## ของที่ทำให้ทางดินดูบุ๋มและไม่เรียบ: ขอบหญ้านูนสองข้าง หญ้ากลางทางที่ไม่โดนเหยียบ และกรวด
## เนื้อดินวาดใน ground.gdshader รูปทั้งหมดขึ้นกับตำแหน่งบนแผนที่ ต่อทางยาวขึ้นแล้วของเดิมไม่เปลี่ยนรูป
## หน่วยของเส้นเป็นช่อง ความสูงเป็นหน่วยในฉาก กอหญ้านับความสูงจากพื้น turf.gdshader บวกความสูงของพื้นให้

## ขอบดินร่นจากความกว้างของเส้น ตรงกับ GroundView.DIRT_WAY และ DIRT_RIM ใน ground.gdshader
const RIM_IN := 0.07
## ระยะระหว่างแถวของขอบหญ้าและแนวกลางทาง
const STEP := 0.06
## ขอบนูน: สูงเท่าไร ลาดออกไปกี่ช่อง เว้าแหว่งแค่ไหน และหญ้าขึ้นหนาเท่าไรต่อหนึ่งช่อง
const LIP_HIGH := 0.19
const LIP_WIDE := 0.5
const LIP_RAGGED := 0.10
const LIP_PARTS: Array[float] = [0.0, 0.04, 0.09, 0.16, 0.30, 0.46, 0.64, 0.82, 1.0]
const LIP_CLUMPS := 62.0
## หญ้าขอบทาง: ช่วงสั้นและช่วงที่ยาวฟู
const SHORT := Vector2(0.11, 0.21)
const LONG := Vector2(0.20, 0.38)
## หญ้ากลางทาง
const MIDDLE_WIDE := 0.095
const MIDDLE_HIGH := 0.11
const MIDDLE_PARTS: Array[float] = [-1.0, -0.8, -0.45, 0.0, 0.45, 0.8, 1.0]
const MIDDLE_CLUMPS := 62.0
const MIDDLE_BLADES := Vector2(0.09, 0.18)
## ใกล้ทางเส้นอื่นเท่านี้คนเดินย่ำทั่ว ไม่มีหญ้ากลางทาง
const TRAMPLED := 1.05
const PEBBLES := 8.0
## ปลายขอบที่ชนของอื่นเตี้ยลงในระยะนี้
const FADE := 0.3
const BLADES := 7
## ตัวเลขต่อกอใน MultiMesh.buffer: ตำแหน่ง 12 สี 4 custom 4
const STRIDE := 20
## เลขใน COLOR.b บอก shader ว่าเป็นอะไร ใบหญ้าเป็น 0 ขอบนูนไล่จาก 0.6 ถึง 1
const IS_PEBBLE := 0.1

## ขอบช่วงหนึ่ง และปลายทั้งสองค่อยๆ เตี้ยลงไหม (ปลายที่ชนขอบของทางดินด้วยกันไม่ต้อง)
class EdgeRun:
	var points := PackedVector2Array()
	var fades_in := false
	var fades_out := false


static var _noise: FastNoiseLite
static var _clump: ArrayMesh

## ตำแหน่งของกอหญ้าทุกกอ ตามรูปแบบของ MultiMesh.buffer
var clumps := PackedFloat32Array()
## สิ่งที่จะปลูก ว่างเมื่อปลูกแล้ว
var _plan: Array = []
var _rng := RandomNumberGenerator.new()
var _spots := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _index := PackedInt32Array()


## แนวที่ดินถูกวาดจริง ทางตามช่องยื่นเกินกลางช่องสุดท้าย แต่ดินจบเป็นปลายมนรอบกลางช่อง
static func core(line: RoadLine, is_grid: bool) -> RoadLine:
	if not is_grid:
		return line
	var points := line.points
	var first := 0 if _is_turn_end(points[0]) else 1
	var last := points.size() - (0 if _is_turn_end(points[-1]) else 1)
	if last - first >= 2:
		return RoadLine.of(points.slice(first, last), line.way, line.width)
	var middle := points[first] if last - first == 1 else (points[0] + points[-1]) / 2.0
	return RoadLine.of(PackedVector2Array([middle - Vector2(0.01, 0), middle + Vector2(0.01, 0)]), line.way, line.width)


## วงที่มีแต่หัวมุมเริ่มและจบที่ขอบช่อง
static func _is_turn_end(point: Vector2) -> bool:
	return absf(fposmod(point.x, 1.0) - 0.5) < 0.01 or absf(fposmod(point.y, 1.0) - 0.5) < 0.01


## line กับ dirt กับ rest เป็นแนวจาก core() dirt คือทางดินเส้นอื่นที่อยู่ใกล้ rest คือทางแบบอื่น
## is_blocked(จุด) คือของที่ขวาง is_square(จุด) คือกลางลานที่ดินเต็ม is_stairs(จุด) คือบนบันได
func _init(line: RoadLine, dirt: Array[RoadLine], rest: Array[RoadLine], is_blocked: Callable, is_square: Callable, is_stairs := func(_spot: Vector2) -> bool: return false) -> void:
	_rng.seed = hash(line.points[0])
	_plan = [line, dirt, rest, is_blocked, is_square, is_stairs]


## ปลูกทั้งหมด มี clock จะหยุดรอเมื่อหมดเวลาของเฟรม
func grow(clock: WorkClock = null) -> void:
	var line: RoadLine = _plan[0]
	var dirt: Array[RoadLine] = _plan[1]
	var rest: Array[RoadLine] = _plan[2]
	var is_blocked: Callable = _plan[3]
	var is_square: Callable = _plan[4]
	var is_stairs: Callable = _plan[5]
	_plan = []
	var around := PathArea.new(dirt, rest)
	for rim: EdgeRun in await _rims(line, around, is_blocked, is_square, clock):
		await _lay_rim(rim, clock)
	await _lay_middle(line, dirt + rest, func(spot: Vector2) -> bool: return is_stairs.call(spot) or is_blocked.call(spot), is_square, clock)
	for i in _spots.size():
		if clock and i % 32 == 0 and clock.is_over():
			await clock.went_on
		_spots[i].y += Grid3D.height_at(Vector2(_spots[i].x, _spots[i].z) / Grid3D.CELL)


func mesh() -> ArrayMesh:
	if _plan:
		grow()
	if _index.is_empty():
		return null
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _spots
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _index
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made


## กอหญ้าทั้งหมดเป็นชิ้นเดียว null ถ้าไม่มีสักกอ
func blades() -> MultiMesh:
	if _plan:
		grow()
	if clumps.is_empty():
		return null
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	# เปิดสีไว้ด้วย ถ้าเปิดแต่ custom_data ตัววาดแบบ compatibility อ่าน buffer เลื่อนช่อง
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = clump()
	many.instance_count = clumps.size() / STRIDE
	many.buffer = clumps
	return many


## กอหนึ่งมีใบหลายใบ สูงหนึ่งหน่วย โคนถึงปลายอยู่ใน COLOR.r เลขสุ่มของใบอยู่ใน COLOR.g
static func clump() -> ArrayMesh:
	if _clump:
		return _clump
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spots := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var index := PackedInt32Array()
	for i in BLADES:
		var foot := Vector3(rng.randf_range(-0.10, 0.10), 0.0, rng.randf_range(-0.10, 0.10))
		var lean := Vector3(rng.randf_range(-0.09, 0.09), 0.0, rng.randf_range(-0.09, 0.09))
		var side := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * PI) * rng.randf_range(0.012, 0.017)
		var high := rng.randf_range(0.65, 1.0)
		var bend := foot + Vector3.UP * high * 0.6 + lean * 0.4
		var start := spots.size()
		var luck := rng.randf()
		spots.append_array([foot - side, foot + side, bend - side * 0.8, bend + side * 0.8, foot + Vector3.UP * high + lean])
		for part: float in [0.15, 0.15, 0.65, 0.65, 1.0]:
			normals.append(Vector3.UP)
			colors.append(Color(part, luck, 0.0))
		for corner: int in [0, 1, 3, 0, 3, 2, 2, 3, 4]:
			index.append(start + corner)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = spots
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = index
	_clump = ArrayMesh.new()
	_clump.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _clump


## ค่านุ่มๆ ราว -1 ถึง 1 ของจุดนี้ often คือถี่แค่ไหน salt ต่างกันได้ลายคนละชุด
static func _wave(at: Vector2, often: float, salt: float) -> float:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		_noise.frequency = 1.0
	return clampf(_noise.get_noise_3d(at.x * often, at.y * often, salt * 7.3) * 1.5, -1.0, 1.0)


## ช่วงที่หญ้ายาวฟู 0 คือสั้น
static func _wild(at: Vector2) -> float:
	return smoothstep(-0.1, 0.45, _wave(at, 0.32, 1.0))


## ขอบของเนื้อดินเส้นนี้ เว้นที่เนื้อดินต่อกับทางอื่น และที่มีของขวาง
static func _rims(line: RoadLine, around: PathArea, is_blocked: Callable, is_square: Callable, clock: WorkClock) -> Array[EdgeRun]:
	var found: Array[EdgeRun] = []
	var half := line.width / 2.0 - RIM_IN
	for loop: PackedVector2Array in Geometry2D.offset_polyline(line.points, half, Geometry2D.JOIN_ROUND, Geometry2D.END_ROUND):
		var ring := loop.duplicate()
		ring.append(loop[0])
		ring = RoadLine.even(ring, STEP)
		ring.remove_at(ring.size() - 1)
		# ให้ด้านซ้ายของทิศที่เดินเป็นนอกทางเสมอ
		var out := (ring[1] - ring[0]).orthogonal().normalized()
		if line.nearest(ring[0] + out * 0.03).distance_to(ring[0] + out * 0.03) < line.nearest(ring[0]).distance_to(ring[0]):
			ring.reverse()
		# 0 มีขอบ 1 เนื้อดินต่อกัน 2 ของขวางหรือทางแบบอื่น
		var cuts := PackedByteArray()
		for point in ring:
			if clock and clock.is_over():
				await clock.went_on
			cuts.append(1 if around.has(point, -RIM_IN - 0.005) or is_square.call(point) else 2 if around.is_covered(point, -0.10) or is_blocked.call(point) else 0)
		var count := ring.size()
		var start := 0
		while start < count and cuts[start] == 0:
			start += 1
		if start == count:
			var whole := EdgeRun.new()
			whole.points = ring
			whole.points.append(ring[0])
			found.append(whole)
			continue
		var now: EdgeRun = null
		for i in range(start, start + count + 1):
			var cut := cuts[i % count]
			if cut == 0:
				if now == null:
					now = EdgeRun.new()
					now.fades_in = cuts[posmod(i - 1, count)] == 2
				now.points.append(ring[i % count])
			elif now:
				now.fades_out = cut == 2
				# ยื่นถึงขอบของทางที่ต่อกัน มุมในจึงไม่แหว่ง
				if not now.fades_out:
					now.points.append(ring[i % count])
				if now.points.size() > 2:
					found.append(now)
				now = null
	return found


func _lay_rim(rim: EdgeRun, clock: WorkClock) -> void:
	var count := rim.points.size()
	var gap := rim.points[0].distance_to(rim.points[1])
	var start := _spots.size()
	var outs := PackedVector2Array()
	var lips := PackedFloat32Array()
	var highs := PackedFloat32Array()
	var wide := LIP_PARTS.size()
	var is_ring := rim.points[0].is_equal_approx(rim.points[-1])
	for i in count:
		if clock and clock.is_over():
			await clock.went_on
		var at := rim.points[i]
		var ahead := rim.points[(i + 2) % (count - 1)] if is_ring else rim.points[mini(i + 2, count - 1)]
		var behind := rim.points[posmod(i - 2, count - 1)] if is_ring else rim.points[maxi(i - 2, 0)]
		var out := (ahead - behind).orthogonal().normalized()
		var fade := minf(i * gap / FADE if rim.fades_in else 1.0, (count - 1 - i) * gap / FADE if rim.fades_out else 1.0)
		var high := LIP_HIGH * clampf(fade, 0.0, 1.0) * (0.80 + 0.45 * _wild(at) + 0.20 * _wave(at, 0.9, 2.0))
		var lip := 0.02 + LIP_RAGGED * (0.55 * _wave(at, 1.3, 3.0) + 0.45 * _wave(at, 4.2, 4.0))
		outs.append(out)
		lips.append(lip)
		highs.append(high)
		for k in wide:
			var part := LIP_PARTS[k]
			var spot := at + out * (LIP_WIDE * pow(part, 1.3) - lip)
			var up := high * _bulge(part) - 0.012 - 0.05 * smoothstep(0.75, 1.0, part)
			_spots.append(Vector3(spot.x * Grid3D.CELL, up, spot.y * Grid3D.CELL))
			# ด้านที่ติดทางหันเข้าหาทาง ด้านนอกลาดออก
			var tilt := -2.2 if k < 2 else -0.9 if k == 2 else 0.25 * sin(part * PI)
			_normals.append(Vector3(out.x * tilt, 1.0, out.y * tilt).normalized())
			_colors.append(Color(clampf(0.3 + 0.9 * up / LIP_HIGH, 0.0, 1.0), 0.5, 1.0 - 0.4 * part))
	_weave(start, count, wide)
	var long := gap * (count - 1)
	for n in int(long * LIP_CLUMPS):
		if clock and clock.is_over():
			await clock.went_on
		var i := _rng.randi_range(0, count - 1)
		var part := pow(_rng.randf(), 1.9) * 0.85
		var out := outs[i]
		var along := Vector2(out.y, -out.x) * _rng.randf_range(-0.5, 0.5) * gap
		var spot := rim.points[i] + along + out * (LIP_WIDE * pow(part, 1.3) - lips[i])
		var fade := clampf(highs[i] / LIP_HIGH * 2.0, 0.0, 1.0)
		if fade < 0.3:
			continue
		var wild := _wild(rim.points[i])
		var high := lerpf(_rng.randf_range(SHORT.x, SHORT.y), _rng.randf_range(LONG.x, LONG.y), wild) * fade
		# ใบที่ริมสุดห้อยลงหาทาง
		var hang := 0.15 + 0.65 * clampf(1.0 - part / 0.2, 0.0, 1.0)
		_plant(spot, highs[i] * _bulge(part) - 0.03, high, -out * hang)


## รูปนูนของขอบ: ขึ้นชันจากเนื้อดิน แล้วลาดหายไปในทุ่ง
static func _bulge(part: float) -> float:
	return pow(part / 0.16, 0.6) if part < 0.16 else 0.5 + 0.5 * cos((part - 0.16) / 0.84 * PI)


func _lay_middle(line: RoadLine, others: Array[RoadLine], is_blocked: Callable, is_square: Callable, clock: WorkClock) -> void:
	var points := RoadLine.even(line.points, STEP)
	var count := points.size()
	if count < 3:
		_drop_pebbles(points, line, is_blocked)
		return
	var gap := RoadLine.length_of(points) / (count - 1)
	var near: Array[RoadLine] = []
	for other in others:
		near.append(RoadLine.of(other.points, other.way, TRAMPLED * 2.0))
	var crowd := PathArea.new(near, [])
	# ห่างจากที่ที่คนย่ำทั่วกี่ช่อง วัดไปตามทาง ปลายทางก็นับ
	var is_ring := points[0].distance_to(points[-1]) < 0.02
	var clear := PackedFloat32Array()
	var far := 9.0 if is_ring else 0.0
	for i in count:
		if clock and clock.is_over():
			await clock.went_on
		far = 0.0 if crowd.has(points[i]) or is_blocked.call(points[i]) or is_square.call(points[i]) else far + gap
		clear.append(far)
	far = 9.0 if is_ring else 0.0
	for i in range(count - 1, -1, -1):
		far = minf(far + gap, clear[i])
		clear[i] = far
	var start := _spots.size()
	var wide := MIDDLE_PARTS.size()
	var halves := PackedFloat32Array()
	var sides := PackedVector2Array()
	for i in count:
		if clock and clock.is_over():
			await clock.went_on
		var at := points[i]
		var side := (points[mini(i + 2, count - 1)] - points[maxi(i - 2, 0)]).orthogonal().normalized()
		# บางช่วงยาวต่อเนื่อง บางช่วงขาดหาย
		var half := (MIDDLE_WIDE + 0.025 * _wave(at, 0.55, 5.0)) * sqrt(smoothstep(-0.62, -0.30, _wave(at, 0.30, 21.0))) * smoothstep(0.0, 0.5, clear[i])
		halves.append(half)
		sides.append(side)
		var swell := MIDDLE_HIGH * clampf(half / 0.1, 0.0, 1.0)
		for part in MIDDLE_PARTS:
			var rag := 1.0 + 0.32 * _wave(at, 2.7, 7.0 + signf(part)) + 0.28 * _wave(at, 5.5, 10.0 + signf(part))
			var spot := at + side * (part * half * rag + 0.02 * _wave(at, 0.3, 13.0))
			var up := swell * (1.0 - pow(absf(part), 3.0)) - 0.012
			_spots.append(Vector3(spot.x * Grid3D.CELL, up, spot.y * Grid3D.CELL))
			var tilt := signf(part) * part * part * 1.2
			_normals.append(Vector3(side.x * tilt, 1.0, side.y * tilt).normalized())
			_colors.append(Color(clampf(0.3 + 0.9 * up / MIDDLE_HIGH, 0.0, 1.0), 0.5, 1.0))
	_weave(start, count, wide, halves)
	for n in int(gap * (count - 1) * MIDDLE_CLUMPS):
		if clock and clock.is_over():
			await clock.went_on
		var i := _rng.randi_range(0, count - 1)
		if _rng.randf() > halves[i] / 0.14:
			continue
		var part := signf(_rng.randf() - 0.5) * sqrt(_rng.randf()) * 1.05
		var up := MIDDLE_HIGH * clampf(halves[i] / 0.1, 0.0, 1.0) * maxf(1.0 - pow(absf(part), 3.0), 0.0) - 0.03
		_plant(points[i] + sides[i] * part * halves[i], up, _rng.randf_range(MIDDLE_BLADES.x, MIDDLE_BLADES.y), Vector2(_rng.randf_range(-0.4, 0.4), _rng.randf_range(-0.4, 0.4)))
	_drop_pebbles(points, line, is_blocked)


## ต่อแถวที่ติดกันเป็นผืน แถวที่กว้างศูนย์ทั้งคู่ไม่มีอะไรให้เห็น
func _weave(start: int, count: int, wide: int, halves := PackedFloat32Array()) -> void:
	for i in count - 1:
		if halves and halves[i] < 0.004 and halves[i + 1] < 0.004:
			continue
		for k in wide - 1:
			var a := start + i * wide + k
			_index.append_array([a, a + 1, a + wide + 1, a, a + wide + 1, a + wide])


func _plant(spot: Vector2, up: float, high: float, lean: Vector2) -> void:
	var turn := _rng.randf() * TAU
	var c := cos(turn)
	var s := sin(turn)
	clumps.append_array([c, lean.x * high, s, spot.x * Grid3D.CELL, 0.0, high, 0.0, up, -s, lean.y * high, c, spot.y * Grid3D.CELL, 1.0, 1.0, 1.0, 1.0, _rng.randf(), 0.0, 0.0, 0.0])


## ก้อนกรวดเล็กๆ ประปรายบนดิน
func _drop_pebbles(points: PackedVector2Array, line: RoadLine, is_blocked: Callable) -> void:
	var reach := line.width / 2.0 - RIM_IN - 0.05
	const SIDES := 6
	for n in int(ceilf((RoadLine.length_of(points) + 0.4) * PEBBLES)):
		var spot := points[_rng.randi_range(0, points.size() - 1)] + Vector2.from_angle(_rng.randf() * TAU) * reach * sqrt(_rng.randf())
		if is_blocked.call(spot):
			continue
		var middle := Vector3(spot.x, 0.0, spot.y) * Grid3D.CELL
		var size := _rng.randf_range(0.018, 0.05)
		var turn := _rng.randf() * TAU
		var color := Color(_rng.randf(), 0.5, IS_PEBBLE)
		var start := _spots.size()
		for k in SIDES:
			var out := Vector3(cos(turn + TAU * k / SIDES) * 1.2, 0.0, sin(turn + TAU * k / SIDES)) * size * _rng.randf_range(0.8, 1.15)
			_spots.append_array([middle + out - Vector3.UP * 0.01, middle + out * 0.62 + Vector3.UP * size * 0.75])
			var facing := (out.normalized() + Vector3.UP * 0.6).normalized()
			_normals.append_array([facing, (facing + Vector3.UP).normalized()])
			_colors.append_array([color, color])
		_spots.append(middle + Vector3.UP * size * 0.85)
		_normals.append(Vector3.UP)
		_colors.append(color)
		for k in SIDES:
			var a := start + k * 2
			var b := start + (k + 1) % SIDES * 2
			_index.append_array([a, b, b + 1, a, b + 1, a + 1, a + 1, b + 1, start + SIDES * 2])
