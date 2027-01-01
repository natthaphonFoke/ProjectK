class_name PathStairs
extends RefCounted
## บันไดของทางดินตรงที่ทางชัน ขั้นเสมอกัน เดินตามแนวทางรวมทั้งตรงหัวโค้ง
## พื้นใต้บันไดเป็นทางลาดของ Relief ขั้นวางทับข้างบน คนยืนบนหน้าขั้น (Grid3D.stand)

## ชันกว่านี้ต่อหนึ่งช่องเป็นบันได และขึ้นรวมน้อยกว่านี้ไม่ต้องมี
const STEEP := 0.34
const LEAST := 0.24
## ขั้นหนึ่งสูงราวนี้ คนสูงราว 0.86
const RISER := 0.125
## ระยะระหว่างจุดที่วัด และวัดความชันจากหน้าหลังกี่ช่อง
const FINE := 0.05
const SPAN := 0.4
## ช่วงราบสั้นกว่านี้ระหว่างบันไดเป็นบันไดเดียวกัน
const REST := 0.45
## ครึ่งความกว้าง (ช่อง) ชิดขอบหญ้าสองข้าง กลางลานต่อกันเต็มช่อง
const HALF := 0.335
const DEEP := 0.34
const EARTH := Color(1.10, 0.91, 0.94)
const LOG := Color(0.94, 0.84, 0.78)
const ROCKS: Array[Color] = [Color(1.30, 1.22, 1.04), Color(1.24, 1.17, 1.02), Color(1.36, 1.26, 1.06), Color(1.22, 1.17, 1.05)]
const MOSS := Color(0.82, 0.95, 0.70)
const TUFT := Color(0.62, 1.05, 0.42)
const PLANK := Color(0.84, 0.84, 0.86)

## เจ้าของเลือก LOGS (1 ม.ค.) อีกสองแบบเก็บไว้
enum Style { LOGS, STONES, PLANKS }
static var style := Style.LOGS
## เจ้าของสั่งเอาบันไดออกแล้ว ทางลาดไปตามพื้นเฉยๆ
static var is_on := false


## บันไดช่วงหนึ่ง จุดเรียงจากล่างขึ้นบน หน่วยเป็นช่อง
class Flight:
	var points := PackedVector2Array()
	## ขั้นเริ่มที่จุดไหน ตัวสุดท้ายคือปลายบันได และหน้าขั้นสูงเท่าไร
	var starts := PackedFloat32Array()
	var tops := PackedFloat32Array()
	var box := Rect2()

	func spot(far: float) -> Vector2:
		var i := clampi(floori(far), 0, points.size() - 2)
		return points[i].lerp(points[i + 1], far - i)

	func ahead(far: float) -> Vector2:
		var i := clampi(roundi(far), 0, points.size() - 1)
		return (points[mini(i + 2, points.size() - 1)] - points[maxi(i - 2, 0)]).normalized()

	func is_near(place: Vector2) -> bool:
		return box.has_point(place) and Array(points).any(func(point: Vector2) -> bool: return point.distance_squared_to(place) < 0.14)

	## หน้าขั้นที่จุดนี้ -INF คือไม่ได้อยู่บนบันได
	func height_at(place: Vector2) -> float:
		var best := INF
		var far := 0.0
		for i in range(1, points.size()):
			var way := points[i] - points[i - 1]
			var part := clampf((place - points[i - 1]).dot(way) / way.length_squared(), 0.0, 1.0)
			var gap := points[i - 1].lerp(points[i], part).distance_squared_to(place)
			if gap < best:
				best = gap
				far = i - 1 + part
		if best > 0.25 or far < starts[0] or far >= starts[-1]:
			return -INF
		return tops[clampi(starts.bsearch(far, false) - 1, 0, tops.size() - 1)]


## ช่วงที่ชันของเส้นนี้
static func flights_of(line: PackedVector2Array) -> Array[Flight]:
	var found: Array[Flight] = []
	var points := RoadLine.even(line, FINE)
	var count := points.size()
	if count < 6 or not is_on:
		return found
	var heights := PackedFloat32Array()
	for point in points:
		heights.append(Grid3D.height_at(point))
	var near := roundi(SPAN / FINE)
	# 1 ขึ้น -1 ลง 0 ราบ
	var ways := PackedInt32Array()
	for i in count:
		var a := maxi(i - near, 0)
		var b := mini(i + near, count - 1)
		var slope := (heights[b] - heights[a]) / ((b - a) * FINE)
		ways.append(int(signf(slope)) if absf(slope) >= STEEP else 0)
	var i := 0
	while i < count:
		if ways[i] == 0:
			i += 1
			continue
		var way := ways[i]
		var last := i
		var k := i
		while k < count and ways[k] != -way and k - last <= roundi(REST / FINE):
			if ways[k] == way:
				last = k
			k += 1
		var flight := _flight(points.slice(i, last + 1), heights.slice(i, last + 1), way)
		if flight:
			found.append(flight)
		i = last + 1
	return found


static func _flight(points: PackedVector2Array, heights: PackedFloat32Array, way: int) -> Flight:
	if way < 0:
		points.reverse()
		heights.reverse()
	var rise := heights[-1] - heights[0]
	if points.size() < 4 or rise < LEAST:
		return null
	var flight := Flight.new()
	flight.points = points
	flight.box = Rect2(points[0], Vector2.ZERO)
	for point in points:
		flight.box = flight.box.expand(point)
	flight.box = flight.box.grow(0.4)
	var count := maxi(2, roundi(rise / RISER))
	var far := 0
	for k in count:
		var level := heights[0] + rise * k / count
		while far < heights.size() - 2 and heights[far + 1] <= level:
			far += 1
		flight.starts.append(0.0 if k == 0 else far + clampf(inverse_lerp(heights[far], heights[far + 1], level), 0.0, 1.0))
		flight.tops.append(heights[0] + rise * (k + 1) / count + 0.012)
	flight.starts.append(points.size() - 1.0)
	return flight


## is_open(จุด) คือกลางลาน ขั้นกว้างจนต่อกับทางข้างๆ
static func build(flights: Array[Flight], is_open: Callable) -> ArrayMesh:
	var work := Carpentry.new()
	raise(work, flights, is_open)
	return null if work.is_empty() else work.mesh()


## ทำทีละขั้น มี clock จะหยุดรอเมื่อหมดเวลาของเฟรม
static func raise(work: Carpentry, flights: Array[Flight], is_open: Callable, clock: WorkClock = null) -> void:
	for flight in flights:
		work.rng.seed = hash(flight.points[0])
		for k in flight.tops.size():
			if clock and clock.is_over():
				await clock.went_on
			_step(work, flight, k, is_open)


static func _step(work: Carpentry, flight: Flight, k: int, is_open: Callable) -> void:
	var rng := work.rng
	var from := flight.starts[k]
	var to := flight.starts[k + 1]
	var top := flight.tops[k]
	var ahead := flight.ahead(from)
	var halves: Array[float] = []
	for side: float in [-1.0, 1.0]:
		halves.append(0.5 if is_open.call(flight.spot((from + to) / 2.0) + ahead.orthogonal() * -side * 0.5) else HALF)
	var corners := _corners(flight, k, halves)
	var front := flight.spot(from)
	var back := flight.spot(to)
	var is_earth := style == Style.LOGS
	_fill(work, corners, top - (0.0 if is_earth else 0.10 if style == Style.STONES else 0.03), k)
	var facing := Vector3(ahead.x, 0, ahead.y)
	var a := _at(corners[0], top)
	var b := _at(corners[1], top)
	match style:
		Style.LOGS:
			var thick := rng.randf_range(0.066, 0.080)
			var out := (b - a).normalized()
			work.pole(a - out * rng.randf_range(0.02, 0.09) - Vector3.UP * (thick - 0.018 - rng.randf_range(-0.008, 0.008)), b + out * rng.randf_range(0.02, 0.09) - Vector3.UP * (thick - 0.018 - rng.randf_range(-0.008, 0.008)), thick, Carpentry.Tone.WOOD, rng.randf_range(0.84, 1.02), LOG)
			for side in 2:
				# กลางลานขั้นต่อกัน ไม่ต้องมีหมุด
				if halves[side] > HALF:
					continue
				var peg := (a + out * 0.10 if side == 0 else b - out * 0.10) - facing * (thick + 0.022)
				work.pole(peg - Vector3.UP * 0.22, peg + Vector3.UP * rng.randf_range(0.015, 0.04), 0.030, Carpentry.Tone.DARK, rng.randf_range(0.9, 1.05), LOG)
		Style.STONES:
			var deep := maxf((back - front).length() * Grid3D.CELL, 0.20) + 0.07
			var wide := (b - a).length()
			var count := 2 if rng.randf() < 0.6 else 3
			var cuts: Array[float] = [0.0]
			for n in count:
				cuts.append(1.0 if n == count - 1 else (n + 1.0 + rng.randf_range(-0.22, 0.22)) / count)
			for n in count:
				var spot := a.lerp(b, (cuts[n] + cuts[n + 1]) / 2.0) + facing * (deep / 2.0 - 0.045 + rng.randf_range(-0.02, 0.02))
				var basis := Basis(Vector3.UP.cross(facing), Vector3.UP, facing).rotated(Vector3.UP, rng.randf_range(-0.05, 0.05))
				work.box(spot - Vector3.UP * (0.065 + rng.randf_range(0.0, 0.012)), basis, Vector3(wide * (cuts[n + 1] - cuts[n]) - 0.025, 0.13, deep + rng.randf_range(-0.03, 0.02)), Carpentry.Tone.STONE, rng.randf_range(0.94, 1.04), ROCKS[rng.randi() % ROCKS.size()], MOSS)
			if rng.randf() < 0.5:
				work.tuft((a if rng.randf() < 0.5 else b) + facing * 0.05 - Vector3.UP * 0.05, 0.10, TUFT)
		Style.PLANKS:
			var deep := maxf((back - front).length() * Grid3D.CELL, 0.20) + 0.05
			var basis := Basis(Vector3.UP.cross(facing), Vector3.UP, facing)
			var wide := (b - a).length()
			var boards := maxi(1, roundi(deep / 0.19))
			work.box((a + b) / 2.0 - Vector3.UP * 0.12, basis, Vector3(wide - 0.06, 0.17, 0.05), Carpentry.Tone.DARK, 0.86, PLANK)
			for n in boards:
				work.box((a + b) / 2.0 + facing * (deep * (n + 0.5) / boards - 0.05) - Vector3.UP * 0.03, basis, Vector3(wide + rng.randf_range(0.0, 0.07), 0.06, deep / boards * 0.93), Carpentry.Tone.WOOD, rng.randf_range(0.84, 1.05), PLANK)
			for end: Vector3 in [a, b]:
				if k % 4 == 0 or k == flight.tops.size() - 1:
					work.pole(end - Vector3.UP * 0.3, end + Vector3.UP * 0.20, 0.05, Carpentry.Tone.WOOD, 0.95, PLANK)


## ซ้ายขวาของหน้าขั้นและท้ายขั้น
static func _corners(flight: Flight, k: int, halves: Array[float]) -> Array[Vector2]:
	var front := flight.spot(flight.starts[k])
	var back := flight.spot(flight.starts[k + 1])
	var left := -flight.ahead(flight.starts[k]).orthogonal()
	var left_back := -flight.ahead(flight.starts[k + 1]).orthogonal()
	return [front - left * halves[0], front + left * halves[1], back + left_back * halves[1], back - left_back * halves[0]]


## บันไดของทางหิน เต็มช่องรวมทางเท้าสองข้าง เป็นหินทั้งขั้น ลายวาดใน street_steps.gdshader ต่อกับถนนพอดี UV คือระยะตามหน้าขั้นและจากหน้าขั้นเข้าไป
static func treads(flights: Array[Flight]) -> ArrayMesh:
	if flights.is_empty():
		return null
	var faces := SurfaceTool.new()
	faces.begin(Mesh.PRIMITIVE_TRIANGLES)
	for flight in flights:
		for k in flight.tops.size():
			var corners := _corners(flight, k, [0.5, 0.5])
			var up: Array[Vector3] = []
			var down: Array[Vector3] = []
			for corner in corners:
				up.append(_at(corner, flight.tops[k]))
				down.append(_at(corner, flight.tops[k] - DEEP))
			var wide := up[0].distance_to(up[1])
			_face(faces, [up[0], up[1], up[2], up[3]], [Vector2.ZERO, Vector2(wide, 0), Vector2(wide, up[1].distance_to(up[2])), Vector2(0, up[0].distance_to(up[3]))], Vector3.UP)
			for i: int in [3, 0, 1]:
				var j := (i + 1) % 4
				var long := up[i].distance_to(up[j])
				_face(faces, [down[i], up[i], up[j], down[j]], [Vector2(0, DEEP), Vector2.ZERO, Vector2(long, 0), Vector2(long, DEEP)], (up[j] - up[i]).cross(Vector3.UP).normalized())
	return faces.commit()


static func _face(faces: SurfaceTool, corners: Array[Vector3], marks: Array[Vector2], out: Vector3) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		faces.set_normal(out)
		faces.set_uv(marks[i])
		faces.add_vertex(corners[i])


static func _at(spot: Vector2, high: float) -> Vector3:
	return Vector3(spot.x * Grid3D.CELL, high, spot.y * Grid3D.CELL)


## เนื้อดินใต้ขั้น หน้า ข้าง และบน
static func _fill(work: Carpentry, corners: Array[Vector2], top: float, k: int) -> void:
	var up: Array[Vector3] = []
	var down: Array[Vector3] = []
	for corner in corners:
		up.append(_at(corner, top))
		down.append(_at(corner, top - DEEP))
	var light := 0.97 + 0.03 * sin(k * 2.4)
	var skies: Array[Vector3] = [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP]
	# หน้าขั้นมืดลงตรงที่ชนขั้นถัดไป
	var shades: Array[float] = [light, light, light * 0.84, light * 0.84]
	work._quad([up[0], up[1], up[2], up[3]], skies, shades, Carpentry.Tone.SAND, 0.5, EARTH)
	for i: int in [3, 0, 1]:
		var j := (i + 1) % 4
		var out := (up[j] - up[i]).cross(Vector3.UP).normalized()
		var outs: Array[Vector3] = [out, out, out, out]
		var dim: Array[float] = [0.55, 0.80, 0.80, 0.55]
		work._quad([down[i], up[i], up[j], down[j]], outs, dim, Carpentry.Tone.SAND, 0.5, EARTH)
