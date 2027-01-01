class_name SimpleTown
extends RefCounted
## เกมที่เหลือแค่พื้นดิน ทางเดิน แปลงบ้าน และบ่อน้ำ (เจ้าของสั่ง) และโรงกับโกดังที่ใช้ไม้ หิน เหรียญ และเวลาสร้าง (PlotWorks) ระบบอื่นทั้งหมดปิดไว้แต่โค้ดยังอยู่ครบ
## บ้านแบบเก่า คน และศาลากลางของเมืองแบบนี้ทำไว้แล้วและปิดอยู่ เปิดทีละอย่างได้ที่ has_homes, has_people, has_hall
## บ้าน: ลากกรอบแล้วบ้านขึ้นเต็มกรอบทันที ไม่ใช้ของ ไม่ใช้แรงงาน คนย้ายเข้ามาจนเต็มบ้านแล้วเดินเล่นอย่างเดียว ไม่หิว ไม่ทำงาน ไม่ป่วย
## เปิดเกมเต็มกลับมา: เปลี่ยน is_chosen เป็น false ที่เดียว

## เกมจริงเปิดเป็นเมืองแบบนี้ไหม
static var is_chosen := true
## แปลงบ้านแบบใหม่กับบ่อน้ำกลางหมู่บ้าน ผู้เล่นเลือกที่วางเองทีละอัน (BuildingTypes.PLOTS)
static var has_plots := true
## คนเดินเล่นของแปลงบ้าน บ้านละ 4 คน (Strollers) ใช้เมื่อ has_people ปิดอยู่
static var has_strollers := true
## เงิน ไม้ หิน เวลาก่อสร้าง และคนงานของแปลง (PlotWorks, PlotCrew) ปิดแล้ววางเสร็จทันทีและฟรี คนเดินเล่นอย่างเดียว
static var has_works := true
## เปิดสามอย่างนี้แล้วเริ่มเมืองใหม่ เมืองที่บันทึกไว้ก่อนเปิดยังไม่มีศาลากลางและคน
static var has_homes := false
static var has_people := false
static var has_hall := false
## ทางไม้ในเมนู ที่วางไว้แล้วในเมืองยังอยู่
static var has_boards := false
## ทางหิน ถนนใหญ่ และลานหิน (เจ้าของสั่งให้เอาออก) ปิดแล้ววางไม่ได้ และที่มีอยู่ในเมืองเดิมกลายเป็นทางดิน
static var has_stones := false

## เวลาหยุดอยู่ที่ชั่วโมงนี้ของวันแรก ไม่มีกลางคืนและฤดู
const HOUR := 11.0
## กรอบบ้านกว้างหรือยาวได้ไม่เกินกี่ช่อง กรอบใหญ่กว่านี้คิดผังไม่ทันเมาส์
const MOST_ACROSS := 20
## คนใหม่มาถึงห่างกันกี่วินาที และเดินอยู่ในเมืองพร้อมกันได้มากสุดกี่คน กันเครื่องช้า
const ARRIVAL_SECONDS := 1.5
const MOST_PEOPLE := 120
## โอกาสที่จะกลับเข้าบ้าน และเดินไปตามทาง ที่เหลือเดินเล่นแถวบ้าน
const HOME_CHANCE := 0.25
const ROAD_CHANCE := 0.55
const ROAD_REACH := 18.0
const PAUSE := Vector2(1.0, 5.0)
const INDOORS := Vector2(12.0, 35.0)

## วินาทีที่เล่นมา เวลาในเมืองหยุดอยู่จึงนับแยก
var seconds := 0.0
var strollers: Strollers
## null ถ้า has_works ปิดอยู่
var works: PlotWorks
var _sim: Simulation
var _until_arrival := ARRIVAL_SECONDS
var _roads: Array[Vector2i] = []
var _roads_for := -1


func _init(sim: Simulation) -> void:
	_sim = sim
	strollers = Strollers.new(sim)


## เปิดเงิน ของ และงาน data คือที่บันทึกไว้ ว่างถ้าเมืองยังไม่เคยมีระบบนี้
func open_works(data := {}) -> void:
	if works or not has_works or not has_plots:
		return
	works = PlotWorks.new(_sim)
	strollers.crew = works.crew
	_sim.town.works = works
	# ป่าที่ตัดงอกกลับที่เดิมช้าๆ ไม่ชิดทางและบ้าน
	_sim.regrowth.avoids_people = true
	if data.is_empty():
		works.give_start()
	else:
		works.load_data(data)


## นาฬิกาของระบบที่นับเป็น tick เวลาในเมืองหยุดอยู่จึงนับจากวินาทีที่เล่น
func clock() -> int:
	return roundi(seconds / Simulation.STEP)


## เมืองใหม่เริ่มจากแผนที่ที่มีแต่ธรรมชาติ ไม่มีสะพานเก่าและซากโบราณ
func clear_old_things() -> void:
	if not has_people:
		_sim.villagers.clear()
	if not has_hall:
		_sim.town.lift_hall()
	_sim.town.clear_old_things()


## เมืองที่บันทึกไว้ตอนยังมีบ้านแบบเก่า คน หรือศาลากลาง เอาของที่ปิดสวิตช์แล้วออก ทางกับแปลงบ้านอยู่ต่อ
func drop_switched_off() -> void:
	if not has_people:
		# คนเดินเล่นของแปลงบ้านอยู่ต่อ
		_sim.villagers.assign(_sim.villagers.filter(func(who: Villager) -> bool:
			var home: Building = _sim.town.buildings.get(who.home)
			return has_strollers and home != null and home.type == BuildingTypes.HOMESTEAD))
	if not has_homes:
		_sim.town.remove_homes(Rect2i(Vector2i.ZERO, _sim.world.size))
	if not has_hall and _sim.town.has_any(BuildingTypes.TOWN_HALL):
		_sim.town.lift_hall()
		_sim.town.settle_plan()
	if not has_stones:
		_sim.town.lift_stones()
	_sim.town.widen_old_plots()


## ที่อยู่ในบ้านทุกหลังรวมกัน ไม่นับศาลากลาง
func places() -> int:
	var sum := 0
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.COTTAGE:
			sum += Housing.capacity_of(building)
	return sum


## ผังของบ้านที่จะได้ถ้าปล่อยกรอบตรงนี้ ยังไม่เปลี่ยนอะไร
func plan(area: Rect2i) -> HomePlan:
	return _sim.town.quarter.plan_in(area)


static func people_in(homes: Array[HomePlan.Lot]) -> int:
	return homes.reduce(func(sum: int, lot: HomePlan.Lot) -> int: return sum + BuildingTypes.HOME_PLACES[lot.area()], 0)


func tick(delta: float) -> void:
	seconds += delta
	if works:
		works.tick(delta)
		if clock() % Regrowth.CHECK_TICKS == 0:
			_sim.regrowth.update(clock())
	if has_strollers and not has_people:
		strollers.tick(delta)
		return
	_until_arrival -= delta
	if _until_arrival <= 0.0 and has_people:
		_until_arrival = ARRIVAL_SECONDS
		if _sim.villagers.size() < mini(places(), MOST_PEOPLE):
			_sim.welcome_stranger()
	for villager in _sim.villagers:
		villager.previous_position = villager.position
		if villager.is_walking():
			villager.walk(delta, _sim.pathfinder)
		elif villager.task == Villager.Task.GO_TO_BED:
			_go_in(villager)
		elif villager.task == Villager.Task.SLEEP:
			villager.work_left -= delta
			var home: Building = _sim.town.buildings.get(villager.home)
			if villager.work_left <= 0.0 or home == null or villager.cell() not in Town.adjacent_cells(home):
				villager.drop_task()
		elif villager.task != Villager.Task.NONE:
			# งานที่ค้างมาจากเกมเต็ม
			villager.drop_task()
		else:
			villager.rest_time -= delta
			if villager.rest_time <= 0.0:
				_set_off(villager)


func _go_in(villager: Villager) -> void:
	var home: Building = _sim.town.buildings.get(villager.home)
	if home == null or villager.cell() not in Town.adjacent_cells(home):
		villager.drop_task()
		return
	villager.task = Villager.Task.SLEEP
	villager.indoors = true
	villager.work_left = _sim.random_between(INDOORS)


func _set_off(villager: Villager) -> void:
	villager.rest_time = _sim.random_between(PAUSE)
	var roll := _sim.random_between(Vector2(0.0, 1.0))
	var home: Building = _sim.town.buildings.get(villager.home)
	if roll < HOME_CHANCE and home and home.type == BuildingTypes.COTTAGE:
		var door := _sim.rest.door_of(villager)
		if door != Town.NOWHERE:
			villager.task = Villager.Task.GO_TO_BED
			villager.work_cell = door
			villager.walk_to(door, _sim.pathfinder)
			return
	if roll < HOME_CHANCE + ROAD_CHANCE:
		var roads := _roads_near(villager)
		if not roads.is_empty():
			var goal := roads[int(_sim.random_between(Vector2(0.0, roads.size() - 0.01)))]
			if _sim.pathfinder.is_reachable(villager.cell(), goal) and villager.walk_to(goal, _sim.pathfinder):
				return
	_sim.wander(villager)


func _roads_near(villager: Villager) -> Array[Vector2i]:
	if _roads_for != _sim.town.version:
		_roads_for = _sim.town.version
		_roads = _sim.town.road_cells()
	return _roads.filter(func(cell: Vector2i) -> bool: return villager.position.distance_to(cell) < ROAD_REACH)
