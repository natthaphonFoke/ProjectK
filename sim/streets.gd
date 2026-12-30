class_name Streets
extends RefCounted
## ถนนแต่ละช่องเป็นแบบไหนและมีอะไรตั้งอยู่ ดูจากสิ่งรอบช่องเท่านั้น จึงไม่ต้องบันทึก
## ถนนกว้างเป็นลาน ข้ามน้ำเป็นสะพาน ยื่นลงน้ำแล้วไม่ถึงอีกฝั่งเป็นท่าเรือ

enum Kind { STREET, PLAZA, QUAY, BRIDGE, STONE_BRIDGE, PIER }
enum Thing { FOUNTAIN, STALL, BENCH, TREE, STATUE }
## ผิวทางที่ผู้เล่นเลือก: ทางดินแคบพอดีตัวคน ทางกรวด และถนนปูหิน เพิ่มแบบใหม่ต่อท้ายเท่านั้น
enum Way { PATH, GRAVEL, COBBLE, LOGS, PLANKS, STEPS, BRICK }
const WAY_NAMES: Dictionary[Way, String] = {Way.PATH: "ทางดินเล็ก", Way.GRAVEL: "ทางกรวด", Way.COBBLE: "ถนนหิน", Way.LOGS: "ทางดินขอบไม้", Way.PLANKS: "ทางเดินไม้", Way.STEPS: "ทางแผ่นหิน", Way.BRICK: "ถนนหินแผ่น"}

## สะพานหินต้องข้ามน้ำไม่เกินกี่ช่อง และมีบ้านหรืออาคารใกล้ๆ กี่หลัง
const STONE_SPAN := 3
const STONE_HOMES := 3
const NEAR := 2
## น้ำพุต้องมีอาคารรอบลานกี่หลัง และห่างน้ำพุอื่นกี่ช่อง
const FOUNTAIN_HOMES := 2
const FOUNTAIN_NEAR := 3
const FOUNTAIN_APART := 7
## ลานใหญ่กลางเมืองได้รูปปั้นวีรชนแทนน้ำพุ: โล่งรอบตัวกี่ช่อง มีอาคารรอบๆ กี่หลัง และห่างรูปปั้นอื่นกี่ช่อง
const STATUE_OPEN := 2
const STATUE_HOMES := 5
const STATUE_NEAR := 5
const STATUES_APART := 12
## โอกาสเป็นร้อยละของของริมลาน แผงขายของอยู่หน้าอาคารเท่านั้น
const STALL_CHANCE := 40
const STALL_APART := 2
const BENCH_CHANCE := 30
const TREE_CHANCE := 22


## โคมที่ขึ้นเองตามถนนในเมือง เรียงห่างกันกี่ช่อง และถนนที่ห่างอาคารเกินกี่ช่องไม่มีโคม
const LAMP_EVERY := 5
const LAMP_NEAR := 3


## ช่องถนนที่มีโคมขึ้นเอง ภาพและตรรกะใช้รายการเดียวกัน
static func lamp_cells(town: Town) -> Array[Vector2i]:
	return town.road_cells().filter(func(cell: Vector2i) -> bool:
		return posmod(cell.x + cell.y, LAMP_EVERY) == 0 and not town.street_things().has(cell) and not town.is_stairs(cell) \
			and Town.NEIGHBORS.any(func(side: Vector2i) -> bool: return not town.has_road(cell + side)) \
			and Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(LAMP_NEAR)).any(func(near: Vector2i) -> bool: return town.building_at(near) != null))


static func kinds(town: Town) -> Dictionary[Vector2i, Kind]:
	var found: Dictionary[Vector2i, Kind] = {}
	for cell in town.road_cells():
		if town.is_water(cell):
			continue
		found[cell] = Kind.STREET
		# ทางดินเลียบน้ำเป็นตลิ่งธรรมชาติ ไม่ก่อขอบท่า
		if town.way_of(cell) in [Way.PATH, Way.STEPS] or town.is_drawn(cell):
			continue
		for step in Town.NEIGHBORS:
			if town.is_water(cell + step) and not town.has_road(cell + step):
				found[cell] = Kind.QUAY
	# ลานคือช่องที่อยู่ในสี่เหลี่ยม 3x3 ที่เป็นถนนทั้งหมด กว้างแค่สองช่องยังเป็นถนนใหญ่
	for cell in found.keys():
		var block := Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1))
		if block.all(func(near: Vector2i) -> bool: return found.has(near) and town.way_of(near) not in [Way.PATH, Way.LOGS, Way.PLANKS, Way.STEPS] and town.is_broad(near)):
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


## ของบนลาน แต่ละชิ้นคือ [ชนิด, ทิศที่หันหน้า] ทิศเดียวกับ Building.facing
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
	var is_inner: Dictionary[Vector2i, bool] = {}
	for cell in inner:
		is_inner[cell] = true
	var stalls: Array[Vector2i] = []
	var edge := plaza.keys()
	edge.sort()
	for cell: Vector2i in edge:
		if is_inner.has(cell):
			continue
		# หันหน้าเข้ากลางลาน และไม่ขวางถนนที่ออกจากลาน
		var inward := Vector2i.ZERO
		var is_gate := false
		var has_building := false
		for step in Town.NEIGHBORS:
			if is_inner.has(cell + step):
				inward = step
			is_gate = is_gate or (town.has_road(cell + step) and not plaza.has(cell + step))
			has_building = has_building or town.building_at(cell + step) != null
		if inward == Vector2i.ZERO or is_gate:
			continue
		var roll := absi(hash(cell)) % 100
		var facing := Town.NEIGHBORS.find(inward)
		facing = [1, 0, 3, 2][facing]
		if has_building and roll < STALL_CHANCE and not stalls.any(func(other: Vector2i) -> bool: return (other - cell).length() < STALL_APART):
			stalls.append(cell)
			found[cell] = [Thing.STALL, facing]
		elif roll >= STALL_CHANCE and roll < STALL_CHANCE + BENCH_CHANCE:
			found[cell] = [Thing.BENCH, facing]
		elif roll >= 100 - TREE_CHANCE:
			found[cell] = [Thing.TREE, facing]
	return found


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
