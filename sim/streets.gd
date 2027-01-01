class_name Streets
extends RefCounted
## ถนนแต่ละช่องเป็นแบบไหนและมีอะไรตั้งอยู่ ดูจากสิ่งรอบช่องเท่านั้น จึงไม่ต้องบันทึก
## ถนนกว้างเป็นลาน ข้ามน้ำเป็นสะพาน ยื่นลงน้ำแล้วไม่ถึงอีกฝั่งเป็นท่าเรือ

enum Kind { STREET, PLAZA, QUAY, BRIDGE, STONE_BRIDGE, PIER }
enum Thing { FOUNTAIN, STALL, BENCH, TREE, STATUE, BED }
## ผิวทาง เพิ่มแบบใหม่ต่อท้ายเท่านั้น เลือกวางได้สามแบบคือ PATH BOARDS COBBLE ที่เหลือมีเฉพาะเซฟเก่า
enum Way { PATH, GRAVEL, COBBLE, LOGS, PLANKS, STEPS, BRICK, BOARDS }
const WAY_NAMES: Dictionary[Way, String] = {Way.PATH: "ทางดิน", Way.GRAVEL: "ทางดิน", Way.COBBLE: "ทางหิน", Way.LOGS: "ทางดิน", Way.PLANKS: "ทางดิน", Way.STEPS: "ทางดิน", Way.BRICK: "ทางหิน", Way.BOARDS: "ทางไม้"}
## ทางเก่าที่เลิกใช้หน้าตาเหมือนแบบใหม่ที่ใกล้สุด
const LOOKS: Dictionary[Way, Way] = {Way.LOGS: Way.PATH, Way.PLANKS: Way.PATH, Way.GRAVEL: Way.PATH, Way.STEPS: Way.PATH, Way.BRICK: Way.COBBLE}

## สะพานหินต้องข้ามน้ำไม่เกินกี่ช่อง และมีบ้านหรืออาคารใกล้ๆ กี่หลัง
const STONE_SPAN := 3
const STONE_HOMES := 3
const NEAR := 2
## น้ำพุต้องมีอาคารรอบลานกี่หลัง และห่างน้ำพุอื่นกี่ช่อง
const FOUNTAIN_HOMES := 2
const FOUNTAIN_NEAR := 4
const FOUNTAIN_APART := 7
## ลานใหญ่กลางเมืองได้รูปปั้นวีรชนแทนน้ำพุ: โล่งรอบตัวกี่ช่อง มีอาคารรอบๆ กี่หลัง และห่างรูปปั้นอื่นกี่ช่อง
const STATUE_OPEN := 2
const STATUE_HOMES := 5
const STATUE_NEAR := 5
const STATUES_APART := 12
## โคมที่ขึ้นเองตามถนนในเมือง เรียงห่างกันกี่ช่อง และถนนที่ห่างอาคารเกินกี่ช่องไม่มีโคม
const LAMP_EVERY := 5
const LAMP_NEAR := 3


## ช่องถนนที่มีโคมขึ้นเอง ภาพและตรรกะใช้รายการเดียวกัน
static func lamp_cells(town: Town) -> Array[Vector2i]:
	if not town.arranges_itself:
		return []
	return town.road_cells().filter(func(cell: Vector2i) -> bool:
		return posmod(cell.x + cell.y, LAMP_EVERY) == 0 and not town.street_things().has(cell) and not town.is_stairs(cell) \
			and Town.NEIGHBORS.any(func(side: Vector2i) -> bool: return not town.has_road(cell + side)) \
			and Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(LAMP_NEAR)).any(func(near: Vector2i) -> bool: return town.building_at(near) != null))


static func look_of(way: Way) -> Way:
	return LOOKS.get(way, way)


static func kinds(town: Town) -> Dictionary[Vector2i, Kind]:
	var found: Dictionary[Vector2i, Kind] = {}
	for cell in town.road_cells():
		if town.is_water(cell):
			continue
		found[cell] = Kind.STREET
		# ทางดินเลียบน้ำเป็นตลิ่งธรรมชาติ ไม่ก่อขอบท่า เกมที่มีแต่ทางไม่ก่อเลย
		if town.is_simple or town.way_of(cell) in [Way.PATH, Way.STEPS, Way.BOARDS] or town.is_drawn(cell):
			continue
		for step in Town.NEIGHBORS:
			if town.is_water(cell + step) and not town.has_road(cell + step):
				found[cell] = Kind.QUAY
	# ลานคือช่องที่อยู่ในสี่เหลี่ยม 3x3 ที่เป็นถนนทั้งหมด กว้างแค่สองช่องยังเป็นถนนใหญ่
	for cell in found.keys():
		var block := Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1))
		if block.all(func(near: Vector2i) -> bool: return found.has(near) and town.way_of(near) not in [Way.PATH, Way.LOGS, Way.PLANKS, Way.STEPS, Way.BOARDS] and town.is_broad(near)):
			for near in block:
				found[near] = Kind.PLAZA
	for part in crossings(town, town.road_cells()):
		var kind := _crossing_kind(town, part)
		for cell in part:
			found[cell] = kind
	return found


## ถนนเหนือน้ำที่ต่อกัน แยกเป็นกลุ่ม
static func crossings(town: Town, roads: Array[Vector2i]) -> Array[Array]:
	var left: Dictionary[Vector2i, bool] = {}
	for cell in roads:
		if town.is_water(cell):
			left[cell] = true
	var parts: Array[Array] = []
	while not left.is_empty():
		var part: Array[Vector2i] = [left.keys()[0]]
		left.erase(part[0])
		var head := 0
		while head < part.size():
			for step in Town.NEIGHBORS:
				var next := part[head] + step
				if left.erase(next):
					part.append(next)
			head += 1
		parts.append(part)
	return parts


## ฝั่งที่กลุ่มนี้แตะ แยกเป็นคนละฝั่งเมื่อไม่ติดกัน
static func shores(town: Town, part: Array) -> Array[Array]:
	var banks: Dictionary[Vector2i, bool] = {}
	for cell: Vector2i in part:
		for step in Town.NEIGHBORS:
			if town.world.is_plain(cell + step):
				banks[cell + step] = true
	var sides: Array[Array] = []
	while not banks.is_empty():
		var side: Array[Vector2i] = [banks.keys()[0]]
		banks.erase(side[0])
		var head := 0
		while head < side.size():
			for near in Town.cells_in(Rect2i(side[head], Vector2i.ONE).grow(1)):
				if banks.erase(near):
					side.append(near)
			head += 1
		sides.append(side)
	return sides


static func _crossing_kind(town: Town, part: Array) -> Kind:
	# ต้องมีถนนรับทั้งสองฝั่งจึงเป็นสะพาน
	var ends := shores(town, part).filter(func(side: Array) -> bool: return side.any(town.has_road))
	if ends.size() < 2:
		return Kind.PIER
	var rect := Rect2i(part[0], Vector2i.ONE)
	for cell: Vector2i in part:
		rect = rect.expand(cell).expand(cell + Vector2i.ONE)
	if maxi(rect.size.x, rect.size.y) <= STONE_SPAN and _buildings_near(town, rect, NEAR) >= STONE_HOMES:
		return Kind.STONE_BRIDGE
	return Kind.BRIDGE


## ของบนลาน แต่ละชิ้นคือ [ชนิด, ทิศที่หันหน้า, กลางลาน] ทิศเดียวกับ Building.facing น้ำพุกับรูปปั้นไม่มีกลางลาน
static func things(town: Town, all: Dictionary[Vector2i, Kind]) -> Dictionary[Vector2i, Array]:
	var found: Dictionary[Vector2i, Array] = {}
	var plaza: Dictionary[Vector2i, bool] = {}
	for cell in all:
		if all[cell] == Kind.PLAZA:
			plaza[cell] = true
	var inner: Array[Vector2i] = []
	for cell in plaza:
		if Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).all(func(near: Vector2i) -> bool: return plaza.has(near)):
			inner.append(cell)
	# ช่องที่อยู่กลางลานที่สุดได้น้ำพุก่อน ลำดับไม่ขึ้นกับว่าวางช่องไหนก่อน
	var depth: Dictionary[Vector2i, int] = {}
	for cell in inner:
		depth[cell] = _open_around(cell, plaza)
	# ลานรูปยาวหรือเบี้ยว ให้ใกล้จุดกึ่งกลางของช่องกลางลานทั้งหมด
	var sum := Vector2i.ZERO
	for cell in inner:
		sum += cell
	var off: Dictionary[Vector2i, int] = {}
	for cell in inner:
		off[cell] = (cell * inner.size() - sum).length_squared()
	inner.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		if depth[a] != depth[b]:
			return depth[a] > depth[b]
		return off[a] < off[b] if off[a] != off[b] else a < b)
	var fountains: Array[Vector2i] = []
	for cell in inner:
		if _buildings_near(town, Rect2i(cell, Vector2i.ONE), FOUNTAIN_NEAR) >= FOUNTAIN_HOMES \
				and not fountains.any(func(other: Vector2i) -> bool: return (other - cell).length() < FOUNTAIN_APART):
			var is_grand := town.era >= Eras.Era.TOWN and depth[cell] >= STATUE_OPEN and _buildings_near(town, Rect2i(cell, Vector2i.ONE), STATUE_NEAR) >= STATUE_HOMES \
				and not fountains.any(func(other: Vector2i) -> bool: return found[other][0] == Thing.STATUE and (other - cell).length() < STATUES_APART)
			fountains.append(cell)
			found[cell] = [Thing.STATUE if is_grand else Thing.FOUNTAIN, 0]
	# ลานที่ไม่มีน้ำพุจัดรอบกลางลานแบบเดียวกัน
	var middles := fountains.duplicate()
	for cell in inner:
		if not middles.any(func(other: Vector2i) -> bool: return (other - cell).length() < FOUNTAIN_APART):
			middles.append(cell)
	for middle in middles:
		_furnish(town, plaza, middle, found)
	return found


## จัดของสมมาตรรอบกลางลาน: ม้านั่งซ้ายขวาหันเข้ากลาง ต้นไม้ที่มุมด้านโล่ง แปลงดอกไม้เตี้ยที่มุมด้านที่มีหน้าร้าน แนวกลางโล่งให้คนเดิน
static func _furnish(town: Town, plaza: Dictionary[Vector2i, bool], middle: Vector2i, found: Dictionary[Vector2i, Array]) -> void:
	var half := _half_of(middle, plaza)
	# ลานยาวตามแนวตั้ง หมุนแบบไปตามด้านยาว
	var is_tall := half.y > half.x
	var wide := maxi(half.x, half.y)
	var deep := mini(half.x, half.y)
	var at := func(along: int, over: int) -> Vector2i: return middle + (Vector2i(over, along) if is_tall else Vector2i(along, over))
	if wide < 2:
		# ลานเล็กมีแค่ม้านั่งคู่ ด้านที่ไม่มีอาคาร
		for side: int in [1, -1]:
			if _put_pair(town, plaza, at.call(-1, side), at.call(1, side), Thing.BENCH, middle, found, Vector2i(0, -side) if not is_tall else Vector2i(-side, 0)):
				return
		return
	var far := 2 if wide == 2 else clampi(wide - 1, 2, 4)
	_put_pair(town, plaza, at.call(-far, 0), at.call(far, 0), Thing.BENCH, middle, found)
	if deep < 2:
		return
	var out := 2 if deep == 2 else clampi(deep - 1, 2, 4)
	for side: int in [-1, 1]:
		var a: Vector2i = at.call(-far, side * out)
		var b: Vector2i = at.call(far, side * out)
		var is_front := [a, b].any(func(cell: Vector2i) -> bool: return _buildings_near(town, Rect2i(cell, Vector2i.ONE), 2) > 0)
		_put_pair(town, plaza, a, b, Thing.BED if is_front else Thing.TREE, middle, found)


## วางเป็นคู่หรือไม่วางเลย ไม่ชิดอาคาร ไม่ขวางปากทาง toward คือทิศที่ม้านั่งหัน ว่างคือหันเข้ากลางลาน
static func _put_pair(town: Town, plaza: Dictionary[Vector2i, bool], a: Vector2i, b: Vector2i, thing: Thing, middle: Vector2i, found: Dictionary[Vector2i, Array], toward := Vector2i.ZERO) -> bool:
	for cell: Vector2i in [a, b]:
		if not plaza.has(cell) or found.has(cell):
			return false
		for step in Town.NEIGHBORS:
			if town.building_at(cell + step) or (town.has_road(cell + step) and not plaza.has(cell + step)):
				return false
	for cell: Vector2i in [a, b]:
		var inward := toward if toward != Vector2i.ZERO else (middle - cell).sign()
		var facing: int = [1, 0, 3, 2][maxi(Town.NEIGHBORS.find(inward), 0)]
		found[cell] = [thing, facing if thing == Thing.BENCH else 0, middle]
	return true


## ครึ่งกว้างและครึ่งลึกของสี่เหลี่ยมใหญ่สุดรอบ middle ที่เป็นลานทั้งหมด
static func _half_of(middle: Vector2i, plaza: Dictionary[Vector2i, bool]) -> Vector2i:
	var even := _open_around(middle, plaza)
	var half := Vector2i(even, even)
	var is_open := func(size: Vector2i) -> bool:
		return Town.cells_in(Rect2i(middle - size, size * 2 + Vector2i.ONE)).all(func(cell: Vector2i) -> bool: return plaza.has(cell))
	for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		while maxi(half.x, half.y) < 6 and is_open.call(half + step):
			half += step
	return half


## ลานโล่งรอบช่องนี้กว้างแค่ไหน
static func _open_around(cell: Vector2i, plaza: Dictionary[Vector2i, bool]) -> int:
	var reach := 1
	while reach < 6 and Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(reach + 1)).all(func(near: Vector2i) -> bool: return plaza.has(near)):
		reach += 1
	return reach


static func _buildings_near(town: Town, rect: Rect2i, reach: int) -> int:
	var seen: Dictionary[int, bool] = {}
	for cell in Town.cells_in(rect.grow(reach)):
		var building := town.building_at(cell)
		if building:
			seen[building.id] = true
	return seen.size()
