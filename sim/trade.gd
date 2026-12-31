class_name Trade
extends RefCounted
## เหรียญของเมือง และพ่อค้าที่เดินเข้าเมืองพร้อมเกวียน อยู่ซื้อขายไม่กี่ชั่วโมงแล้วกลับ

signal changed
signal arrived(place: Region.Place)
signal left(place: Region.Place)
signal dealt(is_sale: bool, kind: Goods.Kind, amount: int, coins: int)

enum State { AWAY, COMING, STAYING, LEAVING }
enum DealError { OK, SOLD_OUT, NO_GOODS, NO_COINS, NO_SPACE }

## ซื้อขายครั้งละเท่านี้
const LOT := 10
## เหรียญต่อหนึ่งครั้ง
const PRICES: Dictionary[int, int] = {
	Goods.Kind.WOOD: 8, Goods.Kind.STONE: 10, Goods.Kind.CROPS: 8, Goods.Kind.MEAT: 10,
	Goods.Kind.BREAD: 12, Goods.Kind.WOOL: 14, Goods.Kind.CLOTH: 50, Goods.Kind.ALE: 16,
	Goods.Kind.ORE: 18, Goods.Kind.TOOLS: 75, Goods.Kind.FISH: 10, Goods.Kind.FRUIT: 11,
	Goods.Kind.PELT: 45,
}
## พ่อค้าขายแพงกว่าราคากลาง
const MARKUP := 1.6
## ของที่ฝากสั่งแพงขึ้นอีกนิด
const ORDER_FEE := 1.1
## ราคาของแต่ละคนต่างจากราคากลางได้เท่านี้
const SWING := 0.25
const WISHES := 3
const LOTS := Vector2i(2, 5)
const FIRST_DAY := 2
const HOURS := Vector2(8.0, 13.0)
## มาอีกหลังจากนี้กี่วัน
const GAP := Vector2i(1, 2)
const STAY_SECONDS := 170.0
const FRIENDSHIP_PER_DEAL := 0.02
const AUTO_TICKS := 40
## ขายเองจนเหลือเท่านี้ของเป้าคลัง
const KEEP := 0.5


class Merchant extends Traveler:
	func speed() -> float:
		return 1.7


var coins := 0
## เหรียญตอนเริ่มวัน ใช้บอกว่าวันนี้เงินเพิ่มหรือลด
var coins_at_dawn := 0
var state := State.AWAY
var place := Region.Place.SALT_BAY
var merchant := Merchant.new()
## วินาทีที่จะอยู่ต่อ
var time_left := 0.0
var attention: Attention
## สิ่งที่พ่อค้าคนนี้ซื้อและขาย: kind is_sale (เมืองเราเป็นฝ่ายขาย) lots price
var deals: Array[Dictionary] = []
## ขายของที่มีเกินครึ่งของเป้าคลังให้เอง
var auto_sell := false
var next_tick := 0
## รอหัวหน้าหมู่บ้านมาคุยก่อน ยังไม่นับเวลา (Counsel)
var is_held := false
## ของที่ฝากพ่อค้าคนต่อไปหามาขาย -1 ถ้าไม่มี
var ordered := -1
var market: Market
var _entrance := Vector2i.ZERO
var _region: Region
var _town: Town
var _pathfinder: Pathfinder
var _rng: RandomNumberGenerator


func _init(town: Town, pathfinder: Pathfinder, rng: RandomNumberGenerator, region: Region) -> void:
	_town = town
	_pathfinder = pathfinder
	_rng = rng
	_region = region
	next_tick = Raids.tick_of(FIRST_DAY, HOURS.x + 1.0)


## เหรียญที่ได้หรือเสียจากเรื่องอื่น
func earn(amount: int) -> void:
	coins = maxi(coins + amount, 0)
	changed.emit()


func start_day() -> void:
	coins_at_dawn = coins


## is_calm เป็น false ตอนมีภัย พ่อค้ารอให้สงบก่อนจึงเข้าเมือง
func tick(now: int, delta: float, is_calm: bool) -> void:
	merchant.previous_position = merchant.position
	match state:
		State.AWAY:
			if now >= next_tick and is_calm:
				if not come(_pick_place()):
					next_tick = now + roundi(60.0 / Simulation.STEP)
		State.COMING:
			merchant.walk(delta, _pathfinder)
			if not merchant.is_walking():
				state = State.STAYING
				time_left = STAY_SECONDS
				arrived.emit(place)
				changed.emit()
		State.STAYING:
			if not is_held:
				time_left -= delta * (attention.pace(Attention.Topic.TRADE) if attention else 1.0)
			if auto_sell and now % AUTO_TICKS == 0:
				_sell_spare()
			if time_left <= 0.0:
				_go()
		State.LEAVING:
			merchant.walk(delta, _pathfinder)
			if not merchant.is_walking():
				state = State.AWAY
				next_tick = Raids.tick_of(Simulation.day_at(now) + _rng.randi_range(GAP.x, GAP.y), _rng.randf_range(HOURS.x, HOURS.y))
				changed.emit()


## เรียกพ่อค้าจากเมืองนั้นมาทันที คืน false ถ้าไม่มีทางเข้าเมือง
func come(from: Region.Place) -> bool:
	var spots := _town.hall_cells().filter(func(cell: Vector2i) -> bool: return _pathfinder.is_walkable(cell) and not _pathfinder.is_cut_off(cell))
	if spots.is_empty():
		return false
	var entrances := _town.world.edge_cells().filter(func(cell: Vector2i) -> bool: return _pathfinder.is_reachable(spots[0], cell))
	if entrances.is_empty():
		return false
	place = from
	_entrance = entrances[_rng.randi_range(0, entrances.size() - 1)]
	var spot: Vector2i = spots[0]
	for cell: Vector2i in spots:
		if cell.distance_squared_to(_entrance) < spot.distance_squared_to(_entrance) and _pathfinder.is_reachable(cell, _entrance):
			spot = cell
	merchant.position = Vector2(_entrance)
	merchant.previous_position = merchant.position
	merchant.walk_to(spot, _pathfinder)
	state = State.COMING
	_fill_cart()
	changed.emit()
	return true


func check_deal(index: int) -> DealError:
	var deal := deals[index]
	if deal.lots <= 0:
		return DealError.SOLD_OUT
	if deal.is_sale:
		return DealError.OK if _town.stock.amount(deal.kind) >= LOT else DealError.NO_GOODS
	if coins < deal.price:
		return DealError.NO_COINS
	return DealError.OK if _town.stock.free_space(deal.kind) >= LOT else DealError.NO_SPACE


## ซื้อหรือขายหนึ่งครั้ง คืน false ถ้าทำไม่ได้
func deal_with(index: int) -> bool:
	if state != State.STAYING or check_deal(index) != DealError.OK:
		return false
	var deal := deals[index]
	if deal.is_sale:
		_town.stock.spend({deal.kind: LOT})
		coins += deal.price
		if market != null:
			market.record_outflow(deal.kind, LOT)
	else:
		coins -= deal.price
		_town.stock.add(deal.kind, LOT)
		if market != null:
			market.record_delivery(null, deal.kind, LOT)
	deal.lots -= 1
	_region.befriend(place, FRIENDSHIP_PER_DEAL)
	dealt.emit(deal.is_sale, deal.kind, LOT, deal.price)
	changed.emit()
	return true


## ไม่ซื้อขายแล้ว พ่อค้าเก็บของกลับ
func send_home() -> void:
	if state == State.STAYING:
		_go()


func map_changed() -> void:
	if state != State.AWAY:
		merchant.map_changed(_pathfinder)


func to_data() -> Dictionary:
	return {"coins": coins, "coins_at_dawn": coins_at_dawn, "state": state, "place": place, "time_left": time_left, "deals": deals.duplicate(true),
		"auto_sell": auto_sell, "ordered": ordered, "next_tick": next_tick, "entrance": _entrance,
		"position": merchant.position, "path": merchant.path.duplicate()}


## ไฟล์ที่บันทึกก่อนมีพ่อค้า จะเจอคนแรกในวันถัดไป
func load_data(data: Dictionary, now: int) -> void:
	if data.is_empty():
		next_tick = maxi(next_tick, Raids.tick_of(Simulation.day_at(now) + 1, HOURS.x + 1.0))
		return
	coins = data.coins
	coins_at_dawn = data.get("coins_at_dawn", coins)
	state = data.state
	place = data.place
	time_left = data.time_left
	deals.assign(data.deals.duplicate(true))
	auto_sell = data.auto_sell
	ordered = data.get("ordered", -1)
	next_tick = data.next_tick
	_entrance = data.entrance
	merchant.position = data.position
	merchant.previous_position = data.position
	merchant.path.assign(data.path)


func _go() -> void:
	state = State.LEAVING
	merchant.walk_to(_entrance, _pathfinder)
	left.emit(place)
	changed.emit()


## เมืองที่มีไมตรีกับเรามาบ่อยกว่า
func _pick_place() -> Region.Place:
	var total := 0.0
	for friendship in _region.friendship:
		total += 0.5 + friendship
	var roll := _rng.randf() * total
	for i in _region.friendship.size():
		roll -= 0.5 + _region.friendship[i]
		if roll <= 0.0:
			return i as Region.Place
	return Region.Place.GRAIN_PLAIN


func _fill_cart() -> void:
	deals.clear()
	var wants: Array = Region.WANTS[place].filter(func(k: Goods.Kind) -> bool:
		return k < Goods.Kind.FISH or _town.can_get(k) or k == Goods.Kind.PELT and _town.stock.amount(k) >= LOT)
	while wants.size() > WISHES:
		wants.remove_at(_rng.randi_range(0, wants.size() - 1))
	for kind: Goods.Kind in wants:
		_add_deal(kind, true, 1.0 + Region.FRIENDLY_PRICE * _region.friendship[place])
	var offers: Array = Region.OFFERS[place].filter(func(k: Goods.Kind) -> bool:
		return k < Goods.Kind.FISH or _town.can_get(k) or _town.era >= 1)
	for kind: Goods.Kind in offers:
		_add_deal(kind, false, MARKUP * (1.0 - Region.FRIENDLY_PRICE * _region.friendship[place]))
	if ordered != -1:
		if ordered not in offers:
			_add_deal(ordered as Goods.Kind, false, MARKUP * ORDER_FEE)
		ordered = -1


func _add_deal(kind: Goods.Kind, is_sale: bool, factor: float) -> void:
	var base: float = float(market.lot_price(kind)) if market != null else float(PRICES[kind])
	deals.append({"kind": kind, "is_sale": is_sale, "lots": _rng.randi_range(LOTS.x, LOTS.y),
		"price": maxi(1, roundi(base * factor * _rng.randf_range(1.0 - SWING, 1.0 + SWING)))})


func _sell_spare() -> void:
	for i in deals.size():
		if deals[i].is_sale and _town.stock.amount(deals[i].kind) - LOT >= _town.stock.stop_amount(deals[i].kind) * KEEP and deal_with(i):
			return
