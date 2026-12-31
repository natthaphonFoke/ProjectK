class_name Harvest
extends RefCounted
## ตัดไม้และขุดหินเองโดยไม่ต้องตีเขต ไล่จากต้นที่ใกล้โรงตัดไม้หรือโรงหินที่สุดออกไปทีละวง ยังไม่มีโรงก็นับจากศาลากลาง
## เขตที่ผู้เล่นตีเองมาก่อนเสมอ ไม่แตะต้นที่ปลูกเอง ต้นที่ขึ้นเองในเมือง และที่ในหมอก

const PLACES: Dictionary[int, StringName] = {Goods.Kind.WOOD: BuildingTypes.WOODCUTTER, Goods.Kind.STONE: BuildingTypes.QUARRY}
## คนไปทำพร้อมกันได้: เท่านี้ หรือสัดส่วนนี้ของเมือง บวกโรงละเท่านี้
const LEAST := 2
const SHARE := 0.12
const PER_PLACE := 3
## จำที่ใกล้สุดไว้กี่ช่องต่อจุดเริ่ม และหาไกลสุดกี่ช่อง
const KEEP := 24
const FARTHEST := 70

var enabled := false:
	set(on):
		enabled = on
		forget()
var _sim: Simulation
## ชนิดของ -> ช่องเรียงจากใกล้ไปไกล
var _cells: Dictionary[int, Array] = {}
## ช่องที่เริ่มเก็บไปแล้ว ต้นป่าที่เหลือไม้น้อยจึงไม่ถูกนึกว่าเป็นต้นที่ปลูกเอง
var _begun: Dictionary[Vector2i, bool] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


## เมืองหรือป่าเปลี่ยน คิดใหม่ครั้งหน้าที่มีคนถาม
func forget() -> void:
	_cells.clear()


func most_workers(kind: int) -> int:
	return maxi(LEAST, roundi(_sim.villagers.size() * SHARE)) + PER_PLACE * _places(kind).size()


func _places(kind: int) -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if building.type == PLACES[kind] and building.connected:
			found.append(building)
	return found


## เก็บช่องนี้ได้ไหม
func has(cell: Vector2i) -> bool:
	if not enabled or not _sim.world.in_bounds(cell):
		return false
	var left := _sim.world.remaining_at(cell)
	var kind := _sim.world.goods_at(cell)
	if left <= 0 or not PLACES.has(kind) or _sim.fog.is_hidden(cell) or _sim.town.has_road(cell):
		return false
	return kind != Goods.Kind.WOOD or not _sim.saplings.has(cell) and (left > Groves.YIELD or _begun.has(cell))


func begin(cell: Vector2i) -> void:
	if _sim.world.remaining_at(cell) > 0:
		_begun[cell] = true
	else:
		_begun.erase(cell)
		forget()


## ช่องที่ใกล้ที่สุดเรียงจากใกล้ไปไกล
func cells(kind: int) -> Array:
	if not _cells.has(kind):
		_cells[kind] = _nearest(kind)
	return _cells[kind]


## ช่องแรกที่ยังไม่มีคนจองและคนนี้เดินถึง NOWHERE ถ้าไม่มีหรือคนพอแล้ว
func next_for(villager: Villager, kind: int, claimed: Dictionary[Vector2i, bool]) -> Vector2i:
	if not enabled:
		return Town.NOWHERE
	var busy := 0
	for other in _sim.villagers:
		if other != villager and other.work_building == 0 and other.work_kind == kind and other.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and not _sim.zones.has(other.work_cell):
			busy += 1
	if busy >= most_workers(kind):
		return Town.NOWHERE
	for cell: Vector2i in cells(kind):
		if not claimed.has(cell) and _sim.pathfinder.is_reachable(villager.cell(), cell):
			return cell
	return Town.NOWHERE


func _nearest(kind: int) -> Array:
	var from: Array[Vector2] = []
	for building in _places(kind):
		from.append(building.middle())
	if from.is_empty():
		from.append(Vector2(_sim.world.heart))
	var far: Dictionary[Vector2i, float] = {}
	for start in from:
		var middle := Vector2i(start.round())
		var found: Array[Vector2i] = []
		var enough := FARTHEST
		var reach := 0
		while reach <= enough:
			for cell in _ring(middle, reach):
				if _sim.world.in_bounds(cell) and _sim.world.goods_at(cell) == kind and has(cell) and not _sim.pathfinder.is_cut_off(cell):
					found.append(cell)
					far[cell] = minf(far.get(cell, INF), start.distance_to(cell))
			# มุมของกรอบไกลกว่าด้าน ดูต่ออีกหน่อยจึงไม่พลาดช่องที่ใกล้จริงกว่า
			if found.size() >= KEEP and enough == FARTHEST:
				enough = mini(ceili(reach * 1.42), FARTHEST)
			reach += 1
	var sorted := far.keys()
	sorted.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return far[a] < far[b] if far[a] != far[b] else a < b)
	return sorted.slice(0, KEEP * from.size())


## ช่องบนขอบกรอบที่ห่างจากกลางเท่านี้
static func _ring(middle: Vector2i, reach: int) -> Array[Vector2i]:
	if reach == 0:
		return [middle]
	var found: Array[Vector2i] = []
	for i in range(-reach, reach):
		found.append(middle + Vector2i(i, -reach))
		found.append(middle + Vector2i(reach, i))
		found.append(middle + Vector2i(-i, reach))
		found.append(middle + Vector2i(-reach, -i))
	return found


func to_data() -> Dictionary:
	return {"enabled": enabled, "begun": _begun.keys()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_begun.clear()
	for cell: Vector2i in data.get("begun", []):
		_begun[cell] = true
