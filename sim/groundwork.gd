class_name Groundwork
extends RefCounted
## จ้างชาวบ้านปรับที่ดิน (T121): ผู้เล่นระบายเป็นแผน จ่ายของกับค่าแรงไว้ก่อน แล้วคนที่ว่างเดินมาขุดหรือเกลี่ยทีละช่อง
## ช่องที่ทำไม่ได้แล้วเพราะมีของมาวางถูกตัดออกจากแผนและได้ของคืน กติกาของที่ดินอยู่ใน Earthworks

signal changed

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_DIG, Villager.Task.DIG]
## ค่าแรงต่อช่อง คนที่ทำเสร็จได้ไป
const WAGE := 1
## วินาทีต่อช่องสำหรับคนธรรมดาหนึ่งคน
const LABOR: Dictionary[int, float] = {
	Earthworks.Work.RAISE: 15.0, Earthworks.Work.LOWER: 13.0, Earthworks.Work.DIG: 13.0, Earthworks.Work.FILL: 13.0, Earthworks.Work.RESTORE: 11.0}
## คนที่มาทำพร้อมกันได้ไม่เกินสัดส่วนนี้ของเมือง แต่อย่างน้อยสองคน
const MAX_SHARE := 0.25
const LEAST := 2
## ยืนทำได้ไกลจากช่องไม่เกินนี้ กลางน้ำไกลกว่านี้ไม่มีที่ยืน
const REACH := 6
## ช่องลึกเข้าไปในแผนหนึ่งชั้นเหมือนอยู่ใกล้หรือไกลกว่าที่เป็นจริงเท่านี้
const DEPTH_PULL := 7.0
## ปรับเสร็จเท่านี้ช่องนับเป็นงานหนึ่งรอบ
const CELLS_PER_JOB := 2.0
const TRIES := 10

## ปิดในเมืองทดสอบ ที่ดินเปลี่ยนทันที เปิดในเกมจริง
var enabled := false

var _sim: Simulation
## แผนที่ยังไม่เสร็จ เก่าไปใหม่ {id, work, base, left: ช่อง -> แรงที่เหลือ}
var _orders: Array[Dictionary] = []
var _next_id := 1
## ช่องที่แต่ละคนกำลังทำ
var _crew: Dictionary[int, Vector2i] = {}
var _undone: Array[Dictionary] = []


func _init(sim: Simulation) -> void:
	_sim = sim


func is_empty() -> bool:
	return _orders.is_empty()


## แผนทั้งหมดให้ภาพวาด
func orders() -> Array[Dictionary]:
	return _orders


func has(cell: Vector2i) -> bool:
	return _orders.any(func(order: Dictionary) -> bool: return order.left.has(cell))


func cells_left() -> int:
	return _orders.reduce(func(sum: int, order: Dictionary) -> int: return sum + order.left.size(), 0)


func workers() -> int:
	return _crew.size()


## ช่องที่คนนี้กำลังทำ
func cell_of(villager: Villager) -> Vector2i:
	return _crew.get(villager.id, villager.work_cell)


## ช่องที่สั่งเพิ่มได้ ช่องที่อยู่ในแผนแล้วไม่นับซ้ำ
func able(cells: Array[Vector2i], work: Earthworks.Work, base: int) -> Array[Vector2i]:
	return Earthworks.able(_sim.town, cells, work, base).filter(func(cell: Vector2i) -> bool: return not has(cell))


func wage(count: int) -> int:
	return count * WAGE if enabled else 0


func check(cells: Array[Vector2i], work: Earthworks.Work) -> Earthworks.Problem:
	if not _sim.town.stock.missing(Earthworks.cost_of(work, cells.size())).is_empty():
		return Earthworks.Problem.CANT_AFFORD
	if _sim.trade.coins < wage(cells.size()):
		return Earthworks.Problem.CANT_PAY
	if not cells.any(func(cell: Vector2i) -> bool: return _spot_beside(cell, Town.NOWHERE, {}) != Town.NOWHERE):
		return Earthworks.Problem.CANT_REACH
	return Earthworks.Problem.OK


## สั่งงาน cells ต้องผ่าน able แล้ว
func order(cells: Array[Vector2i], work: Earthworks.Work, base: int) -> Earthworks.Problem:
	var problem := check(cells, work)
	if problem == Earthworks.Problem.OK:
		_undone.clear()
		_add(cells, work, base)
	return problem


func _add(cells: Array[Vector2i], work: Earthworks.Work, base: int) -> void:
	_sim.town.stock.spend(Earthworks.cost_of(work, cells.size()))
	_sim.trade.coins -= wage(cells.size())
	var left: Dictionary[Vector2i, float] = {}
	for cell in cells:
		left[cell] = LABOR[work]
	_orders.append({"id": _next_id, "work": work, "base": base, "left": left})
	_next_id += 1
	_sim.call_builders()
	changed.emit()


## เอาช่องออกจากแผน ได้ของและค่าแรงคืน คืนจำนวนที่ถอน
func cancel(cells: Array[Vector2i]) -> int:
	var count := 0
	for order: Dictionary in _orders.duplicate():
		var mine := cells.filter(func(cell: Vector2i) -> bool: return order.left.has(cell))
		for cell: Vector2i in mine:
			order.left.erase(cell)
		_give_back(order, mine.size())
		count += mine.size()
	if count > 0:
		_tidy()
	return count


func can_undo() -> bool:
	return not _orders.is_empty()


func can_redo() -> bool:
	return not _undone.is_empty()


## ยกเลิกแผนล่าสุดส่วนที่ยังไม่ได้ทำ
func undo() -> Earthworks.Problem:
	if _orders.is_empty():
		return Earthworks.Problem.NOT_HERE
	var last: Dictionary = _orders.pop_back()
	_give_back(last, last.left.size())
	_undone.append(last)
	_tidy()
	return Earthworks.Problem.OK


func redo() -> Earthworks.Problem:
	if _undone.is_empty():
		return Earthworks.Problem.NOT_HERE
	var last := _undone[-1]
	var wanted: Array[Vector2i] = []
	wanted.assign(last.left.keys())
	var cells := able(wanted, last.work, last.base)
	var problem := check(cells, last.work) if not cells.is_empty() else Earthworks.Problem.CHANGED_SINCE
	if problem in [Earthworks.Problem.CANT_AFFORD, Earthworks.Problem.CANT_PAY]:
		return problem
	_undone.pop_back()
	if problem == Earthworks.Problem.OK:
		_add(cells, last.work, last.base)
	else:
		changed.emit()
	return problem


func _give_back(order: Dictionary, count: int) -> void:
	if count > 0:
		_sim.town.stock.give_back(Earthworks.cost_of(order.work, count))
		_sim.trade.coins += count * WAGE


## ทิ้งแผนที่หมดแล้ว และปล่อยคนที่ช่องของตัวเองไม่อยู่ในแผน
func _tidy() -> void:
	_orders.assign(_orders.filter(func(order: Dictionary) -> bool: return not order.left.is_empty()))
	for villager in _sim.villagers:
		if villager.task in TASKS and not (_crew.has(villager.id) and has(_crew[villager.id])):
			_crew.erase(villager.id)
			villager.drop_task()
	changed.emit()


## ไปทำช่องที่ควรทำก่อน คืน false ถ้าไม่มีงานหรือมีคนพอแล้ว
func seek(villager: Villager) -> bool:
	if _orders.is_empty() or _sim.town.stock.food() < _sim.villagers.size() * Needs.MEAL:
		return false
	_count_crew()
	if _crew.size() >= maxi(roundi(_sim.villagers.size() * MAX_SHARE), LEAST):
		return false
	var taken: Dictionary[Vector2i, bool] = {}
	for id in _crew:
		taken[_crew[id]] = true
	for order: Dictionary in _orders.duplicate():
		var ready := _ready_cells(order)
		var depths := _depths(order.left)
		# เนินกับสระทำจากข้างในออกมา คนจึงมีที่ยืน ส่วนลดเนินกับถมน้ำทำจากริมเข้าไป
		var pull := DEPTH_PULL if order.work in [Earthworks.Work.RAISE, Earthworks.Work.DIG] else -DEPTH_PULL
		var ranks: Dictionary[Vector2i, float] = {}
		for cell in ready:
			if not taken.has(cell):
				ranks[cell] = villager.position.distance_to(cell) - depths[cell] * pull
		var cells := ranks.keys()
		cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return ranks[a] < ranks[b])
		for cell: Vector2i in cells.slice(0, TRIES):
			var spot := _spot_beside(cell, villager.cell(), taken)
			if spot == Town.NOWHERE:
				continue
			_crew[villager.id] = cell
			villager.task = Villager.Task.GO_TO_DIG
			villager.reason = Villager.Reason.GROUNDWORK
			villager.work_building = 0
			villager.work_cell = spot
			villager.rest_time = 0.0
			villager.walk_to(spot, _sim.pathfinder)
			return true
	return false


func _count_crew() -> void:
	for id: int in _crew.keys():
		var villager := _sim.battle.villager(id)
		if villager == null or villager.task not in TASKS:
			_crew.erase(id)


## ช่องที่ลงมือได้ตอนนี้ ช่องที่ทำไม่ได้อีกแล้วถูกตัดออกพร้อมคืนของ
func _ready_cells(order: Dictionary) -> Array[Vector2i]:
	var ready: Array[Vector2i] = []
	var lost: Array[Vector2i] = []
	for cell: Vector2i in order.left:
		if Earthworks.check(_sim.town, cell, order.work, order.base) == Earthworks.Problem.OK:
			ready.append(cell)
		else:
			lost.append(cell)
	# คืนที่ดินเดิมต้องไล่ทีละขั้น ช่องที่ยังทำไม่ได้รอช่องข้างๆ ก่อน
	if not lost.is_empty() and (order.work != Earthworks.Work.RESTORE or ready.is_empty()):
		cancel(lost)
	return ready


## แต่ละช่องอยู่ลึกจากขอบแผนกี่ชั้น
static func _depths(left: Dictionary) -> Dictionary[Vector2i, int]:
	var depths: Dictionary[Vector2i, int] = {}
	var edge: Array[Vector2i] = []
	for cell: Vector2i in left:
		if Neighborhoods.around(cell).any(func(near: Vector2i) -> bool: return not left.has(near)):
			depths[cell] = 0
			edge.append(cell)
	var next := 0
	while next < edge.size():
		var cell := edge[next]
		next += 1
		for near in Neighborhoods.around(cell):
			if left.has(near) and not depths.has(near):
				depths[near] = depths[cell] + 1
				edge.append(near)
	return depths


## ที่ยืนใกล้ช่องที่สุดซึ่งเดินไปถึงจาก from (NOWHERE คือจากในเมือง) และไม่ใช่ช่องที่คนอื่นกำลังทำ
func _spot_beside(cell: Vector2i, from: Vector2i, taken: Dictionary[Vector2i, bool]) -> Vector2i:
	for reach in range(1, REACH + 1):
		var best := Town.NOWHERE
		var least := INF
		for spot in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(reach)):
			if maxi(absi(spot.x - cell.x), absi(spot.y - cell.y)) != reach or taken.has(spot):
				continue
			if not (_sim.pathfinder.reaches_town(spot) if from == Town.NOWHERE else _sim.pathfinder.is_reachable(from, spot)):
				continue
			var far := Vector2(spot).distance_to(cell) * 10.0 + Vector2(spot).distance_to(from)
			if far < least:
				least = far
				best = spot
		if best != Town.NOWHERE:
			return best
	return Town.NOWHERE


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	var cell: Vector2i = _crew.get(villager.id, Town.NOWHERE)
	var mine := _orders.filter(func(order: Dictionary) -> bool: return order.left.has(cell))
	if mine.is_empty():
		_leave(villager)
		return
	if villager.cell() != villager.work_cell:
		if not villager.walk_to(villager.work_cell, _sim.pathfinder):
			_leave(villager)
		return
	villager.task = Villager.Task.DIG
	var order: Dictionary = mine[0]
	order.left[cell] -= delta * WorkSystem.effort(villager)
	if order.left[cell] > 0.0:
		return
	_finish(order, cell, villager)


func _leave(villager: Villager) -> void:
	_crew.erase(villager.id)
	villager.drop_task()


func _finish(order: Dictionary, cell: Vector2i, villager: Villager) -> void:
	if Earthworks.check(_sim.town, cell, order.work, order.base) != Earthworks.Problem.OK or _sim.shape_cell(cell, order.work) != Earthworks.Problem.OK:
		if order.work == Earthworks.Work.RESTORE and Earthworks.check(_sim.town, cell, order.work, order.base) != Earthworks.Problem.OK and _sim.town.land_log.is_shaped(_sim.world, cell):
			# ช่องข้างๆ ต้องคืนก่อน ค่อยกลับมาทำ
			order.left[cell] = 1.0
			_leave(villager)
			return
		cancel([cell])
		_leave(villager)
		return
	if order.work == Earthworks.Work.RESTORE and _sim.town.land_log.is_shaped(_sim.world, cell):
		order.left[cell] = LABOR[order.work]
		return
	order.left.erase(cell)
	villager.purse += WAGE
	villager.labor += 1.0 / CELLS_PER_JOB
	_leave(villager)
	_tidy()


func to_data() -> Dictionary:
	return {"enabled": enabled, "orders": _orders, "next": _next_id}


## คนที่กำลังทำอยู่ตอนบันทึกเลือกงานใหม่
func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", enabled)
	_next_id = data.get("next", 1)
	_orders.clear()
	for kept: Dictionary in data.get("orders", []):
		var left: Dictionary[Vector2i, float] = {}
		left.assign(kept.left)
		_orders.append({"id": kept.id, "work": kept.work, "base": kept.base, "left": left})
	_crew.clear()
	_undone.clear()
	for villager in _sim.villagers:
		if villager.task in TASKS:
			villager.drop_task()
	changed.emit()
