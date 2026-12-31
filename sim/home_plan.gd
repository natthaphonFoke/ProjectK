class_name HomePlan
extends RefCounted
## ผังของย่านบ้านที่ผู้เล่นระบายไว้: แบ่งเป็นที่ดินของบ้านแต่ละหลัง ซอย และลานกลางย่าน
## ผังขึ้นกับรูปของพื้นที่อย่างเดียว ไม่ขึ้นกับลำดับที่ระบาย จึงไม่ต้องบันทึกและคิดใหม่ได้ทุกครั้ง
## ระบายน้อยได้หลังเล็ก ระบายกว้างได้หลังใหญ่ และกว้างมากมีซอยผ่าน ที่ส่วนไหนเปลี่ยนบ้านแถวนั้นเปลี่ยนตาม


## ที่ดินหนึ่งแปลง หันหน้าไปทางที่คนเดินถึง ริมถนนโค้งหรือขอบย่านที่เฉียง แปลงเอียงตาม (is_free)
class Lot:
	## กรอบที่คลุมทุกช่อง แปลงที่ตรงช่องคือตัวแปลงเอง
	var rect: Rect2i
	var facing: int
	## แปลงตรงช่องคือขนาดของ rect แปลงเอียงคือกว้างและลึกเมื่อมองจากหน้าบ้าน
	var size: Vector2i
	var is_free := false
	var spot := Vector2.ZERO
	var heading := 0.0
	var _cells: Array[Vector2i] = []


	static func plain(at: Rect2i, side: int) -> Lot:
		var lot := Lot.new()
		lot.rect = at
		lot.size = at.size
		lot.facing = side
		return lot


	static func tilted(at: Vector2, wide: Vector2i, towards: float) -> Lot:
		var lot := Lot.new()
		lot.is_free = true
		lot.spot = at
		lot.size = wide
		lot.heading = towards
		lot.facing = posmod(roundi(towards / (PI / 2.0)), 4)
		lot._cells = Plot.cells_of(at, Vector2(wide), towards)
		lot.rect = Rect2i(lot._cells[0], Vector2i.ONE)
		for cell in lot._cells:
			lot.rect = lot.rect.merge(Rect2i(cell, Vector2i.ONE))
		return lot


	static func of(home: Building) -> Lot:
		return tilted(home.spot, home.front(), home.heading) if home.is_free else plain(home.footprint(), home.facing)


	func cells() -> Array[Vector2i]:
		return _cells if is_free else Town.cells_in(rect)


	## ช่องที่เป็นของแปลงนี้แน่ๆ แปลงเอียงที่ติดกันอาจแตะช่องริมร่วมกัน
	func core() -> Vector2i:
		return Vector2i(spot.round()) if is_free else rect.position


	func area() -> int:
		return size.x * size.y


	func middle() -> Vector2:
		return spot if is_free else Vector2(rect.position) + Vector2(rect.size - Vector2i.ONE) / 2.0


	func yaw() -> float:
		return heading if is_free else facing * PI / 2.0


	## กว้างและลึกเมื่อมองจากหน้าบ้าน
	func front() -> Vector2i:
		return size if is_free or facing % 2 == 0 else Vector2i(size.y, size.x)


	## ชื่อของแปลง แปลงเอียงใช้ขนาดติดลบ จึงไม่ซ้ำกับแปลงที่ตรงช่อง
	func key() -> Rect2i:
		return Rect2i(Vector2i(spot.round()), -size) if is_free else rect


	## สี่มุมของแปลง ใช้วาดกรอบ
	func outline() -> Dictionary:
		return {"corners": Plot.corners(middle(), Vector2(front()), yaw())}


	func is_same(home: Building) -> bool:
		if is_free != home.is_free:
			return false
		return home.spot == spot and home.heading == heading and home.extent == size if is_free else home.footprint() == rect


	## ช่องที่ติดด้านนอกของแต่ละด้าน เรียงตาม SIDES หรือเริ่มจากหน้าบ้านถ้าเอียง
	func edges() -> Array[Array]:
		var all: Array[Array] = []
		for side in 4:
			if not is_free:
				all.append(HomePlan.beside(rect, side))
				continue
			var out := Plot.front_of(heading + side * PI / 2.0)
			var wide := size if side % 2 == 0 else Vector2i(size.y, size.x)
			var cells: Array[Vector2i] = []
			for i in wide.x:
				var cell := Vector2i((spot + out * (wide.y / 2.0 + 0.55) + out.orthogonal() * (i - (wide.x - 1) / 2.0)).round())
				if cell not in cells and cell not in _cells:
					cells.append(cell)
			all.append(cells)
		return all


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
## บ้านที่เอียงห่างจากขอบย่านเท่าใด และขยับหาที่ลงทีละกี่ช่อง
const RIM_GAP := 0.06
const MARCH := 0.25
const LEAST_BESIDE := 4
## บ้านหันหน้าเข้าลานก่อนถนน
const COURT := 5
## หนึ่งในกี่แยกของซอยเป็นลานโล่ง
const GREEN_EVERY := 3
## ทิศหน้าบ้านตามลำดับของ Building.facing
const SIDES: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT]

var lots: Array[Lot] = []
var lanes: Dictionary[Vector2i, bool] = {}
var greens: Dictionary[Vector2i, bool] = {}
var _open: Dictionary[Vector2i, bool]
## ช่องที่คนเดินถึงและไม่มีวันเป็นบ้าน: 1 ที่โล่ง 2 ซอย 4 ถนน 5 ลานที่บ้านล้อม (COURT)
var _ways: Dictionary[Vector2i, int] = {}


## ช่องที่เป็นที่ดินของบ้านสักหลัง
var _covered: Dictionary[Vector2i, bool] = {}
## แปลงเอียงที่อยู่ใกล้ช่องนี้
var _tilted: Dictionary[Vector2i, Array] = {}


## ช่องของแปลงที่อยู่กับที่ ไม่มีซอยผ่านและไม่แบ่งใหม่
var _held: Dictionary[Vector2i, bool] = {}


## open คือช่องที่ระบายไว้และว่างให้สร้าง ways คือช่องรอบนอกที่ติดกัน 0 เดินผ่านไม่ได้ 1 ที่โล่ง 4 ถนน
## leans คือบ้านริมย่านที่เฉียงหันเอียงตามขอบได้
## held คือแปลงของบ้านที่อยู่กับที่ squares คือลานหน้าอาคารสาธารณะที่บ้านหันหน้าเข้าหา
func _init(open: Dictionary[Vector2i, bool], ways: Dictionary[Vector2i, int], held: Array[Lot] = [], squares: Dictionary[Vector2i, bool] = {}, leans := true) -> void:
	_open = open
	_ways = ways.duplicate()
	for lot in held:
		for cell in lot.cells():
			_held[cell] = true
	_carve(squares)
	for lot in held:
		if not lot.is_free:
			lot.facing = _front_of(lot.rect, lot.facing)
		_place(lot)
	if leans:
		for rim in Rim.runs(_open):
			_line_up(rim)
	_divide()
	for lot in lots:
		for cell in lot.cells():
			_covered[cell] = true


## ซอยแนวนอนยาวตลอด ซอยแนวตั้งเหลื่อมกันทีละช่วง ย่านจึงไม่เป็นตาราง
func _carve(squares: Dictionary[Vector2i, bool]) -> void:
	var across := _runs(Vector2i.RIGHT)
	var down := _runs(Vector2i.DOWN)
	var found: Dictionary[Vector2i, bool] = {}
	var corners: Array[Vector2i] = []
	for cell in _open:
		if _held.has(cell) or squares.has(cell):
			continue
		var band := floori(cell.y / float(LANE_EVERY))
		var line := band * LANE_EVERY + pick(Vector2i(band, 7), 2)
		if cell.y < line:
			band -= 1
		var column := floori(cell.x / float(LANE_EVERY))
		var is_across := cell.y == line and _is_wide(down[cell])
		var is_down := cell.x == column * LANE_EVERY + pick(Vector2i(column, band), 3) and _is_wide(across[cell])
		if is_across or is_down:
			found[cell] = true
		if is_across and is_down and pick(cell, GREEN_EVERY) == 0:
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
		if lanes.has(corner) and Town.cells_in(around).all(func(cell: Vector2i) -> bool: return _open.has(cell) and not _held.has(cell) and not squares.has(cell)):
			for cell in Town.cells_in(around):
				greens[cell] = true
				lanes.erase(cell)
	for cell in lanes:
		_ways[cell] = 2
	for cell in greens:
		_ways[cell] = COURT
	for cell in squares:
		if _open.has(cell):
			lanes[cell] = true
			_ways[cell] = COURT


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


## บ้านเรียงตามขอบย่านที่เฉียงหรือโค้ง หันหน้าออก เริ่มจากจุดเดิมเสมอไม่ว่าขอบจะยาวออกไปทางไหน
func _line_up(rim: Rim) -> void:
	var start := rim.anchor()
	_march(rim, start, 1.0)
	_march(rim, start, -1.0)


func _march(rim: Rim, start: float, way: float) -> void:
	var at := start
	while at >= 0.0 and at <= rim.length:
		var next := -1.0
		var shapes := SHAPES.keys()
		var mark := Vector2i((rim.point(at) * 2.0).round())
		var liked := func(shape: Vector2i) -> float: return SHAPES[shape] + VARIETY * pick(mark * 5 + shape, 100) / 100.0
		shapes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return liked.call(a) > liked.call(b))
		for shape: Vector2i in shapes:
			var end := rim.across(at, shape.x, way)
			if end < 0.0:
				continue
			var out := rim.outward(at, end)
			var spot := (rim.point(at) + rim.point(end)) / 2.0 - out * (shape.y / 2.0 + rim.dent(at, end, out) + RIM_GAP)
			var lot := Lot.tilted(spot, shape, Plot.heading_to(out))
			if _is_free(lot):
				_place(lot)
				next = end
				break
		at = next if next >= 0.0 else at + way * MARCH


## แปลงของบ้านที่ตั้งอยู่แล้วเท่านั้น ใช้กับย่านที่บ้านอยู่กับที่ (Quarter.is_fixed)
func hold(homes: Array[Lot]) -> void:
	lots = homes
	_covered.clear()
	for lot in lots:
		for cell in lot.cells():
			_covered[cell] = true


func has_lot(cell: Vector2i) -> bool:
	return _covered.has(cell)


func _is_free(lot: Lot) -> bool:
	for cell in lot.cells():
		if not _open.has(cell) or _ways.has(cell) or _held.has(cell):
			return false
		for other: Lot in _tilted.get(cell, []):
			if other.core() == lot.core():
				return false
			if Plot.hits(lot.middle(), Vector2(lot.front()), lot.yaw(), other.middle(), Vector2(other.front()), other.yaw()):
				return false
	return lot.is_free == false or Plot.cells_of(lot.spot, Vector2(lot.size), lot.heading, Town.NEXT_TO).any(func(cell: Vector2i) -> bool: return _ways.get(cell, 0) > 0)


func _place(lot: Lot) -> void:
	lots.append(lot)
	if lot.is_free:
		for cell in Plot.cells_of(lot.spot, Vector2(lot.size), lot.heading, 1.0):
			_tilted.get_or_add(cell, []).append(lot)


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
			# เศษที่ข้างบ้านที่เอียงเป็นสวน ไม่ใช่กระท่อมเล็กๆ เบียดกัน
			if not _tilted.is_empty() and Town.cells_in(rect).any(func(cell: Vector2i) -> bool: return _tilted.has(cell)):
				if rect.get_area() < LEAST_BESIDE or not _is_free(Lot.plain(rect, 0)):
					continue
			var score := SHAPES[shape] + SNUG * edge.x / float(2 * (shape.x + shape.y)) + VARIETY * pick(cell * 5 + shape, 100) / 100.0
			# เรียงเป็นตัวเลขล้วนเร็วกว่าเรียงด้วยฟังก์ชันมาก
			order.append(-(roundi(score * 1000.0) << 20) + spots.size())
			spots.append(rect)
	order.sort()
	var used: Dictionary[Vector2i, bool] = {}
	for lot in lots:
		for cell in lot.cells():
			used[cell] = true
	for key in order:
		var rect := spots[posmod(key, 1 << 20)]
		var cells := Town.cells_in(rect)
		if cells.any(func(cell: Vector2i) -> bool: return used.has(cell)):
			continue
		for cell in cells:
			used[cell] = true
		lots.append(Lot.plain(rect, _front_of(rect)))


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
		for cell in beside(rect, side):
			if _ways.has(cell):
				found += Vector2i(1, int(_ways[cell] > 0))
	return found


## หันไปทางถนนก่อน แล้วซอย แล้วที่โล่ง usual คือด้านที่ใช้เมื่อไม่มีทางเข้าเลย
func _front_of(rect: Rect2i, usual := -1) -> int:
	var best := 0
	var best_score := -1.0
	for side in 4:
		var cells := beside(rect, side)
		var score := 0.0
		for cell in cells:
			score += _ways.get(cell, 0)
		score = score / cells.size() + 0.1 * float(side == pick(rect.position, 4))
		if score > best_score:
			best_score = score
			best = side
	return usual if usual >= 0 and best_score < 0.2 else best


## ช่องที่ติดด้านหนึ่งของแปลง
static func beside(rect: Rect2i, side: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if side % 2 == 0:
		for i in rect.size.x:
			cells.append(Vector2i(rect.position.x + i, rect.end.y if side == 0 else rect.position.y - 1))
	else:
		for i in rect.size.y:
			cells.append(Vector2i(rect.end.x if side == 1 else rect.position.x - 1, rect.position.y + i))
	return cells


## เลขสุ่มที่ช่องเดิมได้เลขเดิมเสมอทุกเครื่อง
static func pick(cell: Vector2i, many: int) -> int:
	var mixed := (cell.x * 73856093) ^ (cell.y * 19349663)
	mixed = (mixed ^ (mixed >> 13)) * 1274126177
	return posmod(mixed ^ (mixed >> 16), many)
