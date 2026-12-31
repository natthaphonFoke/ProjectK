class_name WorkSystem
extends RefCounted
## พาชาวบ้านทำงานครบวงจร: ไปที่เขตงาน เก็บของ ขนกลับ แล้วส่งเข้าคลัง

## ของที่ขนได้ต่อรอบ
const LOAD := 4
## วินาทีที่คนไม่มีทักษะใช้เก็บของหนึ่งรอบ
const GATHER_TIME: Dictionary[Goods.Kind, float] = {
	Goods.Kind.WOOD: 20.0, Goods.Kind.STONE: 22.0, Goods.Kind.CROPS: 22.0, Goods.Kind.MEAT: 22.0,
	Goods.Kind.WOOL: 22.0, Goods.Kind.ORE: 26.0, Goods.Kind.FISH: 20.0, Goods.Kind.FRUIT: 20.0,
}
## ความเร็วที่เพิ่มต่อระดับทักษะ ระดับ 10 เร็วเป็นสองเท่า
const SPEED_PER_LEVEL := 0.1
## ยิ่งมาก คนยิ่งเลือกงานที่ตัวเองถนัด
const SKILL_WEIGHT := 0.4
## ความสำคัญเพิ่มเท่านี้เมื่อของต่ำกว่าเป้าต่ำ
const URGENT_FACTOR := 1.5
## ความสำคัญเพิ่มของงานหาอาหาร เมื่ออาหารไม่พอให้ทุกคนกินคนละมื้อ
const FAMINE_FACTOR := 3.0
const MIN_NEED := 0.2
## ระยะกี่ช่องที่ทำให้คะแนนเหลือครึ่งหนึ่ง
const DISTANCE_SCALE := 20.0
const RETRY_TIME := 1.0
## หาของป่าโดยไม่ต้องมีอาคาร ได้น้อยและช้ากว่าไปทำที่อาคาร
const WILD: Array[Goods.Kind] = [Goods.Kind.MEAT, Goods.Kind.FISH, Goods.Kind.FRUIT]
const WILD_LOAD := 2
const WILD_SLOW := 1.4
const WILD_WORKERS := 2
const WILD_REACH := 22.0
## หมายเลขอาคารของงานหาของป่า
const WILD_PLACE := -1

var _world: WorldMap
var _town: Town
var _zones: WorkZones
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories
var crafts: Crafts
var market: Market
var clearing: Clearing
var harvest: Harvest
## ตั้งโดย Simulation
var hunting: HuntingGrounds
## ช่องที่คนงานของแต่ละอาคารยืนได้ จำไว้จนกว่าเมืองหรือป่าจะเปลี่ยน
var _cells_of: Dictionary[int, Array] = {}
var _wild_cells: Dictionary[int, Array] = {}


func _init(world: WorldMap, town: Town, zones: WorkZones, pathfinder: Pathfinder, villagers: Array[Villager],
		memories: Memories) -> void:
	_world = world
	_town = town
	_zones = zones
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories


## ให้งานที่คะแนนสูงสุด คืน false ถ้าไม่มีงานให้ทำ
func assign(villager: Villager) -> bool:
	var claimed: Dictionary[Vector2i, bool] = {}
	var workers_at: Dictionary[int, int] = {}
	var expected: Dictionary[int, int] = {}
	for kind: int in Goods.Kind.values():
		expected[kind] = _town.stock.amount(kind)
	# นับของที่คนอื่นกำลังหาอยู่ด้วย คนงานจึงกระจายกันเอง ไม่แห่ไปทำอย่างเดียว
	for other in _villagers:
		match other.task:
			Villager.Task.GO_TO_WORK, Villager.Task.GATHER:
				claimed[other.work_cell] = true
				workers_at[other.work_building] = workers_at.get(other.work_building, 0) + 1
				expected[other.work_kind] += LOAD
			Villager.Task.HAUL:
				expected[other.carried_kind] += other.carried
			Villager.Task.FETCH_INPUT, Villager.Task.CARRY_INPUT, Villager.Task.CRAFT:
				claimed[other.work_cell] = true
				workers_at[other.work_building] = workers_at.get(other.work_building, 0) + 1
				if not _is_at_shop(other):
					expected[other.work_kind] += LOAD
	var jobs := _nearest_zone_jobs(villager, claimed)
	_add_building_jobs(jobs, villager, claimed, workers_at)
	_add_wild_jobs(jobs, villager, claimed)
	var best: Job = null
	var best_score := 0.0
	var second: Job = null
	var second_score := 0.0
	for kind in jobs:
		if not _town.stock.wants(kind) or expected[kind] >= _town.stock.stop_amount(kind):
			continue
		var score := score_of(villager, kind, expected[kind], jobs[kind].distance)
		if score > best_score:
			second = best
			second_score = best_score
			best = jobs[kind]
			best_score = score
		elif score > second_score:
			second = jobs[kind]
			second_score = score
	if best == null:
		villager.reason = Villager.Reason.NO_JOBS if jobs.is_empty() else Villager.Reason.STOCK_FULL
		return false
	villager.reason = _reason_for(villager, best, second, expected)
	if best.building_id > 0 and Crafts.RECIPES.has(_town.buildings[best.building_id].type):
		return crafts.start(villager, _town.buildings[best.building_id], best.cell)
	villager.task = Villager.Task.GO_TO_WORK
	villager.work_kind = best.kind
	villager.work_cell = best.cell
	villager.work_building = best.building_id
	villager.rest_time = 0.0
	villager.walk_to(best.cell, _pathfinder)
	return true


func _is_at_shop(villager: Villager) -> bool:
	var place: Building = _town.buildings.get(villager.work_building)
	return place != null and Shops.RECIPES.has(place.type)


## เร็วแค่ไหนเมื่อลงมือทำ รวมร่างกาย นิสัย อารมณ์ และฝีมือ
static func effort(villager: Villager) -> float:
	return villager.pace() * Traits.factor(villager.traits, Traits.WORK_SPEED) * Memories.work_factor(villager) * Minds.speed_of(villager) * (1.0 + Fitness.WORK * villager.stat(Fitness.Stat.STRENGTH))


## คะแนนงาน = ความขาดแคลน x ความถนัด / ระยะทาง (รวมแรงจูงใจจากราคาตลาดดีมานด์-ซัพพลายเมื่อเปิดตลาดสด)
func score_of(villager: Villager, kind: Goods.Kind, expected: int, distance: float) -> float:
	var market_pull := clampf(market.price_multiplier(kind), 0.72, 1.38) if market != null and market.spot_pay_enabled else 1.0
	return need_of(kind, expected) * skill_factor(villager, kind) * _distance_factor(villager, distance) * _trade_factor(villager, kind) * market_pull


## งานประจำของตัวเองมาก่อน
func _trade_factor(villager: Villager, kind: Goods.Kind) -> float:
	return Jobs.FACTOR if villager.trade == kind else 1.0


## ปัจจัยที่ทำให้งานที่เลือกชนะงานอันดับสองมากที่สุด
func _reason_for(villager: Villager, best: Job, second: Job, expected: Dictionary[int, int]) -> Villager.Reason:
	if second == null:
		return Villager.Reason.ONLY_JOB
	var need := need_of(best.kind, expected[best.kind]) / need_of(second.kind, expected[second.kind])
	var skill := skill_factor(villager, best.kind) / skill_factor(villager, second.kind)
	var near := _distance_factor(villager, best.distance) / _distance_factor(villager, second.distance)
	if villager.trade == best.kind and _trade_factor(villager, best.kind) >= maxf(need, near):
		return Villager.Reason.TRADE
	if need >= skill and need >= near:
		return Villager.Reason.FAMINE if _is_famine(best.kind) else Villager.Reason.NEEDED
	return Villager.Reason.SKILLED if skill >= near else Villager.Reason.NEAR


func need_of(kind: Goods.Kind, expected: int) -> float:
	var need := maxf(1.0 - float(expected) / _town.stock.stop_amount(kind), MIN_NEED)
	if expected < _town.stock.low_target(kind):
		need *= URGENT_FACTOR
	if _is_famine(kind):
		need *= FAMINE_FACTOR
	return need


func _is_famine(kind: Goods.Kind) -> bool:
	return kind in Goods.FOODS and _town.stock.food() < _villagers.size() * Needs.MEAL


func skill_factor(villager: Villager, kind: Goods.Kind) -> float:
	return 1.0 + SKILL_WEIGHT * villager.skill_level(Skills.FOR_GOODS[kind])


func _distance_factor(villager: Villager, distance: float) -> float:
	return 1.0 / (1.0 + distance / (DISTANCE_SCALE * Traits.factor(villager.traits, Traits.REACH)))


## ช่องว่างในเขตงานที่ใกล้ที่สุดของของแต่ละชนิด
func _nearest_zone_jobs(villager: Villager, claimed: Dictionary[Vector2i, bool]) -> Dictionary[int, Job]:
	var jobs: Dictionary[int, Job] = {}
	var here := villager.cell()
	var place := villager.position
	var groups := _zones.cells_by_kind()
	for kind in groups:
		var best := Town.NOWHERE
		var nearest := INF
		var cells: Array[Vector2i] = groups[kind]
		for cell in cells:
			var distance := place.distance_squared_to(cell)
			if distance < nearest and not claimed.has(cell) and _pathfinder.is_reachable(here, cell):
				nearest = distance
				best = cell
		if best != Town.NOWHERE:
			jobs[kind] = Job.new(kind, best, place.distance_to(best))
	# ไม่มีเขต หรือในเขตมีคนจองหมดแล้ว ไปเก็บที่ใกล้โรงที่สุดเอง
	for kind: Goods.Kind in Harvest.PLACES if harvest and harvest.enabled else {}:
		if not jobs.has(kind) and _town.stock.wants(kind):
			var cell := harvest.next_for(villager, kind, claimed)
			if cell != Town.NOWHERE:
				jobs[kind] = Job.new(kind, cell, place.distance_to(cell))
	return jobs


## ไร่ คอกแกะ และกระท่อมพรานที่มีของพอให้คนเพิ่มอีกหนึ่งคนไปเก็บ และโรงงานที่ยังรับคนได้
func _add_building_jobs(jobs: Dictionary[int, Job], villager: Villager,
		claimed: Dictionary[Vector2i, bool], workers_at: Dictionary[int, int]) -> void:
	var here := villager.cell()
	var place := villager.position
	for building: Building in _town.buildings.values():
		var is_workshop := Crafts.RECIPES.has(building.type)
		if not building.connected or not (is_workshop or BuildingTypes.PRODUCES.has(building.type)):
			continue
		var workers: int = workers_at.get(building.id, 0)
		# คนประจำร้านไม่ไปแย่งงานโรงงานอื่น
		if is_workshop and villager.post != &"":
			continue
		if not crafts.can_run(building, workers) if is_workshop else building.ready < LOAD * (workers + 1):
			continue
		var kind: Goods.Kind = Crafts.RECIPES[building.type].makes if is_workshop else BuildingTypes.PRODUCES[building.type]
		if not _cells_of.has(building.id):
			_cells_of[building.id] = _work_cells(building)
		var best := Town.NOWHERE
		var nearest: float = jobs[kind].distance if jobs.has(kind) else INF
		for cell: Vector2i in _cells_of[building.id]:
			var distance := place.distance_to(cell)
			if distance < nearest and not claimed.has(cell) and _pathfinder.is_reachable(here, cell):
				nearest = distance
				best = cell
		if best != Town.NOWHERE:
			jobs[kind] = Job.new(kind, best, nearest, building.id)


## ล่าสัตว์ ตกปลา และเก็บของป่าได้เลยถ้าไม่มีงานที่อาคารให้ทำ
func _add_wild_jobs(jobs: Dictionary[int, Job], villager: Villager, claimed: Dictionary[Vector2i, bool]) -> void:
	if not _town.forages:
		return
	var busy: Dictionary[int, int] = {}
	for other in _villagers:
		if other != villager and other.work_building == WILD_PLACE and other.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER]:
			busy[other.work_kind] = busy.get(other.work_kind, 0) + 1
	for kind in WILD:
		if jobs.has(kind) or busy.get(kind, 0) >= WILD_WORKERS or not _town.stock.wants(kind):
			continue
		var best := Town.NOWHERE
		var nearest := INF
		for cell: Vector2i in wild_cells(kind):
			var distance := villager.position.distance_squared_to(cell)
			if distance < nearest and not claimed.has(cell) and _pathfinder.is_reachable(villager.cell(), cell):
				nearest = distance
				best = cell
		if best != Town.NOWHERE:
			jobs[kind] = Job.new(kind, best, sqrt(nearest), WILD_PLACE)


## ที่หาของป่าแต่ละชนิดรอบเมือง เฉพาะที่ไม่อยู่ในหมอก
func wild_cells(kind: Goods.Kind) -> Array:
	if _wild_cells.is_empty():
		for each in WILD:
			_wild_cells[each] = []
		for cell in Town.cells_in(Rect2i(_world.heart, Vector2i.ONE).grow(int(WILD_REACH))):
			if not _world.in_bounds(cell) or Vector2(cell - _world.heart).length() > WILD_REACH or _town.is_hidden(cell):
				continue
			if _world.terrain_at(cell) == WorldMap.Terrain.FOREST:
				var is_edge := Town.NEIGHBORS.any(func(step: Vector2i) -> bool:
					return _world.in_bounds(cell + step) and _world.terrain_at(cell + step) == WorldMap.Terrain.GRASS)
				_wild_cells[Goods.Kind.FRUIT if is_edge else Goods.Kind.MEAT].append(cell)
			elif _world.is_plain(cell) and _town.building_at(cell) == null and _town.decor_at(cell) == &"" and Leisure.water_beside(_town, cell) != Vector2i.ZERO:
				_wild_cells[Goods.Kind.FISH].append(cell)
	return _wild_cells[kind]


## ชาวไร่ยืนข้างไร่ พรานเข้าไปในป่ารอบกระท่อม ชาวประมงเดินไปตกปลาริมน้ำใกล้กระท่อม
func _work_cells(building: Building) -> Array[Vector2i]:
	if building.type == BuildingTypes.HUNTER:
		return hunting.woods_of(building.footprint()) if hunting else Production.forest_cells(_world, building.footprint())
	if building.type == BuildingTypes.FISHERY:
		var spots := Production.fishing_spots(_town, building.footprint())
		return spots if not spots.is_empty() else Town.adjacent_cells(building)
	return Town.adjacent_cells(building)


## เรียกเมื่อเมืองหรือป่าเปลี่ยน
func forget_cells() -> void:
	if harvest:
		harvest.forget()
	_wild_cells.clear()
	_cells_of.clear()


## เรียกทุก tick เมื่อมีงานและไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	if villager.rest_time > 0.0:
		villager.rest_time -= delta
		return
	match villager.task:
		Villager.Task.GO_TO_WORK:
			if villager.cell() == villager.work_cell:
				villager.task = Villager.Task.GATHER
				var skill := Skills.FOR_GOODS[villager.work_kind]
				villager.work_left = GATHER_TIME[villager.work_kind] * (WILD_SLOW if villager.work_building == WILD_PLACE else Clearing.SLOW if clearing.is_clearing(villager) else 1.0) / (1.0 + SPEED_PER_LEVEL * villager.skill_level(skill))
			elif not villager.walk_to(villager.work_cell, _pathfinder):
				villager.drop_task()
		Villager.Task.GATHER:
			villager.work_left -= delta * effort(villager)
			if villager.work_left <= 0.0:
				_pick_up(villager)
		Villager.Task.HAUL:
			_haul(villager)


## เลิกงานที่ผู้เล่นยกเลิกเขต รื้ออาคาร หรือตัดถนนไปแล้ว คนที่ถือของอยู่ยังขนต่อจนส่งเสร็จ
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and _is_cancelled(villager):
			villager.drop_task()


func _pick_up(villager: Villager) -> void:
	var is_clearing := clearing.is_clearing(villager)
	# เปลี่ยนเป็นขนของก่อนเก็บ เพราะช่องที่หมดจะถูกลบจากเขตงานทันที
	villager.task = Villager.Task.HAUL
	villager.carried_kind = villager.work_kind
	if is_clearing:
		villager.carried = clearing.fell(villager.work_cell)
	elif villager.work_building == 0:
		villager.carried = _world.take(villager.work_cell, LOAD)
		if harvest:
			harvest.begin(villager.work_cell)
	elif villager.work_building == WILD_PLACE:
		villager.carried = WILD_LOAD
	else:
		_town.buildings[villager.work_building].ready -= LOAD
		villager.carried = LOAD
	villager.labor += 1.0
	_memories.practice(villager, Skills.FOR_GOODS[villager.carried_kind])
	if is_clearing and villager.carried == 0:
		villager.drop_task()


func _haul(villager: Villager) -> void:
	var spot := _town.nearest_drop_spot(villager, villager.carried_kind, _pathfinder)
	if spot == villager.cell():
		var delivered := _town.stock.deliver(villager.carried_kind, villager.carried)
		if delivered > 0:
			villager.carried -= delivered
			if market != null:
				market.record_delivery(villager, villager.carried_kind, delivered)
		if villager.carried == 0:
			villager.drop_task()
			return
	elif spot != Town.NOWHERE and villager.walk_to(spot, _pathfinder):
		return
	villager.rest_time = RETRY_TIME


func _is_cancelled(villager: Villager) -> bool:
	if villager.work_building == 0:
		return not _zones.has(villager.work_cell) and not clearing.has(villager.work_cell) and not (harvest and harvest.has(villager.work_cell))
	if villager.work_building == WILD_PLACE:
		return villager.work_cell not in wild_cells(villager.work_kind)
	var building: Building = _town.buildings.get(villager.work_building)
	return building == null or not building.connected


class Job:
	var kind: Goods.Kind
	var cell: Vector2i
	var distance: float
	## 0 ถ้าเป็นงานในเขตที่ผู้เล่นกำหนด
	var building_id: int

	func _init(job_kind: Goods.Kind, job_cell: Vector2i, job_distance: float, job_building := 0) -> void:
		kind = job_kind
		cell = job_cell
		distance = job_distance
		building_id = job_building
