class_name Rim
extends RefCounted
## ช่วงหนึ่งของขอบย่านที่เฉียงหรือโค้ง ใช้เรียงบ้านตามขอบ ขอบที่ตรงกับช่องไม่อยู่ในนี้

## ขอบเป็นขั้นบันไดที่แต่ละขั้นยาวไม่เกินนี้ช่องคือขอบเฉียง ช่วงตรงสั้นๆ ระหว่างขอบเฉียงนับรวม
const STEP := 4
## ขอบเฉียงต้องยาวเกินนี้จึงเรียงบ้านตาม มุมของย่านสี่เหลี่ยมจึงยังตรงช่อง
const LEAST := 4.0
const ROUNDS := 3
const EASE := 0.5
const MOST := 0.34

var length := 0.0
var _points: Array[Vector2] = []
var _at: Array[float] = []


## ขอบทุกช่วงที่เฉียงของพื้นที่นี้
static func runs(open: Dictionary[Vector2i, bool]) -> Array[Rim]:
	var found: Array[Rim] = []
	for loop in _loops(open):
		var tilted := _tilted(loop)
		if true not in tilted:
			continue
		var points := _smooth(loop)
		var count := points.size()
		var first := tilted.find(false)
		if first == -1:
			# วงกลมทั้งวง ต่อปลายให้ครบรอบ
			var whole := points.duplicate()
			whole.append(points[0])
			_add(found, whole)
			continue
		var run: Array[Vector2] = []
		for i in range(first, first + count + 1):
			if tilted[i % count]:
				if run.is_empty():
					run.append(points[(i - 1) % count])
				run.append(points[i % count])
			elif not run.is_empty():
				run.append(points[i % count])
				_add(found, run)
				run = []
	return found


## ด้านไหนบ้างที่อยู่ระหว่างมุมที่เลี้ยวสวนกัน คือขั้นบันได
static func _tilted(loop: Array) -> Array[bool]:
	var count := loop.size()
	var tilted: Array[bool] = []
	tilted.resize(count)
	# มุมก่อนถึงด้าน i เลี้ยวทางไหน
	var turns: Array[Vector2i] = []
	for i in count:
		var into: Vector2 = loop[i] - loop[i - 1]
		if absf(into.x) > 0.1 and absf(into.y) > 0.1:
			turns.append(Vector2i(i, roundi(signf(_direction(loop, i - 1).cross(_direction(loop, i))))))
	for i in turns.size():
		var next := turns[(i + 1) % turns.size()]
		var steps := posmod(next.x - turns[i].x, count)
		if next.y != turns[i].y and steps <= STEP:
			for k in steps:
				tilted[(turns[i].x + k) % count] = true
	# ยอดโค้งที่เลี้ยวทางเดียวกันสองครั้งติด
	for i in turns.size():
		var next := turns[(i + 1) % turns.size()]
		var steps := posmod(next.x - turns[i].x, count)
		if next.y == turns[i].y and steps <= STEP and tilted[turns[i].x - 1] and tilted[next.x]:
			for k in steps:
				tilted[(turns[i].x + k) % count] = true
	return tilted


## ด้านนี้วิ่งไปทางไหน จุดกลางของด้านแนวนอนมี y เป็นครึ่ง
static func _direction(loop: Array, index: int) -> Vector2:
	var middle: Vector2 = loop[index]
	var is_level := absf(middle.y - roundf(middle.y)) > 0.25
	var way: Vector2 = loop[(index + 1) % loop.size()] - loop[index - 1]
	return Vector2(signf(way.x), 0) if is_level else Vector2(0, signf(way.y))


static func _add(found: Array[Rim], points: Array[Vector2]) -> void:
	var rim := Rim.new()
	rim._points.assign(points)
	for i in points.size():
		if i > 0:
			rim.length += points[i].distance_to(points[i - 1])
		rim._at.append(rim.length)
	if rim.length >= LEAST:
		found.append(rim)


## จุดกลางของทุกด้านนอก เรียงรอบพื้นที่ ด้านนอกอยู่ทางเดียวกันเสมอ
static func _loops(open: Dictionary[Vector2i, bool]) -> Array[Array]:
	var starts: Dictionary[Vector2i, Array] = {}
	var edges: Array[Array] = []
	for cell in open:
		for side in HomePlan.SIDES:
			if not open.has(cell + side):
				# มุมของช่องนับเป็นเลขคู่ จุดกลางช่องเป็นสองเท่าของพิกัด
				var along := Vector2i(side.y, -side.x)
				var edge := [cell * 2 + side - along, cell * 2 + side + along, cell]
				starts.get_or_add(edge[0], []).append(edge)
				edges.append(edge)
	var loops: Array[Array] = []
	var done: Dictionary[Array, bool] = {}
	for edge in edges:
		if done.has(edge):
			continue
		var loop: Array[Vector2] = []
		var here := edge
		while not done.has(here):
			done[here] = true
			loop.append(Vector2(here[0] + here[1]) / 4.0)
			var next: Array = starts[here[1]]
			# มุมที่สองช่องแตะกันแค่มุม เดินรอบช่องเดิมต่อ
			here = next[0] if next.size() == 1 or next[0][2] == here[2] else next[1]
		loops.append(loop)
	return loops


static func _smooth(loop: Array) -> Array[Vector2]:
	var points: Array[Vector2] = []
	points.assign(loop)
	var count := points.size()
	for step in ROUNDS:
		var before := points.duplicate()
		for i in count:
			var middle: Vector2 = (before[i - 1] + before[(i + 1) % count]) / 2.0
			points[i] = loop[i] + (before[i].lerp(middle, EASE) - loop[i]).limit_length(MOST)
	return points


## จุดเริ่มที่เลือกจากตัวขอบเอง ไม่ใช่จากปลาย ขอบที่ยาวขึ้นจึงไม่ทำให้บ้านทั้งแถวขยับ
func anchor() -> float:
	var best := 0
	for i in _points.size():
		if _roll(i) < _roll(best):
			best = i
	return _at[best]


func _roll(index: int) -> int:
	return HomePlan.pick(Vector2i((_points[index] * 4.0).round()), 1 << 20)


func point(at: float) -> Vector2:
	var i := clampi(_at.bsearch(at), 1, _points.size() - 1)
	return _points[i - 1].lerp(_points[i], clampf(inverse_lerp(_at[i - 1], _at[i], at), 0.0, 1.0))


## ตำแหน่งบนขอบที่ห่างจาก at เป็นเส้นตรงเท่า wide คืน -1 ถ้าขอบสั้นไป
func across(at: float, wide: float, way: float) -> float:
	var from := point(at)
	var next := at + way * wide
	for i in 12:
		if next < -0.001 or next > length + 0.001:
			return -1.0
		var short := wide - from.distance_to(point(next))
		if short < 0.02:
			return next
		next += way * maxf(short, 0.02)
	return -1.0


## ทิศออกนอกย่านของช่วงนี้
func outward(from: float, to: float) -> Vector2:
	var along := (point(maxf(from, to)) - point(minf(from, to))).normalized()
	return Vector2(-along.y, along.x)


## ขอบเว้าเข้ามาลึกสุดเท่าใดระหว่างสองจุดนี้
func dent(from: float, to: float, out: Vector2) -> float:
	var base := point(from).dot(out)
	var deepest := 0.0
	for i in _points.size():
		if _at[i] > minf(from, to) and _at[i] < maxf(from, to):
			deepest = maxf(deepest, base - _points[i].dot(out))
	return deepest
