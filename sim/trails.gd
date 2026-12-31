class_name Trails
extends RefCounted
## รอยเท้าดินที่เกิดเองตรงที่คนเดินผ่านหญ้าบ่อยๆ ไม่มีใครเดินแล้วหญ้าค่อยๆ ขึ้นคืน
## คนชอบเดินตามรอยเดิมเพราะเดินง่ายกว่าหญ้า รอยจึงรวมเป็นเส้นชัดเอง

## หนึ่งช่องแบ่งเป็นกี่จุดต่อด้าน รอยจึงแคบพอดีตัวคน
const PER_CELL := 3
const MOST := 255
## เดินผ่านหนึ่งครั้งเหยียบจุดนั้นเท่านี้ จุดข้างๆ โดนบ้าง
const WEAR := 6
const BESIDE := 2
## หญ้าขึ้นคืนทุกชั่วโมงในเกมเท่านี้ ราวห้าวันรอยที่ลึกที่สุดก็หาย
const FADE := 2
## จุดที่เหยียบถึงเท่านี้คือเป็นดินแล้ว ช่องที่มีจุดแบบนี้พอเป็นทางให้เดินง่ายขึ้น
const BARE := 130
const ENOUGH := 2
## เหยียบไปถึงเท่านี้คือมีคนผ่านเป็นประจำ
const WORN := 40

## ในเกมจริงปิดไว้ ทางเดินมีเฉพาะที่ผู้เล่นวาด พื้นที่อื่นเป็นหญ้าไม่ว่าใครเดินผ่าน (stop)
var enabled := true
## รอยนุ่มกระจายรอบเท้าเป็นวงกลม แทนรูปกากบาท เปิดในเกมจริง
var is_soft_edged := false
const FOOT := 1.45
## หญ้าข้างเส้นทางในช่องถนน(จุด) เป็นรอยได้ด้วย รอยจึงต่อถึงถนนพอดี (Town.is_beside_road)
var beside_road := Callable()
## เหยียบไปแค่ไหน 0 ถึง MOST เฉพาะจุดที่มีรอย
var worn: Dictionary[Vector2i, int] = {}
## เพิ่มขึ้นทุกครั้งที่รอยเปลี่ยน
var version := 0
## จุดล่าสุดที่แต่ละคนเหยียบ ยืนหรือเดินอยู่ในจุดเดิมไม่นับซ้ำ
var _last: Dictionary[int, Vector2i] = {}
## ช่องที่เป็นทางแล้ว
var _trodden: Dictionary[Vector2i, bool] = {}


## เลิกให้คนเดินแล้วเกิดรอย และลบรอยที่มีอยู่ของเซฟเก่า
func stop() -> void:
	enabled = false
	worn.clear()
	_last.clear()
	_trodden.clear()
	version += 1


static func spot_at(place: Vector2) -> Vector2i:
	return Vector2i(((place + Vector2(0.5, 0.5)) * PER_CELL).floor())


static func cell_of(spot: Vector2i) -> Vector2i:
	return Vector2i((Vector2(spot) / PER_CELL).floor())


## ช่องที่เดินจนเป็นทางดินแล้ว
func trodden() -> Array[Vector2i]:
	return _trodden.keys()


func is_trodden(cell: Vector2i) -> bool:
	return _trodden.has(cell)


## มีรอยเท้าชัดพอที่หญ้าหรือต้นไม้ไม่ควรขึ้น แม้ยังไม่เป็นทาง
func is_worn(cell: Vector2i) -> bool:
	return _trodden.has(cell) or Town.cells_in(Rect2i(cell * PER_CELL, Vector2i(PER_CELL, PER_CELL))).any(func(spot: Vector2i) -> bool: return worn.get(spot, 0) >= WORN)


## คนหนึ่งเดินมาถึงตรงนี้ is_soft(ช่อง) คือพื้นที่เป็นรอยได้ คืนช่องที่เพิ่งกลายเป็นทาง
func step(who: int, place: Vector2, is_soft: Callable) -> Array[Vector2i]:
	var spot := spot_at(place)
	var found: Array[Vector2i] = []
	if not enabled or _last.get(who, Vector2i.MIN) == spot:
		return found
	_last[who] = spot
	if is_soft_edged:
		if is_soft.call(cell_of(spot)) or beside_road.call(place):
			_tread(place, is_soft, found)
		return found
	if not is_soft.call(cell_of(spot)):
		return found
	_press(spot, WEAR, found)
	for side in Town.NEIGHBORS:
		if cell_of(spot + side) == cell_of(spot) or is_soft.call(cell_of(spot + side)):
			_press(spot + side, BESIDE, found)
	version += 1
	return found


## กดรอบเท้าเป็นวง ใกล้เท้ามากกว่า
func _tread(place: Vector2, is_soft: Callable, found: Array[Vector2i]) -> void:
	var foot := (place + Vector2(0.5, 0.5)) * PER_CELL - Vector2(0.5, 0.5)
	for near in Town.cells_in(Rect2i(spot_at(place), Vector2i.ONE).grow(1)):
		var much := roundi(WEAR * 1.35 * (1.0 - foot.distance_to(near) / FOOT))
		if much > 0 and (is_soft.call(cell_of(near)) or beside_road.call((Vector2(near) + Vector2(0.5, 0.5)) / PER_CELL - Vector2(0.5, 0.5))):
			_press(near, much, found)
	version += 1


func _press(spot: Vector2i, much: int, found: Array[Vector2i]) -> void:
	var before: int = worn.get(spot, 0)
	worn[spot] = mini(before + much, MOST)
	var cell := cell_of(spot)
	if before < BARE and worn[spot] >= BARE and not _trodden.has(cell) and _is_path(cell):
		_trodden[cell] = true
		found.append(cell)


func _is_path(cell: Vector2i) -> bool:
	var bare := 0
	for spot in Town.cells_in(Rect2i(cell * PER_CELL, Vector2i(PER_CELL, PER_CELL))):
		if worn.get(spot, 0) >= BARE:
			bare += 1
	return bare >= ENOUGH


## หญ้าขึ้นคืนหนึ่งชั่วโมง คืนช่องที่ไม่เป็นทางแล้ว
func fade() -> Array[Vector2i]:
	_last.clear()
	if worn.is_empty():
		return []
	for spot: Vector2i in worn.keys():
		if worn[spot] <= FADE:
			worn.erase(spot)
		else:
			worn[spot] -= FADE
	version += 1
	var lost: Array[Vector2i] = []
	for cell: Vector2i in _trodden.keys():
		if not _is_path(cell):
			_trodden.erase(cell)
			lost.append(cell)
	return lost


func to_data() -> Dictionary:
	var spots := PackedInt32Array()
	for spot in worn:
		spots.append_array([spot.x, spot.y, worn[spot]])
	return {"spots": spots, "last": _last.duplicate(), "trodden": _trodden.keys()}


func load_data(data: Dictionary) -> void:
	worn.clear()
	_last.clear()
	_trodden.clear()
	var spots: PackedInt32Array = data.get("spots", PackedInt32Array())
	for i in range(0, spots.size(), 3):
		worn[Vector2i(spots[i], spots[i + 1])] = spots[i + 2]
	for who: int in data.get("last", {}):
		_last[who] = data.last[who]
	for cell: Vector2i in data.get("trodden", []):
		_trodden[cell] = true
	version += 1
