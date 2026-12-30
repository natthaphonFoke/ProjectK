class_name Requests
extends RefCounted
## คำขอจากเมืองเพื่อนบ้าน: ขอของจำนวนหนึ่งก่อนหมดเวลา ส่งครบได้เหรียญดีกว่าขายพ่อค้า และได้ไมตรี
## ทำให้เมืองที่ของเต็มคลังแล้วยังมีงานให้ทำ

signal changed
signal arrived(request: Dictionary)
signal filled(request: Dictionary)
signal missed(request: Dictionary)

enum SendError { OK, NO_GOODS }

## เริ่มมีคนมาขอตั้งแต่ยุคนี้
const FIRST_ERA := Eras.Era.TOWN
## คำขอที่ค้างได้พร้อมกัน ตามยุค
const MOST: Array[int] = [0, 2, 3]
const HOURS := Vector2(8.3, 11.5)
## มาอีกหลังจากนี้กี่วัน ตามยุค
const GAP: Array[int] = [1, 2, 1]
const DAYS := Vector2i(2, 3)
const LAST_HOUR := 20.0
## จำนวนที่ขอต่อชาวเมืองหนึ่งคน
const SHARE: Dictionary[int, float] = {
	Goods.Kind.WOOD: 1.1, Goods.Kind.STONE: 0.6, Goods.Kind.CROPS: 1.2, Goods.Kind.MEAT: 1.2,
	Goods.Kind.BREAD: 1.3, Goods.Kind.WOOL: 0.8, Goods.Kind.CLOTH: 0.4, Goods.Kind.ALE: 0.7,
	Goods.Kind.ORE: 0.5, Goods.Kind.TOOLS: 0.25, Goods.Kind.FISH: 1.1, Goods.Kind.FRUIT: 1.1, Goods.Kind.PELT: 0.2,
}
const SWING := 0.25
## ขอไม่เกินส่วนนี้ของที่คลังเก็บได้
const MOST_OF_STORE := 0.5
const LOT := 10
## เหรียญเทียบกับราคากลางของพ่อค้า
const BONUS := 1.5
const FRIENDSHIP := 0.08
const REGRET := 0.04
## ส่งครบกี่ครั้งแล้วขอมากขึ้น เพราะชื่อเสียงดังขึ้น
const FAME := 0.04
const MAX_FAME := 1.6


## เกวียนที่ขนของออกจากเมือง
class Courier extends Traveler:
	var place := Region.Place.SALT_BAY

	func speed() -> float:
		return 1.7


## แต่ละคำขอมี place kind amount coins until (tick)
var open: Array[Dictionary] = []
var couriers: Array[Courier] = []
## ส่งครบมาแล้วกี่ครั้ง
var done := 0
var next_tick := 0
var _sim: Simulation
var _rng: RandomNumberGenerator


func _init(sim: Simulation, rng: RandomNumberGenerator) -> void:
	_sim = sim
	_rng = rng


func tick(now: int, delta: float) -> void:
	for courier: Courier in couriers.duplicate():
		courier.previous_position = courier.position
		courier.walk(delta, _sim.pathfinder)
		if not courier.is_walking():
			couriers.erase(courier)
	for request: Dictionary in open.filter(func(r: Dictionary) -> bool: return now >= r.until):
		open.erase(request)
		_sim.region.befriend(request.place, -REGRET)
		missed.emit(request)
		changed.emit()
	if now < next_tick or _sim.town.era < FIRST_ERA:
		return
	# เพิ่งขึ้นยุคหรือเพิ่งโหลดไฟล์เก่า รอให้ถึงเช้าก่อน
	if next_tick > 0 and open.size() < MOST[_sim.town.era] and _sim.raids.is_calm():
		_ask(now)
	next_tick = Raids.tick_of(Simulation.day_at(now) + _rng.randi_range(1, GAP[_sim.town.era]), _rng.randf_range(HOURS.x, HOURS.y))


func check_send(index: int) -> SendError:
	return SendError.OK if _sim.town.stock.amount(open[index].kind) >= open[index].amount else SendError.NO_GOODS


## ส่งของให้ครบตามคำขอ คืน false ถ้าของไม่พอ
func send(index: int) -> bool:
	if index >= open.size() or check_send(index) != SendError.OK:
		return false
	var request := open[index]
	open.remove_at(index)
	_sim.town.stock.spend({request.kind: request.amount})
	if _sim.market != null:
		_sim.market.record_outflow(request.kind, request.amount)
	# หาของมาเติมคลังต่อเลย
	_sim.town.stock.request(request.kind)
	_sim.trade.earn(request.coins)
	_sim.region.befriend(request.place, FRIENDSHIP)
	done += 1
	_sim.chronicle.add(Chronicle.Kind.HELPED_TOWN, "%s %d ให้%s" % [Goods.NAMES[request.kind], request.amount, Region.NAMES[request.place]])
	_send_cart(request.place)
	filled.emit(request)
	changed.emit()
	return true


## ให้ชาวบ้านหาของชนิดนี้เพิ่มตั้งแต่ตอนนี้ แม้ยังไม่ต่ำกว่าเป้า
func prepare(index: int) -> void:
	_sim.town.stock.request(open[index].kind)


## เหลือเวลากี่ชั่วโมงในเกม
static func hours_left(request: Dictionary, now: int) -> float:
	return maxf(request.until - now, 0.0) * Simulation.STEP * 24.0 / Simulation.DAY_SECONDS


func map_changed() -> void:
	for courier in couriers:
		courier.map_changed(_sim.pathfinder)


func to_data() -> Dictionary:
	return {"open": open.duplicate(true), "done": done, "next_tick": next_tick,
		"couriers": couriers.map(func(c: Courier) -> Dictionary: return {"place": c.place, "position": c.position, "path": c.path.duplicate()})}


func load_data(data: Dictionary) -> void:
	open.assign(data.get("open", []).duplicate(true))
	done = data.get("done", 0)
	next_tick = data.get("next_tick", 0)
	couriers.clear()
	for saved: Dictionary in data.get("couriers", []):
		var courier := Courier.new()
		courier.place = saved.place
		courier.position = saved.position
		courier.previous_position = saved.position
		courier.path.assign(saved.path)
		couriers.append(courier)


## ขอเฉพาะของที่เมืองเราทำได้ และไม่ซ้ำกับที่ค้างอยู่
func _ask(now: int) -> void:
	var choices: Array[Dictionary] = []
	for place in Region.TOWNS:
		for kind: Goods.Kind in Region.WANTS[place]:
			if _can_make(kind) and not open.any(func(r: Dictionary) -> bool: return r.kind == kind or r.place == place):
				choices.append({"place": place, "kind": kind})
	if choices.is_empty():
		return
	var request := choices[_rng.randi_range(0, choices.size() - 1)]
	var fame := minf(1.0 + FAME * done, MAX_FAME)
	var wish := _sim.residents().size() * SHARE[request.kind] * fame * _rng.randf_range(1.0 - SWING, 1.0 + SWING)
	var most := _sim.town.stock.stop_amount(request.kind) * MOST_OF_STORE
	request.amount = maxi(roundi(minf(wish, most) / LOT) * LOT, LOT)
	var market_mult := _sim.market.request_reward_multiplier(request.kind) if _sim.market != null else 1.0
	var price: float = Trade.PRICES[request.kind] / float(Trade.LOT) * BONUS * market_mult * (1.0 + Region.FRIENDLY_PRICE * _sim.region.friendship[request.place])
	request.coins = maxi(1, roundi(request.amount * price))
	request.until = Raids.tick_of(Simulation.day_at(now) + _rng.randi_range(DAYS.x, DAYS.y), LAST_HOUR)
	open.append(request)
	arrived.emit(request)
	changed.emit()


func _can_make(kind: Goods.Kind) -> bool:
	return not Goods.CRAFTED.has(kind) or _sim.town.count_of(Goods.CRAFTED[kind]) > 0


## เกวียนออกจากศาลากลางไปทางขอบแผนที่ที่ใกล้สุด ไม่มีทางก็ถือว่าส่งไปแล้ว
func _send_cart(place: Region.Place) -> void:
	var courier := Courier.new()
	courier.place = place
	var spots := _sim.town.hall_cells().filter(func(cell: Vector2i) -> bool: return _sim.pathfinder.is_walkable(cell) and not _sim.pathfinder.is_cut_off(cell))
	if spots.is_empty():
		return
	var start: Vector2i = spots[_rng.randi_range(0, spots.size() - 1)]
	var exit := Town.NOWHERE
	for cell in _sim.town.world.edge_cells():
		if (exit == Town.NOWHERE or start.distance_squared_to(cell) < start.distance_squared_to(exit)) and _sim.pathfinder.is_reachable(start, cell):
			exit = cell
	if exit == Town.NOWHERE:
		return
	courier.position = Vector2(start)
	courier.previous_position = courier.position
	courier.walk_to(exit, _sim.pathfinder)
	couriers.append(courier)
