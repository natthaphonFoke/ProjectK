class_name PlotWorks
extends RefCounted
## เงิน ไม้ หิน และงานก่อสร้างของแปลงใน SimpleTown (T153): จ่ายครบตอนวาง แล้วรอช่างสร้างในนั่งร้านจนเสร็จ คนว่างในเมืองมาช่วยให้เร็วขึ้น
## ของอยู่ที่ Town.stock เงินอยู่ที่ Trade.coins (Treasury) ทางเดินยังฟรี ราคาก่อสร้างอยู่ที่หัวไฟล์นี้ ตัวเลขของการรับซื้ออยู่ที่ EconomyConfig

signal finished(plot: Building)

## แต่ละเลเวล: [ไม้ หิน ค่าก่อสร้างเป็นทองแดง วินาทีที่สร้าง]
const PRICES: Dictionary[StringName, Array] = {
	BuildingTypes.HOMESTEAD: [[15, 5, 30, 25.0], [25, 20, 60, 45.0]],
	BuildingTypes.VILLAGE_WELL: [[4, 12, 20, 15.0]],
	BuildingTypes.LUMBER_CAMP: [[20, 0, 50, 35.0], [40, 30, 120, 60.0]],
	BuildingTypes.STONE_YARD: [[25, 0, 50, 35.0], [50, 20, 120, 60.0]],
	BuildingTypes.WAREHOUSE: [[50, 25, 80, 50.0]],
	BuildingTypes.MARKET_SQUARE: [[80, 40, 150, 70.0]],
	BuildingTypes.MEETING_HALL: [[100, 80, 250, 90.0]],
	BuildingTypes.ORE_MINE: [[60, 30, 120, 60.0]],
}
## หลังแรกของสองอย่างนี้ฟรีเมื่อเงินที่มีซื้อของที่ขาดและจ่ายค่าก่อสร้างไม่ไหวแล้ว เมืองจึงไม่มีทางตัน
const FIRST_IS_FREE: Array[StringName] = [BuildingTypes.HOMESTEAD, BuildingTypes.LUMBER_CAMP]
## ของในคลังของเมืองใหม่ เริ่มจากศูนย์ เงินตั้งต้นและความจุอยู่ที่ EconomyConfig
const START_GOODS: Dictionary[int, int] = {}
## ค่าเช่าบ้าน: ทุก RENT_SECONDS ได้คนละ RENT ทองแดง คนที่พักศาลากลางไม่ต้องจ่าย
const RENT := 1
const RENT_SECONDS := 30.0
## คนในเมืองมาช่วยช่างได้หลังละกี่คน และเร็วขึ้นคนละเท่าไรของความเร็วช่าง
const MOST_HELPERS := 3
const HELP := 0.5
## รื้อแล้วได้คืนส่วนนี้ของที่จ่ายไป ที่ยังสร้างไม่เสร็จได้คืนครบ
const REFUND := 0.5


class Price:
	var goods: Dictionary[int, int] = {}
	var coins := 0
	var seconds := 0.0


var crew: PlotCrew
var treasury: Treasury
## ใบสั่งซื้อ เช็คเมือง วัน และรายได้ร้าน (T167)
var days := DayManager.new()
var cheques: ChequeManager
var orders: BuyOrders
var shops: ShopLedger
var market: MarketVisits
## ทางและที่ก่อสร้างที่ผู้เล่นจ้างให้รีบมาตัดต้นไม้ (T166, T171)
var urgent: UrgentWork
var _sim: Simulation
var _until_rent := RENT_SECONDS


func _init(sim: Simulation) -> void:
	_sim = sim
	treasury = Treasury.new(sim.trade)
	cheques = ChequeManager.new(sim, treasury, days)
	orders = BuyOrders.new(sim.town.stock, days, cheques)
	shops = ShopLedger.new(sim, treasury, cheques)
	market = MarketVisits.new(sim, shops)
	urgent = UrgentWork.new(sim, treasury)
	crew = PlotCrew.new(sim, orders, urgent)


## ของตั้งต้น เรียกเมื่อเมืองยังไม่เคยมีระบบนี้
func give_start() -> void:
	_sim.town.stock.set_amounts(START_GOODS)
	_sim.trade.coins = EconomyConfig.START_COPPER


static func seconds_of(type: StringName, tier: int) -> float:
	return PRICES[type][tier][3]


## ราคาเต็มของเลเวลนั้น
static func full_price(type: StringName, tier := 0) -> Price:
	var row: Array = PRICES[type][tier]
	var price := Price.new()
	for i in 2:
		if row[i] > 0:
			price.goods[[Goods.Kind.WOOD, Goods.Kind.STONE][i]] = row[i]
	price.coins = row[2]
	price.seconds = row[3]
	return price


## ราคาที่ต้องจ่ายตอนนี้
func price_of(type: StringName, tier := 0) -> Price:
	var price := full_price(type, tier)
	if tier == 0 and type in FIRST_IS_FREE and not _sim.town.has_any(type) and not treasury.can_afford(_cost_from_nothing(price)):
		price.goods.clear()
		price.coins = 0
	return price


## ทองแดงที่ต้องมีจึงจะได้ของที่ขาดและจ่ายค่าก่อสร้างครบ
func _cost_from_nothing(price: Price) -> int:
	var sum := price.coins
	var lacking := _sim.town.stock.lacks(price.goods)
	for kind in lacking:
		sum += lacking[kind] * ResourceRegistry.base_price(ResourceRegistry.id_of(kind))
	return sum


func check(price: Price) -> Town.BuildError:
	if not _sim.town.stock.lacks(price.goods).is_empty():
		return Town.BuildError.CANT_AFFORD
	return Town.BuildError.OK if _sim.trade.coins >= price.coins else Town.BuildError.NO_COINS


## ของและเงินที่ยังขาด ว่างถ้าพอ
func lack_text(price: Price) -> String:
	var parts := PackedStringArray()
	var lacking := _sim.town.stock.lacks(price.goods)
	if not lacking.is_empty():
		parts.append(Goods.describe(lacking))
	if _sim.trade.coins < price.coins:
		parts.append(Currency.text(price.coins - _sim.trade.coins))
	return " ".join(parts)


static func describe(price: Price) -> String:
	var parts := PackedStringArray()
	if not price.goods.is_empty():
		parts.append(Goods.describe(price.goods))
	if price.coins > 0:
		parts.append(Currency.text(price.coins))
	return " ".join(parts) if parts else "ฟรี"


func pay(plot: Building, price: Price) -> void:
	_sim.town.stock.take_out(price.goods)
	_sim.trade.earn(-price.coins)
	for kind in price.goods:
		plot.paid[kind] = plot.paid.get(kind, 0) + price.goods[kind]
	plot.paid_coins += price.coins


## คืนเงินและของของแปลงที่เพิ่งรื้อ
func refund(plot: Building) -> void:
	# ไม่ใช้ is_open() ไม่อย่างนั้นย้ายบ้านที่เสร็จแล้วไปทับต้นไม้ก่อนรื้อจะได้คืนครบ
	var part := REFUND if plot.is_done() or plot.is_rising else 1.0
	var back: Dictionary[int, int] = {}
	for kind in plot.paid:
		back[kind] = floori(plot.paid[kind] * part)
	_sim.town.stock.give_back(back)
	_sim.trade.earn(floori(plot.paid_coins * part))


## ไม้และหินเก็บได้ชนิดละเท่าไร: ศาลากลางรวมโกดังที่เสร็จแล้ว
func rooms() -> Dictionary[int, int]:
	var stores := 0
	for building: Building in _sim.town.buildings.values():
		if building.type == BuildingTypes.WAREHOUSE and building.is_open():
			stores += 1
	var found: Dictionary[int, int] = {}
	for id in ResourceRegistry.ids():
		found[ResourceRegistry.kind_of(id)] = ResourceRegistry.town_hall_cap(id) + stores * EconomyConfig.WAREHOUSE_ROOM
	return found


## คนที่จ่ายค่าเช่า คือคนที่มีบ้านอยู่
func tenants() -> int:
	return _sim.villagers.filter(func(who: Villager) -> bool:
		var home: Building = _sim.town.buildings.get(who.home)
		return home != null and home.type == BuildingTypes.HOMESTEAD).size()


## ทองแดงต่อนาทีตอนนี้
func income() -> float:
	return tenants() * RENT * 60.0 / RENT_SECONDS


## เหลืออีกกี่วินาทีจึงเสร็จถ้าคนช่วยเท่าเดิม
func time_left(site: Building) -> float:
	return site.labor_left / _speed(site)


func _speed(site: Building) -> float:
	return 1.0 + HELP * mini(crew.helpers_of(site), MOST_HELPERS)


func tick(delta: float) -> void:
	var done: Array[Building] = []
	for site in _sim.town.sites():
		if site.type in BuildingTypes.PLOTS and not site.awaits_ground:
			site.labor_left -= delta * _speed(site)
			if site.is_done():
				done.append(site)
	for site in done:
		_sim.town.finish(site)
		finished.emit(site)
	_until_rent -= delta
	if _until_rent <= 0.0:
		_until_rent += RENT_SECONDS
		if tenants() > 0:
			treasury.earn(tenants() * RENT)
	days.tick(delta)
	market.tick(delta)
	shops.close_lost_shops()
	crew.tick(delta)


func to_data() -> Dictionary:
	return {"until_rent": _until_rent, "days": days.to_data(), "cheques": cheques.to_data(), "orders": orders.to_data(), "shops": shops.to_data(), "urgent": urgent.cells}


func load_data(data: Dictionary) -> void:
	_until_rent = data.until_rent
	days.load_data(data.get("days", {}))
	cheques.load_data(data.get("cheques", {}))
	orders.load_data(data.get("orders", {}))
	shops.load_data(data.get("shops", {}))
	urgent.cells.assign(data.get("urgent", {}))
