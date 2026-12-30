class_name RoadLine
extends RefCounted
## ทางหนึ่งเส้นที่ผู้เล่นลากเองอย่างอิสระเหมือนวาดรูป จุดเรียงตามเส้น หน่วยเป็นช่อง
## ภาพและคนเดินตามเส้นนี้ ส่วนการติดถนนและราคาคิดจากช่องที่เส้นผ่าน

## ระยะระหว่างจุดของเส้นที่เกลี่ยแล้ว
const GAP := 0.3
const FINE := 0.12
const SOFTEN := 5
## สั้นกว่านี้เป็นแค่จุดเดียว
const SHORTEST := 0.25
## ทางกว้างกินช่องที่กลางช่องอยู่ในแถบนี้ ร่นจากขอบทาง
const INSET := 0.12

var points := PackedVector2Array()
var way := 0
## กว้างกี่ช่อง
var width := 1.0
var box: Rect2
var _cells: Array[Vector2i] = []


static func of(line: PackedVector2Array, road_way: int, road_width: float) -> RoadLine:
	var made := RoadLine.new()
	made.points = line
	made.way = road_way
	made.width = road_width
	made.box = Rect2(line[0], Vector2.ZERO)
	for point in line:
		made.box = made.box.expand(point)
	made.box = made.box.grow(road_width / 2.0 + 0.5)
	return made


## เส้นที่ลากด้วยมือสั่นและมีมุม เกลี่ยให้โค้งนุ่ม ปลายทั้งสองอยู่ที่เดิม
static func smooth(raw: PackedVector2Array) -> PackedVector2Array:
	var line := even(raw, FINE)
	for i in SOFTEN:
		var next := line.duplicate()
		for k in range(1, line.size() - 1):
			next[k] = (line[k - 1] + line[k] * 2.0 + line[k + 1]) / 4.0
		line = next
	return even(line, GAP)


## จุดบนเส้นเดิมที่ห่างเท่าๆ กัน
static func even(line: PackedVector2Array, gap: float) -> PackedVector2Array:
	var long := length_of(line)
	if long < 0.001:
		return PackedVector2Array([line[0]])
	var count := maxi(1, roundi(long / gap))
	var found := PackedVector2Array([line[0]])
	var passed := 0.0
	var i := 1
	for k in range(1, count):
		var want := long * k / count
		while i < line.size() - 1 and passed + line[i - 1].distance_to(line[i]) < want:
			passed += line[i - 1].distance_to(line[i])
			i += 1
		var step := line[i - 1].distance_to(line[i])
		found.append(line[i - 1].lerp(line[i], (want - passed) / step if step > 0.0 else 0.0))
	found.append(line[-1])
	return found


static func length_of(line: PackedVector2Array) -> float:
	var long := 0.0
	for i in range(1, line.size()):
		long += line[i - 1].distance_to(line[i])
	return long


## จุดบนเส้นที่ใกล้ที่สุด
func nearest(point: Vector2) -> Vector2:
	var best := points[0]
	for i in range(1, points.size()):
		var at := Geometry2D.get_closest_point_to_segment(point, points[i - 1], points[i])
		if at.distance_squared_to(point) < best.distance_squared_to(point):
			best = at
	return best


## ทิศของเส้นตรงที่ใกล้จุดนี้ที่สุด
func direction_at(point: Vector2) -> Vector2:
	var best := Vector2.RIGHT
	var gap := INF
	for i in range(1, points.size()):
		var far := Geometry2D.get_closest_point_to_segment(point, points[i - 1], points[i]).distance_squared_to(point)
		if far < gap:
			gap = far
			best = points[i] - points[i - 1]
	return best.normalized()


## ช่องที่ทางนี้ใช้ เรียงตามเส้น แต่ละช่องตามแนวกลางติดกันทางด้านจึงเดินต่อกันได้
func cells() -> Array[Vector2i]:
	if _cells.is_empty():
		var found: Dictionary[Vector2i, bool] = {}
		var last := Vector2i(points[0].round())
		found[last] = true
		for point in even(points, 0.1):
			var cell := Vector2i(point.round())
			if cell.x != last.x and cell.y != last.y:
				var a := Vector2i(cell.x, last.y)
				var b := Vector2i(last.x, cell.y)
				found[a if point.distance_squared_to(a) <= point.distance_squared_to(b) else b] = true
			found[cell] = true
			last = cell
		if width > 1.0:
			var reach := width / 2.0 - INSET
			for point in points:
				for cell in Town.cells_in(Rect2i(Vector2i(point.round()), Vector2i.ONE).grow(ceili(reach))):
					if point.distance_to(cell) <= reach:
						found[cell] = true
		_cells.assign(found.keys())
	return _cells


## ตัดส่วนที่ is_gone(จุด, ความกว้าง) ออก คืนท่อนที่เหลือ ไม่มีอะไรถูกตัดคืนเส้นเดิม
func cut(is_gone: Callable) -> Array[RoadLine]:
	var left: Array[RoadLine] = []
	var part := PackedVector2Array()
	var is_cut := false
	for point in even(points, GAP / 2.0):
		if is_gone.call(point, width):
			is_cut = true
			_keep(part, left)
			part = PackedVector2Array()
		else:
			part.append(point)
	if not is_cut:
		return [self]
	_keep(part, left)
	return left


func _keep(part: PackedVector2Array, left: Array[RoadLine]) -> void:
	if part.size() > 1 and length_of(part) >= SHORTEST:
		left.append(RoadLine.of(even(part, GAP), way, width))


func to_data() -> Array:
	return [way, width, points]


static func from_data(data: Array) -> RoadLine:
	return RoadLine.of(data[2], data[0], data[1])
