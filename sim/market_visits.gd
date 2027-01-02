class_name MarketVisits
extends RefCounted
## ชาวบ้านที่ว่างแวะซื้อของที่ตลาด (T167) ร้านแรกของเมืองที่รับเช็ค จ่ายครั้งละ EconomyConfig.MARKET_PRICE แล้วพักไว้ก่อนค่อยซื้ออีก

var _sim: Simulation
var _shops: ShopLedger
var _clock := 0.0
## หมายเลขคน -> เวลาที่ซื้อครั้งล่าสุด
var _bought: Dictionary[int, float] = {}


func _init(sim: Simulation, shops: ShopLedger) -> void:
	_sim = sim
	_shops = shops


func tick(delta: float) -> void:
	_clock += delta


func _wants(villager: Villager) -> bool:
	return _clock - _bought.get(villager.id, -INF) >= EconomyConfig.MARKET_AGAIN_SECONDS and _shops.means_of(villager) >= EconomyConfig.MARKET_PRICE


## หน้าแผงหรือประตูตลาดที่คนนี้อยากไปตอนนี้ NOWHERE ถ้าไม่อยากไปหรือไม่มีตลาดใกล้ๆ
func goal_for(villager: Villager) -> Vector2i:
	if not _wants(villager) or _sim.random_between(Vector2(0.0, 1.0)) > EconomyConfig.MARKET_CHANCE:
		return Town.NOWHERE
	var best := Town.NOWHERE
	var nearest := EconomyConfig.MARKET_REACH
	for building: Building in _sim.town.buildings.values():
		if building.type != BuildingTypes.MARKET_SQUARE or not building.is_open():
			continue
		var gate := _sim.simple.strollers.nearest_gate(building, villager.position)
		if gate != Town.NOWHERE and villager.position.distance_to(gate) < nearest:
			nearest = villager.position.distance_to(gate)
			best = gate
	if best == Town.NOWHERE:
		return best
	var stall := _sim.simple.strollers.free_spot(_sim.town.building_at(best), [Yards.Work.BUY], villager, true)
	return stall if stall != Town.NOWHERE else best


## คนนี้เพิ่งเดินมาถึงที่ที่ตั้งใจไป
func arrived(villager: Villager) -> void:
	var building := _sim.town.building_at(villager.cell())
	if building and building.type == BuildingTypes.MARKET_SQUARE and building.is_open() and villager.task == Villager.Task.NONE and _wants(villager):
		_bought[villager.id] = _clock
		_shops.pay_shop_or_trade(villager.id, EconomyConfig.MARKET_PRICE, true, str(building.id))
