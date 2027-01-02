class_name Building
extends RefCounted

var id: int
var type: StringName
## ช่องที่ x และ y น้อยที่สุดของฐาน
var origin: Vector2i
var size: int
## บ้านในย่านที่ระบายไว้มีขนาดตามผัง ไม่จำเป็นต้องเป็นสี่เหลี่ยมจัตุรัส เป็นศูนย์ถ้าใช้ size
var extent := Vector2i.ZERO
## อยู่ในย่านที่ระบายไว้ จึงเปลี่ยนรูปตามที่ว่างได้
var in_quarter := false
## วางอิสระ ไม่ตรงช่อง: จุดกลางเป็นหน่วยช่อง และทิศหน้าบ้านเป็นเรเดียน ใช้แทน origin กับ facing
var is_free := false
var spot := Vector2.ZERO
var heading := 0.0
## คนที่ยังอยู่ได้ระหว่างต่อเติม 0 คือเพิ่งเริ่มสร้าง
var kept := 0
## บ้านในย่านที่อยู่กับที่ ผังใหม่แบ่งแปลงรอบๆ หลังนี้ (Quarter.make_room)
var held := false
## แนวของละแวกตอนที่บ้านในย่านขึ้น (HomeRules) ป่าหมดทีหลังบ้านก็ไม่เปลี่ยนหลังคา
var style: StringName
## ติดถนนที่เชื่อมไปถึงศาลากลางหรือไม่ ถ้าไม่ อาคารใช้งานไม่ได้
var connected := false
## ติดถนนแล้วแต่อาจยังสร้างไม่เสร็จ
var on_road := false
## แรงงานที่เหลือกว่าจะสร้างเสร็จ หน่วยเป็นวินาทีของหนึ่งคน
var labor_left := 0.0
## แบบบ้าน 0 ถึง BuildingTypes.COTTAGE_VARIANTS - 1
var variant := 0
## ทิศที่ผู้เล่นหมุนไว้ -1 คือหันหาถนนเอง
var turned := -1
## ทิศหน้าบ้านจริง 0 ใต้ (y มากขึ้น) 1 ตะวันออก 2 เหนือ 3 ตะวันตก
var facing := 0
## พื้นที่บ้านใหญ่ที่รวมจากบ้าน 4 หลัง ขนาดเป็นศูนย์ถ้ายังเป็นบ้านเดี่ยว
var block := Rect2i()
## 0 บ้านธรรมดา 1 บ้านที่ยกระดับแล้ว
var tier := 0
## ต่อเติมสูงขึ้นเองเพราะติดถนนกี่ขั้นแล้ว (HomeGrowth)
var grown := 0
## ยังเป็นเต็นท์บนที่เช่า คนในบ้านยังเก็บเงินสร้างบ้านไม่พอ (Leases)
var is_tent := false
## เหรียญที่คนในเต็นท์หยอดไว้สร้างบ้าน
var fund := 0
## ของที่พร้อมให้มาเก็บ ใช้กับไร่ กระท่อมพราน และคอกแกะ
var ready := 0.0
## กำลังไฟไหม้ ห้ามรวมหรือต่อเติมจนกว่าจะดับ (Fires ตั้งให้ ไม่ต้องบันทึก)
var is_burning := false
## น้ำในโอ่งของบ้าน 0 ถึง 1 (Water)
var water := 1.0
## หมายเลขชาวบ้านที่เปิดร้านนี้เองในย่านงาน 0 คือของเมือง (WorkQuarter)
var keeper := 0
## เรื่องด่วนที่หัวหน้าหมู่บ้านสั่ง คนมาช่วยสร้างหลังนี้ก่อน
var is_urgent := false
## 0 ถึง 1 กระท่อมพรานที่มีป่ารอบน้อยจะได้น้อยลง
var efficiency := 1.0
## จุดเด่นของที่ดินใต้อาคาร (Virtues.Kind) -1 คือที่ธรรมดา คิดใหม่จาก Production.refresh ไม่ต้องบันทึก
var land := -1
## เลเวลของอาคาร (BuildingLevels) เซฟเก่าเป็นเลเวลสูงสุดทั้งหมด บ้านไม่ใช้ค่านี้
var level := BuildingLevels.LAST
## กำลังเปลี่ยนเป็นเลเวลถัดไป ยังใช้งานได้ระหว่างนั้น
var is_rising := false
## เพิ่งเปลี่ยนเลเวลเสร็จ Uplift อ่านแล้วล้าง ไม่ต้องบันทึก
var was_raised := false
## กำลังซ่อมส่วนที่พัง ยังใช้งานได้ระหว่างนั้น (Ramparts)
var is_mending := false
## แปลงนี้ยังมีต้นไม้หรือหินขวางอยู่ สร้างและใช้งานไม่ได้จนกว่าจะโล่ง (T171) Town คิดใหม่เองทุกครั้งที่เมืองเปลี่ยน ไม่ต้องบันทึก
var awaits_ground := false
## ของและเหรียญที่จ่ายไปกับแปลงนี้ รื้อแล้วได้คืนบางส่วน (PlotWorks)
var paid: Dictionary[int, int] = {}
var paid_coins := 0
## ช่องใต้ซุ้มประตูกำแพง คนและถนนผ่านได้ จึงไม่อยู่ใน cells()
var passage: Array[Vector2i] = []


var _cells: Array[Vector2i] = []
var _beside: Array[Vector2i] = []
var _frame := Rect2i()


func is_done() -> bool:
	return labor_left <= 0.0


## 0 เพิ่งวาง, 1 เสร็จแล้ว
func progress() -> float:
	if is_tent:
		return 1.0
	return clampf(1.0 - labor_left / labor_total(), 0.0, 1.0)


func labor_total() -> float:
	if type in BuildingTypes.PLOTS:
		return PlotWorks.seconds_of(type, tier + (1 if is_rising else 0))
	if is_mending:
		return Ramparts.MEND_LABOR
	if is_rising:
		return BuildingLevels.raise_labor(type, level, level + 1) * scale()
	return 0.0 if is_tent else BuildingTypes.HOME_LABOR[area()] if in_quarter else BuildingLevels.labor(type, level) * scale()


## ราคาและแรงงานเทียบกับขนาดปกติ กำแพงคิดตามความยาว
func scale() -> float:
	return extent.x / float(BuildingTypes.WALL_USUAL) if type == BuildingTypes.RAMPART and extent else 1.0


## ใช้งานได้แล้ว บ้านที่กำลังต่อเติมคนยังอยู่ได้
func is_open() -> bool:
	return not awaits_ground and (is_done() or kept > 0 or is_rising or is_mending)


## วางอิสระ size คือกว้างและลึกเมื่อมองจากหน้าบ้าน
func set_free(at: Vector2, towards: float) -> void:
	is_free = true
	spot = at
	heading = towards
	origin = Vector2i(at.round())
	facing = posmod(roundi(towards / (PI / 2.0)), 4)
	turned = facing
	_cells = Plot.cells_of(spot, Vector2(front()), heading)
	_beside = Plot.cells_of(spot, Vector2(front()), heading, Town.NEXT_TO).filter(func(cell: Vector2i) -> bool: return cell not in _cells)
	if type == BuildingTypes.RAMPART:
		var is_way := func(cell: Vector2i) -> bool: return absf(Plot.inside(cell, spot, heading).x) <= BuildingTypes.WALL_WAY
		passage = _cells.filter(is_way)
		_cells = _cells.filter(func(cell: Vector2i) -> bool: return not is_way.call(cell))
		# กลางกำแพงคือช่องประตูซึ่งไม่ใช่ของกำแพง ใช้ช่องที่ใกล้ที่สุดเป็นช่องหลัก
		for cell in _cells:
			if origin in passage or spot.distance_squared_to(cell) < spot.distance_squared_to(origin):
				origin = cell
	_frame = Rect2i(origin, Vector2i.ONE)
	for cell in _cells:
		_frame = _frame.merge(Rect2i(cell, Vector2i.ONE))


func set_plain() -> void:
	is_free = false
	_cells.clear()
	_beside.clear()


## ช่องที่อาคารใช้
func cells() -> Array[Vector2i]:
	return _cells if is_free else Town.cells_in(footprint())


## ช่องที่ยืนติดอาคารได้ เฉพาะอาคารที่วางอิสระ
func beside() -> Array[Vector2i]:
	return _beside


func middle() -> Vector2:
	return spot if is_free else Vector2(origin) + Vector2(footprint().size - Vector2i.ONE) / 2.0


## มุมที่หน้าบ้านหันไป เรเดียน
func yaw() -> float:
	return heading if is_free else facing * PI / 2.0


## พื้นที่ของตัวอาคาร ไม่ขึ้นกับว่าเอียงทับกี่ช่อง
func area() -> int:
	return extent.x * extent.y if extent else size * size


## กรอบตรงที่คลุมทุกช่องของอาคาร
func footprint() -> Rect2i:
	if is_free:
		return _frame
	return Rect2i(origin, extent if extent else Vector2i(size, size))


## กว้างและลึกเมื่อมองจากหน้าบ้าน
func front() -> Vector2i:
	if is_free:
		return extent if extent else Vector2i(size, size)
	var rect := footprint()
	return rect.size if facing % 2 == 0 else Vector2i(rect.size.y, rect.size.x)


func is_merged() -> bool:
	return block.has_area()


## บ้านหลังบนสุดเป็นตัวแทนของบ้านใหญ่
func is_block_anchor() -> bool:
	return is_merged() and block.position == origin
