class_name RoadShape
extends RefCounted
## แนวถนนที่เห็นและที่คนเดินจริง: ช่องถนนที่ลากเฉียงหรือโค้งเป็นขั้นบันได ถูกเกลี่ยให้เป็นเส้นโค้ง
## คิดจากช่องถนนอย่างเดียว จึงไม่ต้องบันทึก ถนนตรงและลานอยู่กลางช่องเหมือนเดิม
## ช่องของทางที่ผู้เล่นลากเอง (RoadLine) คนเดินตามเส้นที่ลากแทน

const ROUNDS := 4
const EASE := 0.55
## เลื่อนจากกลางช่องได้ไม่เกินนี้ คนที่เดินกลางช่องจึงยังอยู่บนถนน
const MOST := 0.38

## คนเดินห่างกลางเส้นได้กี่ส่วนของครึ่งทาง
const STRAY := 0.55

## หัวมุมที่วางตามช่องโค้งเป็นวงหนึ่งในสี่ จากกลางขอบช่องหนึ่งไปอีกขอบหนึ่ง แบ่งเป็นกี่ท่อน
const TURN_PARTS := 6

var _spots: Dictionary[Vector2i, Vector2] = {}
## หัวมุมของทางที่วางตามช่อง และสองด้านที่ทางต่อออกไป
var _turns: Dictionary[Vector2i, Array] = {}
## เส้นที่ลากเองซึ่งผ่านแต่ละช่อง
var _lines_at: Dictionary[Vector2i, RoadLine] = {}


## eases คือเกลี่ยทางที่เป็นขั้นบันไดให้โค้ง ไม่เกลี่ยคืออยู่กลางช่อง และหัวมุมโค้งมนอยู่ในช่องของมัน
## fixed คือช่องที่ต้องอยู่กลางช่อง เช่น สะพาน ท่าเรือ และขอบน้ำ
func _init(cells: Array[Vector2i], fixed: Dictionary[Vector2i, bool] = {}, lines: Array[RoadLine] = [], eases := true) -> void:
	var beside: Dictionary[Vector2i, Array] = {}
	for cell in cells:
		_spots[cell] = Vector2(cell)
	for line in lines:
		for cell in line.cells():
			if not _spots.has(cell):
				continue
			var spot := _stand_on(line, cell)
			if not _lines_at.has(cell) or spot.distance_squared_to(cell) < _spots[cell].distance_squared_to(cell):
				_spots[cell] = spot
				_lines_at[cell] = line
	if not eases:
		for cell in cells:
			if not fixed.has(cell) and not _lines_at.has(cell):
				_round(cell)
		return
	for cell in cells:
		if fixed.has(cell) or _lines_at.has(cell):
			continue
		var pulls := _pulls(cell)
		if not pulls.is_empty():
			beside[cell] = pulls
	for i in ROUNDS:
		var next: Dictionary[Vector2i, Vector2] = {}
		for cell in beside:
			var sum := Vector2.ZERO
			for other: Vector2i in beside[cell]:
				sum += _spots[other]
			next[cell] = Vector2(cell) + (_spots[cell].lerp(sum / beside[cell].size(), EASE) - Vector2(cell)).limit_length(MOST)
		_spots.merge(next, true)


## ทางเลี้ยวตรงช่องนี้พอดี ไม่ใช่ทางแยกหรือมุมลานกว้าง
func _round(cell: Vector2i) -> void:
	var ways: Array[Vector2i] = []
	for step in Town.NEIGHBORS:
		if _spots.has(cell + step):
			ways.append(step)
	if ways.size() == 2 and ways[0] + ways[1] != Vector2i.ZERO and not _spots.has(cell + ways[0] + ways[1]):
		_turns[cell] = ways
		_spots[cell] = Vector2(cell) + Vector2(ways[0] + ways[1]) * (0.5 - 0.5 * sqrt(0.5))


## เส้นโค้งของหัวมุม จากกลางขอบช่องหนึ่งไปอีกขอบหนึ่ง ว่างถ้าช่องนี้ไม่ใช่หัวมุม
func turn(cell: Vector2i) -> PackedVector2Array:
	var points := PackedVector2Array()
	if _turns.has(cell):
		var a := Vector2(_turns[cell][0])
		var b := Vector2(_turns[cell][1])
		for i in TURN_PARTS + 1:
			var angle := PI / 2.0 * i / TURN_PARTS
			points.append(Vector2(cell) + (a + b) * 0.5 - (b * cos(angle) + a * sin(angle)) * 0.5)
	return points


## จุดที่คนกลางช่องนี้เดินจริงบนเส้น ทางกว้างเดินได้หลายแนว
static func _stand_on(line: RoadLine, cell: Vector2i) -> Vector2:
	var near := line.nearest(cell)
	var free := maxf(line.width / 2.0 - 0.35, 0.0)
	return near + (Vector2(cell) - near).limit_length(free)


## ทางที่ลากเองซึ่งผ่านช่องนี้ null คือไม่มี
func line_at(cell: Vector2i) -> RoadLine:
	return _lines_at.get(cell)


## ช่องข้างๆ ที่ดึงช่องนี้ให้โค้งตาม ปลายถนนไม่ขยับ ทางแยกตามแนวที่ตรงผ่าน
func _pulls(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for step in Town.NEIGHBORS:
		if _spots.has(cell + step):
			found.append(cell + step)
	if found.size() == 3:
		found = found.filter(func(other: Vector2i) -> bool: return _spots.has(cell * 2 - other))
	if found.size() < 2:
		found.clear()
	return found


func has(cell: Vector2i) -> bool:
	return _spots.has(cell)


## จุดบนแนวถนนของช่องนี้ ช่องที่ไม่มีถนนคืนกลางช่อง
func spot(cell: Vector2i) -> Vector2:
	return _spots.get(cell, Vector2(cell))


func is_same(other: RoadShape) -> bool:
	return other != null and _spots == other._spots and _lines_at == other._lines_at


func cells() -> Array[Vector2i]:
	return _spots.keys()


## จุดที่เห็นจริงของตำแหน่งนี้ คนที่เดินผ่านกลางช่องจึงเดินไปตามเส้นโค้ง
func bend(at: Vector2) -> Vector2:
	var corner := Vector2i(at.floor())
	var part := at - Vector2(corner)
	var moved := Vector2.ZERO
	for step: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var cell := corner + step
		if _spots.has(cell):
			var share := (part.x if step.x else 1.0 - part.x) * (part.y if step.y else 1.0 - part.y)
			moved += (_spots[cell] - Vector2(cell)) * share
	var spot := at + moved
	# กลางช่องสองช่องที่ต่อกันไม่ได้อยู่บนเส้นเดียวกันเสมอ ดึงกลับมาบนทาง
	var line: RoadLine = _lines_at.get(Vector2i(at.round()))
	if line and _lines_at.has(Vector2i(spot.round())):
		var near := line.nearest(spot)
		spot = near + (spot - near).limit_length(line.width / 2.0 * STRAY)
	return spot


## ทิศที่ถนนวิ่งผ่านช่องนี้ ศูนย์ถ้าบอกไม่ได้ (ลานกว้างหรือช่องเดี่ยว)
func along(cell: Vector2i) -> Vector2:
	if _lines_at.has(cell):
		var points := _lines_at[cell].points
		var best := 1
		for i in range(1, points.size()):
			if (points[i] + points[i - 1]).distance_squared_to(_spots[cell] * 2.0) < (points[best] + points[best - 1]).distance_squared_to(_spots[cell] * 2.0):
				best = i
		return (points[best] - points[best - 1]).normalized() if points.size() > 1 else Vector2.ZERO
	var ends: Array[Vector2] = []
	for step in Town.NEIGHBORS:
		if _spots.has(cell + step):
			ends.append(_spots[cell + step])
	if ends.size() == 1:
		return (_spots[cell] - ends[0]).normalized()
	if ends.size() == 3:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if _spots.has(cell + step) and _spots.has(cell - step):
				return (_spots[cell + step] - _spots[cell - step]).normalized()
	return (ends[0] - ends[1]).normalized() if ends.size() == 2 else Vector2.ZERO
