class_name WorkSystem
extends RefCounted
## พาชาวบ้านทำงานครบวงจร: ไปที่เขตงาน เก็บของ ขนกลับ แล้วส่งเข้าคลัง

## ของที่ขนได้ต่อรอบ
const LOAD := 5
## วินาทีที่คนไม่มีทักษะใช้เก็บของหนึ่งรอบ
const GATHER_TIME := 3.0
## ความเร็วที่เพิ่มต่อระดับทักษะ ระดับ 10 เร็วเป็นสองเท่า
const SPEED_PER_LEVEL := 0.1
## ยิ่งมาก คนยิ่งเลือกงานที่ตัวเองถนัด
const SKILL_WEIGHT := 0.4
## ความสำคัญเพิ่มเท่านี้เมื่อของต่ำกว่าเป้าต่ำ
const URGENT_FACTOR := 1.5
const MIN_NEED := 0.2
## ระยะกี่ช่องที่ทำให้คะแนนเหลือครึ่งหนึ่ง
const DISTANCE_SCALE := 20.0
const RETRY_TIME := 1.0

var _world: WorldMap
var _town: Town
var _zones: WorkZones
var _pathfinder: Pathfinder
var _villagers: Array[Villager]


func _init(world: WorldMap, town: Town, zones: WorkZones, pathfinder: Pathfinder, villagers: Array[Villager]) -> void:
	_world = world
	_town = town
	_zones = zones
	_pathfinder = pathfinder
	_villagers = villagers


## ให้งานที่คะแนนสูงสุด คืน false ถ้าไม่มีงานให้ทำ
func assign(villager: Villager) -> bool:
	var claimed: Dictionary[Vector2i, bool] = {}
	var expected: Dictionary[int, int] = {}
	for kind: int in Goods.Kind.values():
		expected[kind] = _town.stock.amount(kind)
	# นับของที่คนอื่นกำลังหาอยู่ด้วย คนงานจึงกระจายกันเอง ไม่แห่ไปทำอย่างเดียว
	for other in _villagers:
		match other.task:
			Villager.Task.GO_TO_WORK, Villager.Task.GATHER:
				claimed[other.work_cell] = true
				expected[_world.goods_at(other.work_cell)] += LOAD
			Villager.Task.HAUL:
				expected[other.carried_kind] += other.carried
	var nearest := _nearest_cells(villager, claimed)
	var best_score := 0.0
	for kind in nearest:
		if not _town.stock.wants(kind) or expected[kind] >= _town.stock.stop_amount(kind):
			continue
		var score := score_of(villager, kind, expected[kind], villager.position.distance_to(nearest[kind]))
		if score > best_score:
			best_score = score
			villager.work_cell = nearest[kind]
	if best_score == 0.0:
		return false
	villager.task = Villager.Task.GO_TO_WORK
	villager.rest_time = 0.0
	villager.walk_to(villager.work_cell, _pathfinder)
	return true


## คะแนนงาน = ความขาดแคลน x ความถนัด / ระยะทาง
func score_of(villager: Villager, kind: Goods.Kind, expected: int, distance: float) -> float:
	var need := maxf(1.0 - float(expected) / _town.stock.stop_amount(kind), MIN_NEED)
	if expected < _town.stock.low_target(kind):
		need *= URGENT_FACTOR
	var skill := 1.0 + SKILL_WEIGHT * villager.skill_level(Skills.FOR_GOODS[kind])
	return need * skill / (1.0 + distance / DISTANCE_SCALE)


## ช่องงานว่างที่ใกล้ที่สุดของของแต่ละชนิด
func _nearest_cells(villager: Villager, claimed: Dictionary[Vector2i, bool]) -> Dictionary[int, Vector2i]:
	var nearest: Dictionary[int, Vector2i] = {}
	var distances: Dictionary[int, float] = {}
	for cell in _zones.cells():
		var kind := _world.goods_at(cell)
		var distance := villager.position.distance_squared_to(cell)
		if distance < distances.get(kind, INF) and not claimed.has(cell) \
				and _pathfinder.is_reachable(villager.cell(), cell):
			nearest[kind] = cell
			distances[kind] = distance
	return nearest


## เรียกทุก tick เมื่อมีงานและไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	if villager.rest_time > 0.0:
		villager.rest_time -= delta
		return
	match villager.task:
		Villager.Task.GO_TO_WORK:
			if villager.cell() == villager.work_cell:
				villager.task = Villager.Task.GATHER
				var skill := Skills.FOR_GOODS[_world.goods_at(villager.work_cell)]
				villager.work_left = GATHER_TIME / (1.0 + SPEED_PER_LEVEL * villager.skill_level(skill))
			elif not villager.walk_to(villager.work_cell, _pathfinder):
				villager.drop_task()
		Villager.Task.GATHER:
			villager.work_left -= delta
			if villager.work_left <= 0.0:
				_pick_up(villager)
		Villager.Task.HAUL:
			_haul(villager)


## เลิกงานที่ผู้เล่นยกเลิกเขตไปแล้ว คนที่ถือของอยู่ยังขนต่อจนส่งเสร็จ
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and not _zones.has(villager.work_cell):
			villager.drop_task()


func _pick_up(villager: Villager) -> void:
	# เปลี่ยนเป็นขนของก่อนเก็บ เพราะช่องที่หมดจะถูกลบจากเขตงานทันที
	villager.task = Villager.Task.HAUL
	villager.carried_kind = _world.goods_at(villager.work_cell)
	villager.carried = _world.take(villager.work_cell, LOAD)
	var skill := Skills.FOR_GOODS[villager.carried_kind]
	villager.practice[skill] = villager.practice.get(skill, 0) + 1


func _haul(villager: Villager) -> void:
	var spots := _drop_spots(villager.carried_kind)
	if spots.has(villager.cell()):
		villager.carried -= _town.stock.add(villager.carried_kind, villager.carried)
		if villager.carried == 0:
			villager.drop_task()
		else:
			villager.rest_time = RETRY_TIME
		return
	var best := Vector2i.ZERO
	var best_distance := INF
	for cell in spots:
		var distance := villager.position.distance_squared_to(cell)
		if distance < best_distance and _pathfinder.is_reachable(villager.cell(), cell):
			best = cell
			best_distance = distance
	if best_distance == INF or not villager.walk_to(best, _pathfinder):
		villager.rest_time = RETRY_TIME


## ช่องข้างอาคารที่รับของชนิดนี้
func _drop_spots(kind: Goods.Kind) -> Dictionary[Vector2i, bool]:
	var spots: Dictionary[Vector2i, bool] = {}
	for building: Building in _town.buildings.values():
		if building.connected and kind in BuildingTypes.ACCEPTS.get(building.type, []):
			for cell in Town.adjacent_cells(building):
				if _pathfinder.is_walkable(cell):
					spots[cell] = true
	return spots
