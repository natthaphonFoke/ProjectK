class_name HomePlan
extends RefCounted
## ผังของย่านบ้านที่ผู้เล่นระบายไว้: แบ่งเป็นที่ดินของบ้านแต่ละหลัง ซอย และลานกลางย่าน
## ผังขึ้นกับรูปของพื้นที่อย่างเดียว ไม่ขึ้นกับลำดับที่ระบาย จึงไม่ต้องบันทึกและคิดใหม่ได้ทุกครั้ง
## ระบายน้อยได้หลังเล็ก ระบายกว้างได้หลังใหญ่ และกว้างมากมีซอยผ่าน ที่ส่วนไหนเปลี่ยนบ้านแถวนั้นเปลี่ยนตาม


## ที่ดินหนึ่งแปลง หันหน้าไปทางที่คนเดินถึง
class Lot:
	var rect: Rect2i
	var facing: int


## ขนาดที่ดิน และน้ำหนักว่าชอบขนาดนั้นแค่ไหนเมื่อเลือกได้
const SHAPES: Dictionary[Vector2i, float] = {
	Vector2i(4, 4): 3.1, Vector2i(3, 3): 3.4, Vector2i(3, 2): 2.9, Vector2i(2, 3): 2.9, Vector2i(2, 2): 2.6,
	Vector2i(2, 1): 1.3, Vector2i(1, 2): 1.3, Vector2i(1, 1): 0.0,
}
## ที่ดินที่ขอบพอดีกับขอบย่านได้เลือกก่อน จึงไม่เหลือเศษ
const SNUG := 2.6
const VARIETY := 0.9
## ย่านที่กว้างกว่านี้ช่องมีซอยผ่าน ไม่อย่างนั้นคนเข้าบ้านกลางย่านไม่ได้
const LANE_AFTER := 6
## ซอยห่างกันราวกี่ช่อง และอยู่ห่างขอบย่านอย่างน้อยเท่าใด
const LANE_EVERY := 6
const LANE_INSIDE := 2
## หนึ่งในกี่แยกของซอยเป็นลานโล่ง
const GREEN_EVERY := 3
## ทิศหน้าบ้านตามลำดับของ Building.facing
const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]

var lots: Array[Lot] = []
var lanes: Dictionary[Vector2i, bool] = {}
var greens: Dictionary[Vector2i, bool] = {}
var _open: Dictionary[Vector2i, bool]
## ช่องที่คนเดินถึงและไม่มีวันเป็นบ้าน: 1 ที่โล่ง 2 ซอย 4 ถนน
var _ways: Dictionary[Vector2i, int] = {}


## open คือช่องที่ระบายไว้และว่างให้สร้าง ways คือช่องรอบนอกที่ติดกัน 0 เดินผ่านไม่ได้ 1 ที่โล่ง 4 ถนน
func _init(open: Dictionary[Vector2i, bool], ways: Dictionary[Vector2i, int]) -> void:
	_open = open
	_ways = ways.duplicate()
	_carve()
	_divide()


## ซอยแนวนอนยาวตลอด ซอยแนวตั้งเหลื่อมกันทีละช่วง ย่านจึงไม่เป็นตาราง
func _carve() -> void:
	var across := _runs(Vector2i.RIGHT)
	var down := _runs(Vector2i.DOWN)
	var found: Dictionary[Vector2i, bool] = {}
	var corners: Array[Vector2i] = []
	for cell in _open:
		var band := floori(cell.y / float(LANE_EVERY))
		var line := band * LANE_EVERY + _pick(Vector2i(band, 7), 2)
		if cell.y < line:
			band -= 1
		var column := floori(cell.x / float(LANE_EVERY))
		var is_across := cell.y == line and _is_wide(down[cell])
		var is_down := cell.x == column * LANE_EVERY + _pick(Vector2i(column, band), 3) and _is_wide(across[cell])
		if is_across or is_down:
			found[cell] = true
		if is_across and is_down and _pick(cell, GREEN_EVERY) == 0:
			corners.append(cell)
	# ซอยที่ไม่ต่อออกไปข้างนอกเดินเข้าไม่ได้ จึงเป็นที่ของบ้านตามเดิม
	var queue: Array[Vector2i] = []
	for cell in found:
		if SIDES.any(func(side: Vector2i) -> bool: return _ways.get(cell + side, 0) > 0):
			queue.append(cell)
			lanes[cell] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side in SIDES:
			if found.has(cell + side) and not lanes.has(cell + side):
				lanes[cell + side] = true
				queue.append(cell + side)
	for corner in corners:
		var around := Rect2i(corner - Vector2i.ONE, Vector2i(3, 3))
		if lanes.has(corner) and Town.cells_in(around).all(func(cell: Vector2i) -> bool: return _open.has(cell)):
			for cell in Town.cells_in(around):
				greens[cell] = true
				lanes.erase(cell)
	for cell in lanes:
		_ways[cell] = 2
	for cell in greens:
		_ways[cell] = 2


## แต่ละช่องอยู่ห่างจากปลายทั้งสองของแนวที่ระบายติดกันเท่าใด
func _runs(step: Vector2i) -> Dictionary[Vector2i, Vector2i]:
	var runs: Dictionary[Vector2i, Vector2i] = {}
	for start in _open:
		if _open.has(start - step):
			continue
		var length := 0
		while _open.has(start + step * length):
			length += 1
		for i in length:
			runs[start + step * i] = Vector2i(i, length - 1 - i)
	return runs


static func _is_wide(run: Vector2i) -> bool:
	return run.x + run.y + 1 > LANE_AFTER and mini(run.x, run.y) >= LANE_INSIDE


## เลือกที่ดินที่ดีที่สุดก่อนทีละแปลง
func _divide() -> void:
	var spots: Array[Rect2i] = []
	var order: Array[int] = []
	for cell in _open:
		for shape in SHAPES:
			var rect := Rect2i(cell, shape)
			if not _fits(rect):
				continue
			var edge := _edge(rect)
			if edge.y == 0:
				continue
			var score := SHAPES[shape] + SNUG * edge.x / float(2 * (shape.x + shape.y)) + VARIETY * _pick(cell * 5 + shape, 100) / 100.0
			# เรียงเป็นตัวเลขล้วนเร็วกว่าเรียงด้วยฟังก์ชันมาก
			order.append(-(roundi(score * 1000.0) << 20) + spots.size())
			spots.append(rect)
	order.sort()
	var used: Dictionary[Vector2i, bool] = {}
	for key in order:
		var rect := spots[posmod(key, 1 << 20)]
		var cells := Town.cells_in(rect)
		if cells.any(func(cell: Vector2i) -> bool: return used.has(cell)):
			continue
		for cell in cells:
			used[cell] = true
		var lot := Lot.new()
		lot.rect = rect
		lot.facing = _front_of(rect)
		lots.append(lot)


func _fits(rect: Rect2i) -> bool:
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			var cell := Vector2i(x, y)
			if not _open.has(cell) or _ways.has(cell):
				return false
	return true


## x คือจำนวนช่องรอบแปลงที่ไม่มีวันเป็นบ้าน y คือในนั้นเดินถึงได้กี่ช่อง
func _edge(rect: Rect2i) -> Vector2i:
	var found := Vector2i.ZERO
	for side in 4:
		for cell in _beside(rect, side):
			if _ways.has(cell):
				found += Vector2i(1, int(_ways[cell] > 0))
	return found


## หันไปทางถนนก่อน แล้วซอย แล้วที่โล่ง
func _front_of(rect: Rect2i) -> int:
	var best := 0
	var best_score := -1.0
	for side in 4:
		var cells := _beside(rect, side)
		var score := 0.0
		for cell in cells:
			score += _ways.get(cell, 0)
		score = score / cells.size() + 0.1 * float(side == _pick(rect.position, 4))
		if score > best_score:
			best_score = score
			best = side
	return best


## ช่องที่ติดด้านหนึ่งของแปลง
static func _beside(rect: Rect2i, side: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if side % 2 == 0:
		for i in rect.size.x:
			cells.append(Vector2i(rect.position.x + i, rect.end.y if side == 0 else rect.position.y - 1))
	else:
		for i in rect.size.y:
			cells.append(Vector2i(rect.end.x if side == 1 else rect.position.x - 1, rect.position.y + i))
	return cells


## เลขสุ่มที่ช่องเดิมได้เลขเดิมเสมอทุกเครื่อง
static func _pick(cell: Vector2i, many: int) -> int:
	var mixed := (cell.x * 73856093) ^ (cell.y * 19349663)
	mixed = (mixed ^ (mixed >> 13)) * 1274126177
	return posmod(mixed ^ (mixed >> 16), many)
