class_name PlotCrew
extends RefCounted
## งานของคนใน SimpleTown: คนว่างช่วยสร้างอาคารก่อน แล้วไปตัดไม้หรือขุดหินในพื้นที่ที่ผู้เล่นลากไว้ (Simulation.zones) ขนกลับไปที่ศาลากลาง (T164)
## เก็บของเฉพาะเมื่อมีใบสั่งซื้อที่ยังไม่ครบ (BuyOrders) และไม่ได้หยุดงานเพราะเช็คเกินกำหนด (T167)
## งานที่ผู้เล่นจ้างเร่งด่วน (UrgentWork) มาก่อนทุกอย่าง คนที่ว่างอยู่ออกไปทันที คนอื่นไปเมื่อทำรอบของตัวเองเสร็จ (T166)
## คนที่ได้งานประจำที่โรง (T154) หาของรอบโรงเองโดยไม่ต้องลากพื้นที่ ส่งที่โรง โกดัง หรือศาลากลางที่ใกล้ที่สุด
## ส่งที่โรงแล้วเข้าไปทำงานในลานครู่หนึ่ง ไม่มีใบสั่งซื้อก็ยังเข้าไปจัดของ ตลาดจ้างคนไปยืนขายข้างใน (T169 จุดยืนอยู่ที่ Yards)
## ส่งแล้วของเข้าคลังทันทีและคนส่งได้เช็คเมือง ไม่มีอะไรทำก็เดินเล่นต่อ (Strollers)

## คนนี้ทำงานนี้ครบเที่ยวแล้ว ผู้เล่นเพิ่งรู้ว่าเก่งและชอบแค่ไหน
signal discovered(who: Villager, work: Knacks.Work)

## คนงานต่อโรงของเลเวล 1 และ 2 ระยะที่ออกไปตัดหรือขุด (ช่อง) และของที่แบกได้ต่อรอบ
const WORKERS: Array[int] = [2, 4]
const RANGE: Array[int] = [15, 22]
const LOAD: Array[int] = [5, 6]
## คนขายต่อตลาด และคนว่างที่ต้องเหลือไว้สร้างอาคารและเก็บของก่อนตลาดจะจ้างเพิ่ม
const SELLERS := 3
const FREE_HANDS := 3
## วินาทีที่ทำงานในลานหลังส่งของ ตอนไม่มีใบสั่งซื้อ และที่ยืนขายแต่ละรอบ กับโอกาสที่จะทำต่อแทนที่จะออกไปเดินเล่นหรือซื้อของ
const TEND_SECONDS := Vector2(3.5, 5.5)
## คนของโรงตัดหรือขุดเร็วขึ้นเท่านี้ เพราะเอากลับมาทำต่อในลาน ของที่ได้ต่อนาทีจึงเท่าเดิม
const YARD_SHARE := 5.5
const TIDY_SECONDS := Vector2(10.0, 22.0)
const SELL_SECONDS := Vector2(25.0, 50.0)
const STAY_CHANCE := 0.65
const YARD_WORK: Array[Yards.Work] = [Yards.Work.CHOP, Yards.Work.CARVE, Yards.Work.SORT]
const MAKES: Dictionary[StringName, Goods.Kind] = {BuildingTypes.LUMBER_CAMP: Goods.Kind.WOOD, BuildingTypes.STONE_YARD: Goods.Kind.STONE}
const LAND: Dictionary[int, int] = {Goods.Kind.WOOD: WorldMap.Terrain.FOREST, Goods.Kind.STONE: WorldMap.Terrain.ROCK}
## วินาทีต่อรอบที่ตัดหรือขุด และที่พักหลังส่งของ
const GATHER_SECONDS: Dictionary[int, float] = {Goods.Kind.WOOD: 9.0, Goods.Kind.STONE: 11.0}
const BREATH := Vector2(0.4, 1.4)
## ไปทำงานไกลจากบ้านได้กี่ช่อง ไปช่วยสร้างไกลได้เท่านี้ และทางที่รอตัดต้นไม้อยู่ห่างโรงได้เท่านี้
const HIRE_REACH := 45.0
const BUILD_REACH := 30.0
const ROAD_REACH := 34.0
## เดินตอนทำงานเร็วกว่าเดินเล่น (ช่องต่อวินาที)
const PACE := 1.5
const HIRE_SECONDS := 1.0
## เรียกคนว่างไปทำงานเร่งด่วนทุกกี่วินาที หาทางให้ครั้งละกี่คน และคนที่ไปช่องนั้นไม่ถึงลองใหม่เมื่อผ่านไปเท่านี้
const CALL_SECONDS := 0.2
const CALLS := 3
const RETRY_SECONDS := 6.0
const TRIES := 3
const SIDES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
const BUSY: Array[Villager.Task] = [Villager.Task.GO_TO_WORK, Villager.Task.GATHER, Villager.Task.HAUL, Villager.Task.GO_TO_BUILD, Villager.Task.BUILD]

var orders: BuyOrders
var urgent: UrgentWork
var _sim: Simulation
## หมายเลขคน -> จำนวนที่ตั้งใจไปเอาเที่ยวนี้ จองที่ในศาลากลางไว้ก่อน จะได้ไม่ขนมาเกิน
var _booked: Dictionary[int, int] = {}
var _until_hire := 0.0
var _until_call := 0.0
## คนกับช่องเร่งด่วนที่เดินไปไม่ถึง (ช่อง x, ช่อง y, หมายเลขคน)
var _missed: Dictionary[Vector3i, bool] = {}
var _until_retry := 0.0
## จำไว้จนกว่าเมืองหรือป่าจะเปลี่ยน: ช่องที่เดินไปไม่ถึง และโรงที่ไม่เหลืออะไรให้ทำในระยะ
var _blocked: Dictionary[Vector2i, bool] = {}
var _spent: Dictionary[int, bool] = {}
var _version := -1
var _deep: Dictionary[Vector2i, bool] = {}
var _is_deep_known := false


func _init(sim: Simulation, buy_orders: BuyOrders, urgent_work: UrgentWork) -> void:
	_sim = sim
	orders = buy_orders
	urgent = urgent_work
	urgent.hired.connect(func(_count: int, _copper: int) -> void: _call_idle(CALLS))


## ต้นไม้หรือหินเปลี่ยน
func forget() -> void:
	_blocked.clear()
	_spent.clear()
	_missed.clear()
	_is_deep_known = false


func tick(delta: float) -> void:
	if _version != _sim.town.version:
		_version = _sim.town.version
		forget()
		_until_hire = 0.0
	_until_hire -= delta
	if _until_hire <= 0.0:
		_until_hire = HIRE_SECONDS
		_hire()
	_tend_urgent(delta)


static func is_maker(building: Building) -> bool:
	return building != null and MAKES.has(building.type)


## อาคารที่จ้างคนประจำ
static func is_employer(building: Building) -> bool:
	return is_maker(building) or building != null and building.type == BuildingTypes.MARKET_SQUARE


## จ้างได้มากสุดกี่คน
static func places_at(plot: Building) -> int:
	return WORKERS[plot.tier] if is_maker(plot) else SELLERS if is_employer(plot) else 0


static func is_busy(villager: Villager) -> bool:
	return villager.task in BUSY


func pace_of(villager: Villager) -> float:
	return EconomyConfig.URGENT_PACE if _is_rushing(villager) else PACE


## กำลังไปหรือกำลังทำงานที่จ้างเร่งด่วน
func _is_rushing(villager: Villager) -> bool:
	return villager.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and urgent.has(villager.work_cell)


## กี่คนกำลังไปหรือกำลังทำงานเร่งด่วนในกลุ่มนี้
func rushing_to(group: Array[Vector2i]) -> int:
	return _sim.villagers.filter(func(who: Villager) -> bool: return _is_rushing(who) and who.work_cell in group).size()


## เรื่องที่ทำให้ยังไม่มีใครไปทำงานเร่งด่วนกลุ่มนี้
func urgent_trouble(group: Array[Vector2i]) -> String:
	if _sim.villagers.is_empty():
		return "ยังไม่มีชาวบ้าน"
	return "เดินไปไม่ถึง" if not group.any(_can_stand_by) or _missed.keys().any(func(key: Vector3i) -> bool: return Vector2i(key.x, key.y) in group) else "รอคนว่าง"


## มีที่ยืนข้างช่องนี้ ปกติตัดไล่จากริมเข้าไป ทั้งกลุ่มอยู่กลางป่าทึบจึงแทรกผ่านป่าเข้าไป (T171)
func _can_stand_by(cell: Vector2i) -> bool:
	var walkers := _sim.simple.strollers
	return _sides_of(cell).any(walkers.is_open) or _deep_cells().has(cell) and _sides_of(cell).any(walkers.is_passable)


## ช่องที่รอตัดในกลุ่มที่ไม่มีช่องไหนติดที่โล่งเลย
func _deep_cells() -> Dictionary[Vector2i, bool]:
	if _is_deep_known:
		return _deep
	_is_deep_known = true
	_deep.clear()
	var left: Dictionary[Vector2i, bool] = _sim.clearing.cells().duplicate()
	while not left.is_empty():
		var start: Vector2i = left.keys()[0]
		var group: Array[Vector2i] = [start]
		left.erase(start)
		var head := 0
		while head < group.size():
			for near in Town.cells_in(Rect2i(group[head], Vector2i.ONE).grow(1)):
				if left.erase(near):
					group.append(near)
			head += 1
		if not group.any(func(cell: Vector2i) -> bool: return _sides_of(cell).any(_sim.simple.strollers.is_open)):
			for cell in group:
				_deep[cell] = true
	return _deep


func workers_of(plot: Building) -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return who.employer == plot.id)


func helpers_of(site: Building) -> int:
	var count := 0
	for villager in _sim.villagers:
		if villager.task == Villager.Task.BUILD and villager.work_building == site.id:
			count += 1
	return count


## ช่องที่ยังมีต้นไม้หรือหินในระยะของโรงแบบนี้ที่ตั้งตรงนี้
func supply(type: StringName, middle: Vector2, tier: int) -> int:
	var land := LAND[MAKES[type]]
	var found := 0
	for cell in Town.cells_in(_range_of(middle, tier)):
		if _sim.world.terrain_at(cell) == land:
			found += 1
	return found


static func _range_of(middle: Vector2, tier: int) -> Rect2i:
	return Rect2i(Vector2i(middle.round()), Vector2i.ONE).grow(RANGE[tier])


## เรื่องที่ทำให้โรงนี้ไม่ได้ของ ว่างถ้ากำลังทำงานตามปกติ
func trouble_of(plot: Building) -> String:
	var kind := MAKES[plot.type]
	if workers_of(plot).is_empty():
		return "ยังไม่มีคนทำงาน สร้างบ้านเพิ่ม"
	if idle_text(kind):
		return idle_text(kind)
	if _spent.has(plot.id):
		return "ไม่เหลือ%sในระยะที่เดินไปถึง" % ("ต้นไม้" if kind == Goods.Kind.WOOD else "ก้อนหิน")
	return ""


## ทำไมไม่มีใครออกไปเก็บของชนิดนี้ ว่างถ้ากำลังเก็บได้
func idle_text(kind: Goods.Kind) -> String:
	if orders.cheques.is_on_strike:
		return "หยุดงาน จ่ายเช็คที่เกินกำหนดก่อน"
	if orders.needs(kind) == 0:
		return "ยังไม่มีใบสั่งซื้อ%s กดรับซื้อ (B) เพื่อสั่ง" % Goods.NAMES[kind]
	if orders.wanted(kind) == 0:
		return "ศาลากลางเก็บ%sเต็มแล้ว ใช้ของหรือสร้างโกดังเพิ่ม" % Goods.NAMES[kind]
	return ""


## ใบสั่งซื้อชนิดนี้เปิดอยู่แต่ไม่มีใครมีที่ให้ไปเก็บ
func lacks_source(kind: Goods.Kind) -> bool:
	return not has_zone(kind) and not _sim.town.buildings.values().any(func(plot: Building) -> bool: return is_maker(plot) and plot.is_open() and MAKES[plot.type] == kind and not _spent.has(plot.id))


## ใบสั่งซื้อยังขาดอีกเท่าไรเมื่อหักของที่คนอื่นกำลังไปเอาและกำลังขนมา
func room_for(kind: Goods.Kind) -> int:
	var coming := 0
	for villager in _sim.villagers:
		if villager.carried > 0 and villager.carried_kind == kind:
			coming += villager.carried
		elif villager.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and villager.work_kind == kind:
			coming += _booked.get(villager.id, LOAD[0])
	return maxi(orders.wanted(kind) - coming, 0)


## มีพื้นที่ของชนิดนี้ที่ลากไว้และยังมีของเหลือไหม
func has_zone(kind: Goods.Kind) -> bool:
	return _sim.zones.cells_by_kind().has(kind)


## คนนี้กำลังทำอะไร ใช้ตอนชี้ที่ตัวคน
func doing(villager: Villager) -> String:
	var plot: Building = _sim.town.buildings.get(villager.employer)
	var job := "ทำงานที่%s" % _sim.town.name_of(plot) if plot else ""
	match villager.task:
		Villager.Task.GO_TO_WORK, Villager.Task.GATHER:
			if _is_rushing(villager):
				return "งานด่วน %s%s" % ["กำลังไป" if villager.is_walking() else "กำลัง", "ตัดไม้" if villager.work_kind == Goods.Kind.WOOD else "ขุดหิน"]
			var waiting := _sim.town.building_at(villager.work_cell)
			if waiting and waiting.awaits_ground:
				return "%sเปิดที่สร้าง%s" % ["กำลังไป" if villager.is_walking() else "กำลัง", _sim.town.name_of(waiting)]
			return "กำลังไปตัดไม้" if villager.work_kind == Goods.Kind.WOOD and villager.is_walking() else "กำลังตัดไม้" if villager.work_kind == Goods.Kind.WOOD else "กำลังไปขุดหิน" if villager.is_walking() else "กำลังขุดหิน"
		Villager.Task.HAUL when villager.work_left > 0.0:
			return "ถือ%s %d รอที่ว่าง" % [Goods.NAMES[villager.carried_kind], villager.carried]
		Villager.Task.HAUL:
			return "แบก%s %d ไปเก็บ" % [Goods.NAMES[villager.carried_kind], villager.carried]
		Villager.Task.GO_TO_BUILD, Villager.Task.BUILD:
			var site: Building = _sim.town.buildings.get(villager.work_building)
			return "ช่วยสร้าง%s" % _sim.town.name_of(site) if site else job
		Villager.Task.SELL:
			return "กำลังไปขายของ" if villager.is_walking() else "ขายของที่ตลาด"
		Villager.Task.TEND:
			var spot := Yards.under(_sim.town, villager)
			return job if spot == null else "ผ่าไม้ในลาน" if spot.work == Yards.Work.CHOP else "สกัดหินในลาน" if spot.work == Yards.Work.CARVE else "จัดของในลาน"
	return job if job else "ว่างงาน เดินเล่นอยู่"


## เติมคนให้ทุกโรงทีละคน โรงหนึ่งจึงไม่ได้ไปหมด คนที่บ้านใกล้ได้ก่อน
func _hire() -> void:
	var counts: Dictionary[int, int] = {}
	for villager in _sim.villagers:
		if villager.employer != 0:
			var plot: Building = _sim.town.buildings.get(villager.employer)
			if is_employer(plot) and plot.is_open():
				counts[plot.id] = counts.get(plot.id, 0) + 1
			else:
				villager.employer = 0
	for most in WORKERS[-1]:
		for plot: Building in _sim.town.buildings.values():
			if not is_maker(plot) or not plot.is_open() or counts.get(plot.id, 0) > most or WORKERS[plot.tier] <= most:
				continue
			var best := _free_near(plot)
			if best:
				best.employer = plot.id
				counts[plot.id] = counts.get(plot.id, 0) + 1
	# ตลาดได้คนหลังสุด เฉพาะที่เหลือจากงานอื่น
	var free := _sim.villagers.filter(func(who: Villager) -> bool: return who.employer == 0).size()
	for plot: Building in _sim.town.buildings.values():
		while plot.type == BuildingTypes.MARKET_SQUARE and plot.is_open() and counts.get(plot.id, 0) < SELLERS and free > FREE_HANDS:
			var seller := _free_near(plot)
			if seller == null:
				break
			seller.employer = plot.id
			counts[plot.id] = counts.get(plot.id, 0) + 1
			free -= 1


func _free_near(plot: Building) -> Villager:
	var best: Villager = null
	var nearest := HIRE_REACH
	for villager in _sim.villagers:
		var home: Building = _sim.town.buildings.get(villager.home)
		if villager.employer != 0 or home == null:
			continue
		var gap := home.middle().distance_to(plot.middle())
		if gap < nearest:
			nearest = gap
			best = villager
	return best


## คนที่ยืนว่างอยู่เริ่มงาน คืน false ถ้าไม่มีอะไรให้ทำ
func start(villager: Villager) -> bool:
	if _go_urgent(villager):
		return true
	var plot: Building = _sim.town.buildings.get(villager.employer)
	if is_maker(plot) and plot.is_open():
		return _go_gather(villager, plot) or _go_clear(villager) or not orders.cheques.is_on_strike and _stays() and _go_in(villager, plot, YARD_WORK, TIDY_SECONDS)
	if is_employer(plot) and plot.is_open():
		return _stays() and _go_in(villager, plot, [Yards.Work.SELL], SELL_SECONDS)
	return _go_clear(villager) or _go_build(villager) or _go_zone(villager)


func _stays() -> bool:
	return _sim.random_between(Vector2(0.0, 1.0)) < STAY_CHANCE


## เข้าไปทำงานที่จุดว่างในลาน คืน false ถ้าเต็มหรือเข้าไม่ได้
func _go_in(villager: Villager, plot: Building, works: Array[Yards.Work], seconds: Vector2) -> bool:
	var walkers := _sim.simple.strollers
	var cell := walkers.free_spot(plot, works, villager)
	if cell == Town.NOWHERE or not walkers.walk_to(villager, cell):
		return false
	villager.task = Villager.Task.SELL if Yards.Work.SELL in works else Villager.Task.TEND
	villager.work_building = plot.id
	villager.work_left = _sim.random_between(seconds)
	return true


## คนที่มีงานและไม่ได้เดินอยู่ คืน false ถ้าไม่ได้ทำงานอะไร
func act(villager: Villager, delta: float) -> bool:
	match villager.task:
		Villager.Task.GO_TO_WORK:
			if villager.cell() in _sides_of(villager.work_cell) and _has(villager.work_cell, villager.work_kind) and not _is_called_off(villager):
				villager.task = Villager.Task.GATHER
				villager.work_left = (GATHER_SECONDS[villager.work_kind] - (YARD_SHARE if villager.work_building != 0 else 0.0)) / (EconomyConfig.URGENT_HASTE if urgent.has(villager.work_cell) else 1.0) / Knacks.speed_of(villager, Knacks.WORK_OF[villager.work_kind])
			else:
				villager.drop_task()
		Villager.Task.GATHER:
			if not _has(villager.work_cell, villager.work_kind) or _is_called_off(villager):
				villager.drop_task()
				return true
			villager.work_left -= delta
			if villager.work_left <= 0.0:
				_pick_up(villager)
		Villager.Task.HAUL:
			villager.work_left -= delta
			if villager.work_left <= 0.0:
				_bring(villager)
		Villager.Task.GO_TO_BUILD, Villager.Task.BUILD:
			var site: Building = _sim.town.buildings.get(villager.work_building)
			if site == null or site.is_done() or site.awaits_ground or not site.footprint().grow(1).has_point(villager.cell()):
				villager.drop_task()
			else:
				villager.task = Villager.Task.BUILD
		Villager.Task.TEND, Villager.Task.SELL:
			villager.work_left -= delta
			if villager.work_left <= 0.0 or villager.employer != villager.work_building or Yards.under(_sim.town, villager) == null:
				villager.drop_task()
				villager.work_building = 0
				villager.work_left = 0.0
				villager.rest_time = 0.0
		_:
			return false
	return true


func _has(cell: Vector2i, kind: int) -> bool:
	return _sim.world.terrain_at(cell) == LAND[kind] and _sim.world.remaining_at(cell) > 0


## ผู้เล่นเลิกพื้นที่นี้ระหว่างที่ไปเก็บของ ใบสั่งซื้อครบหรือถูกยกเลิก หรือหยุดงาน งานเร่งด่วนทำต่อจนเสร็จ
func _is_called_off(villager: Villager) -> bool:
	return not _is_in_the_way(villager.work_cell) and (orders.wanted(villager.work_kind) == 0 or villager.work_building == 0 and not _sim.zones.has(villager.work_cell))


## จ้างด่วนไว้ หรืออยู่ใต้อาคารที่รอสร้าง ตัดหมดทั้งช่องในรอบเดียว
func _is_in_the_way(cell: Vector2i) -> bool:
	return urgent.has(cell) or _sim.town.is_wooded_cell(cell)


static func _sides_of(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for side in SIDES:
		found.append(cell + side)
	return found


func _go_gather(villager: Villager, plot: Building) -> bool:
	var kind := MAKES[plot.type]
	if _spent.has(plot.id) or room_for(kind) == 0:
		return false
	var taken := _taken(villager)
	for i in TRIES:
		var cell := _next_cell(villager, plot, kind, taken)
		if cell == Town.NOWHERE:
			if taken.is_empty() or _next_cell(villager, plot, kind, {}) == Town.NOWHERE:
				_spent[plot.id] = true
			return false
		if _head_for(villager, cell, kind, plot, taken):
			return true
	return false


## คืนเงินช่องที่ไม่ต้องทำแล้ว และเรียกคนว่างไปช่องที่ยังไม่มีใครไป
func _tend_urgent(delta: float) -> void:
	if urgent.cells.is_empty() and not _sim.town.has_wooded():
		return
	_until_retry -= delta
	if _until_retry <= 0.0:
		_until_retry = RETRY_SECONDS
		_missed.clear()
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = CALL_SECONDS
		urgent.drop_needless()
		_call_idle(CALLS)


## คนที่ไม่มีงานทำตอนนี้ รวมคนที่ถือของรอที่ว่างอยู่
static func _is_idle(villager: Villager) -> bool:
	return villager.task in [Villager.Task.NONE, Villager.Task.TEND] or villager.task == Villager.Task.HAUL and villager.work_left > 0.0 and not villager.is_walking()


## จับคู่คนว่างกับช่องที่ใกล้กันที่สุดก่อน คนที่ไม่มีงานประจำก่อน
func _call_idle(most: int) -> void:
	var idle := _sim.villagers.filter(_is_idle)
	for i in most:
		var best: Villager = null
		var best_cell := Town.NOWHERE
		var nearest := INF
		var open := _urgent_open(_taken(null))
		for villager: Villager in idle:
			for cell in open:
				var gap := villager.position.distance_to(cell) + (HIRE_REACH if villager.employer != 0 else 0.0)
				if gap < nearest and not _missed.has(Vector3i(cell.x, cell.y, villager.id)):
					nearest = gap
					best = villager
					best_cell = cell
		if best == null:
			return
		if _rush_to(best, best_cell):
			idle.erase(best)


func _urgent_open(taken: Dictionary[Vector2i, bool]) -> Array[Vector2i]:
	return urgent.cells.keys().filter(func(cell: Vector2i) -> bool:
		return not taken.has(cell) and (_has(cell, Goods.Kind.WOOD) or _has(cell, Goods.Kind.STONE)) and _can_stand_by(cell))


## ไปช่องเร่งด่วนที่ใกล้ที่สุด ถือของอยู่ก็ไปต่อได้ถ้าเป็นของชนิดเดียวกัน
func _go_urgent(villager: Villager) -> bool:
	if urgent.cells.is_empty():
		return false
	var open := _urgent_open(_taken(villager)).filter(func(cell: Vector2i) -> bool:
		return not _missed.has(Vector3i(cell.x, cell.y, villager.id)) and (villager.carried == 0 or _has(cell, villager.carried_kind)))
	open.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return villager.position.distance_squared_to(a) < villager.position.distance_squared_to(b))
	return open.slice(0, TRIES).any(func(cell: Vector2i) -> bool: return _rush_to(villager, cell))


## คนว่างไปตัดต้นไม้กับหินใต้อาคารที่รอสร้าง ไม่ต้องจ้างก็ไป แต่หลังละไม่เกิน MOST_HELPERS คน และเดินทำตามปกติ (T171)
func _go_clear(villager: Villager) -> bool:
	if not _sim.town.has_wooded():
		return false
	var taken := _taken(villager)
	var open: Array[Vector2i] = []
	for site: Building in _sim.town.buildings.values():
		if site.awaits_ground and clearers_of(site, villager) < PlotWorks.MOST_HELPERS:
			open.append_array(site.cells().filter(func(cell: Vector2i) -> bool:
				return not taken.has(cell) and _sim.town.can_clear(cell) and not _missed.has(Vector3i(cell.x, cell.y, villager.id)) \
					and (villager.carried == 0 or _has(cell, villager.carried_kind)) and _can_stand_by(cell)))
	open.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return villager.position.distance_squared_to(a) < villager.position.distance_squared_to(b))
	return open.slice(0, TRIES).any(func(cell: Vector2i) -> bool: return _rush_to(villager, cell))


## กี่คนกำลังไปหรือกำลังตัดต้นไม้ใต้อาคารนี้ ไม่นับ but
func clearers_of(site: Building, but: Villager = null) -> int:
	return _sim.villagers.filter(func(who: Villager) -> bool:
		return who != but and who.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and _sim.town.building_at(who.work_cell) == site).size()


## ไม่มีใครเดินไปถึงต้นไม้ใต้อาคารนี้
func is_out_of_reach(site: Building) -> bool:
	var cells: Array[Vector2i] = []
	cells.assign(site.cells().filter(_sim.town.can_clear))
	return not _sim.villagers.is_empty() and urgent_trouble(cells) == "เดินไปไม่ถึง"


## ต้นไม้หรือหินใต้อาคารนี้เหลืออีกกี่ช่อง
func in_the_way_of(site: Building) -> int:
	return site.cells().filter(_sim.town.can_clear).size()


func _rush_to(villager: Villager, cell: Vector2i) -> bool:
	var taken := _taken(villager)
	if not _walk_beside(villager, _sides_of(cell), taken) and not _walk_beside(villager, _sides_of(cell), taken, true):
		_missed[Vector3i(cell.x, cell.y, villager.id)] = true
		return false
	var kind := Goods.Kind.WOOD if _has(cell, Goods.Kind.WOOD) else Goods.Kind.STONE
	var load := mini(_sim.world.remaining_at(cell), room_for(kind))
	villager.task = Villager.Task.GO_TO_WORK
	villager.work_kind = kind
	villager.work_cell = cell
	villager.work_building = 0
	_booked[villager.id] = load
	return true


## ตัดหมดทั้งช่องในรอบเดียว ได้ค่าจ้างถ้าจ้างไว้ แล้วไปช่องถัดไปเลยโดยยังไม่ต้องกลับไปส่ง ของที่ไม่มีที่เก็บทิ้งไว้ตรงนั้น
func _finish_urgent(villager: Villager) -> void:
	var cell := villager.work_cell
	var kind := villager.work_kind as Goods.Kind
	_booked[villager.id] = 0
	var room := room_for(kind)
	_booked.erase(villager.id)
	urgent.pay(villager, cell)
	var got := _sim.world.take(cell, _sim.world.remaining_at(cell))
	if villager.carried == 0 or villager.carried_kind == kind:
		villager.carried_kind = kind
		villager.carried += mini(got, room)
	villager.work_left = 0.0
	villager.work_building = 0
	villager.drop_task()
	if not _go_urgent(villager):
		_go_clear(villager)


## ออกเดินไปที่ต้นไม้หรือหินก้อนนี้ plot เป็น null เมื่อเก็บในพื้นที่ที่ผู้เล่นลาก
func _head_for(villager: Villager, cell: Vector2i, kind: Goods.Kind, plot: Building, taken: Dictionary[Vector2i, bool]) -> bool:
	if not _walk_beside(villager, _sides_of(cell), taken):
		_blocked[cell] = true
		return false
	# ทางที่รออยู่เอาหมดในรอบเดียว ทางจะได้เปิดเร็ว
	var load := _sim.world.remaining_at(cell) if _sim.town.waiting_roads().has(cell) else LOAD[plot.tier if plot else 0]
	_booked[villager.id] = mini(load, room_for(kind))
	villager.task = Villager.Task.GO_TO_WORK
	villager.work_kind = kind
	villager.work_cell = cell
	villager.work_building = plot.id if plot else 0
	return true


## คนว่างไปหาของในพื้นที่ที่ผู้เล่นลากไว้ ชนิดที่ใบสั่งซื้อยังขาดมากกว่าก่อน ไม่มีอะไรเหลือให้ทำคืน false
func _go_zone(villager: Villager) -> bool:
	var kinds: Array[Goods.Kind] = []
	kinds.assign(LAND.keys().filter(has_zone))
	kinds.sort_custom(func(a: Goods.Kind, b: Goods.Kind) -> bool: return room_for(a) > room_for(b))
	for kind in kinds:
		if room_for(kind) == 0:
			continue
		var taken := _taken(villager)
		for i in TRIES:
			var cell := _nearest_in_zone(villager, kind, taken)
			if cell == Town.NOWHERE:
				break
			if _head_for(villager, cell, kind, null, taken):
				return true
	return false


func _nearest_in_zone(villager: Villager, kind: Goods.Kind, taken: Dictionary[Vector2i, bool]) -> Vector2i:
	var best := Town.NOWHERE
	var nearest := INF
	for cell: Vector2i in _sim.zones.cells_by_kind().get(kind, []):
		var gap := villager.position.distance_squared_to(cell)
		if gap < nearest and _can_take(cell, kind, taken):
			nearest = gap
			best = cell
	return best


## ช่องที่คนอื่นทำอยู่หรือกำลังไปยืน
func _taken(villager: Villager) -> Dictionary[Vector2i, bool]:
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _sim.villagers:
		if other != villager and is_busy(other) and other.task != Villager.Task.HAUL:
			taken[other.cell() if other.path.is_empty() else other.path[-1]] = true
			if other.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER]:
				taken[other.work_cell] = true
	return taken


## ทางที่ผู้เล่นลากไว้ก่อน แล้วไล่จากวงในรอบโรงออกไป
func _next_cell(villager: Villager, plot: Building, kind: int, taken: Dictionary[Vector2i, bool]) -> Vector2i:
	var middle := plot.middle()
	var best := Town.NOWHERE
	var nearest := ROAD_REACH
	for cell in _sim.town.waiting_roads():
		var gap := middle.distance_to(cell)
		if gap < nearest and _can_take(cell, kind, taken):
			nearest = gap
			best = cell
	if best != Town.NOWHERE:
		return best
	var centre := Vector2i(middle.round())
	nearest = INF
	for ring in range(2, RANGE[plot.tier] + 1):
		for cell in _ring(centre, ring):
			var gap := villager.position.distance_to(cell)
			if gap < nearest and _can_take(cell, kind, taken):
				nearest = gap
				best = cell
		if best != Town.NOWHERE:
			return best
	return Town.NOWHERE


func _can_take(cell: Vector2i, kind: int, taken: Dictionary[Vector2i, bool]) -> bool:
	return _sim.world.in_bounds(cell) and _has(cell, kind) and not taken.has(cell) and not _blocked.has(cell) \
		and _sides_of(cell).any(_sim.simple.strollers.is_open)


static func _ring(centre: Vector2i, ring: int) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for i in range(-ring, ring + 1):
		found.append(centre + Vector2i(i, -ring))
		found.append(centre + Vector2i(i, ring))
		if absi(i) < ring:
			found.append(centre + Vector2i(-ring, i))
			found.append(centre + Vector2i(ring, i))
	return found


## เดินไปช่องว่างที่ใกล้ที่สุดในกลุ่มนี้ คืน false ถ้าไปไม่ถึงสักช่อง is_wading คือแทรกผ่านป่าไปได้
func _walk_beside(villager: Villager, cells: Array[Vector2i], taken: Dictionary[Vector2i, bool], is_wading := false) -> bool:
	var walkers := _sim.simple.strollers
	var fits := walkers.is_passable if is_wading else walkers.is_open
	var open := cells.filter(func(cell: Vector2i) -> bool: return not taken.has(cell) and fits.call(cell) and (_sim.town.building_at(cell) == null or _sim.town.building_at(cell).awaits_ground))
	open.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return villager.position.distance_squared_to(a) < villager.position.distance_squared_to(b))
	for cell: Vector2i in open.slice(0, TRIES):
		if walkers.walk_to(villager, cell, is_wading):
			return true
	return false


func _pick_up(villager: Villager) -> void:
	if _is_in_the_way(villager.work_cell):
		_finish_urgent(villager)
		return
	villager.carried_kind = villager.work_kind
	villager.work_left = 0.0
	villager.carried = _sim.world.take(villager.work_cell, _booked.get(villager.id, LOAD[0]))
	_booked.erase(villager.id)
	villager.task = Villager.Task.HAUL
	villager.work_building = 0


## ถึงแล้วของเข้าคลังและได้เช็ค ยังไม่ถึงก็เดินไปที่ส่งของที่ใกล้สุด ไปไม่ได้เลยก็ถือว่าส่งแล้ว งานจะได้ไม่ค้าง
## คลังเต็มทั้งที่ใบสั่งซื้อยังไม่ครบ ส่วนที่เหลือถือรอส่งใหม่ ไม่มีใบสั่งซื้อแล้ว (ยกเลิกกลางทาง) ก็วางทิ้ง คนจะได้ไม่ค้าง
func _bring(villager: Villager) -> void:
	var walkers := _sim.simple.strollers
	var store: Building = _sim.town.buildings.get(villager.work_building)
	if store == null or not _is_at(villager, store):
		for place in _stores_by(villager):
			var goal := walkers.nearest_gate(place, villager.position)
			if goal == Town.NOWHERE:
				goal = walkers.open_near(Strollers.gate_of(place), 3)
			if goal != Town.NOWHERE and walkers.walk_to(villager, goal) and villager.is_walking():
				villager.work_building = place.id
				return
	var kind := villager.carried_kind as Goods.Kind
	var accepted := orders.deliver(villager, kind, villager.carried)
	villager.carried -= accepted
	if villager.carried > 0 and orders.needs(kind) > 0:
		villager.work_left = EconomyConfig.WAIT_SECONDS
		return
	villager.carried = 0
	villager.drop_task()
	villager.work_building = 0
	# มีคนส่งของอยู่ตรงนี้ก่อนแล้ว วางแล้วไปเลย จะได้ไม่ยืนซ้อนกัน
	var is_crowded := _sim.villagers.any(func(other: Villager) -> bool: return other != villager and not other.is_walking() and other.position == villager.position)
	villager.rest_time = 0.0 if is_crowded else _sim.random_between(BREATH)
	var work := Knacks.WORK_OF[kind]
	if accepted > 0 and Knacks.add_trip(villager, work):
		discovered.emit(villager, work)
	if store and store.id == villager.employer and is_maker(store) and not orders.cheques.is_on_strike:
		_go_in(villager, store, YARD_WORK, TEND_SECONDS)


static func _is_at(villager: Villager, store: Building) -> bool:
	return Strollers.sides_of(store).any(func(front: Vector2i) -> bool:
		var gate := Strollers.gates_of(store, front)[0]
		return maxi(absi(gate.x - villager.cell().x), absi(gate.y - villager.cell().y)) <= 3)


## ศาลากลาง คนของโรงส่งที่โรงตัวเองหรือโกดังก็ได้ ใกล้ตัวก่อน
func _stores_by(villager: Villager) -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if building.is_open() and (building.type == BuildingTypes.MEETING_HALL or villager.employer != 0 and (building.id == villager.employer or building.type == BuildingTypes.WAREHOUSE)):
			found.append(building)
	found.sort_custom(func(a: Building, b: Building) -> bool: return villager.position.distance_squared_to(a.middle()) < villager.position.distance_squared_to(b.middle()))
	return found.slice(0, TRIES)


func _go_build(villager: Villager) -> bool:
	var site: Building = null
	var nearest := BUILD_REACH
	for other in _sim.town.sites():
		var gap := other.middle().distance_to(villager.position)
		if gap < nearest and not other.awaits_ground and _coming_to(other) < PlotWorks.MOST_HELPERS:
			nearest = gap
			site = other
	if site == null:
		return false
	var beside: Array[Vector2i] = []
	for cell in Town.cells_in(site.footprint().grow(1)):
		if not site.footprint().has_point(cell):
			beside.append(cell)
	if not _walk_beside(villager, beside, _taken(villager)):
		return false
	villager.task = Villager.Task.GO_TO_BUILD
	villager.work_building = site.id
	return true


func _coming_to(site: Building) -> int:
	var count := 0
	for villager in _sim.villagers:
		if villager.task in [Villager.Task.GO_TO_BUILD, Villager.Task.BUILD] and villager.work_building == site.id:
			count += 1
	return count
