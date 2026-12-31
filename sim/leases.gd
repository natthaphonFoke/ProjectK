class_name Leases
extends RefCounted
## ย่านบ้านที่ระบายคือที่ดินให้เช่า คนที่ยังไม่มีบ้านมาเช่าแปลงและกางเต็นท์เอง จ่ายค่าเช่าทุกเย็น
## พอทั้งบ้านเก็บเงินได้พอก็ซื้อไม้กับหินจากคลังมาสร้างบ้าน ระบายเพลินแค่ไหนจึงไม่มีบ้านร้าง

## มีคนมาเช่าแปลง
signal pitched(home: Building, by: Villager)
## ครอบครัวซื้อของสร้างบ้านแทนเต็นท์
signal bought(home: Building, by: Villager, coins: int)

## ดูว่ามีใครอยากเช่าที่ทุกกี่ tick
const CHECK_TICKS := 30
## ค่าข้าวต่อมื้อ
const MEAL_PRICE := 0.3
## คนที่วันนั้นหาของมาขายไม่ได้เลยไปกวาดถนนและซ่อมรั้วให้เมือง ได้เท่านี้ ถ้าเมืองมีเงินเกิน SAFE
const ODD_JOB := 2
const SAFE := 60
## ค่าเช่าต่อช่องต่อวัน เต็นท์และบ้านแต่ละขั้น
const TENT_RENT := 0.12
const RENT: Array[float] = [0.25, 0.45, 0.7]
## เมืองขายของให้คนสร้างบ้านถูกกว่าราคากลาง
const MATERIAL_PRICE := 0.5
## เงินที่แต่ละคนเก็บไว้กินข้าว ไม่เอามาจ่ายค่าบ้าน
const KEEP := 0
## ค่ายวันแรกกางทีละแถวขนาดเท่านี้
const CAMP := Vector2i(4, 2)
## ทุกเย็นคนในเต็นท์หยอดเงินที่เหลือส่วนนี้เข้ากระปุกค่าบ้าน เงินจึงไม่หมดไปกับค่าข้าว
const SAVE := 0.6

var enabled := false:
	set(value):
		enabled = value
		_town.quarter.is_leased = value
		_sim.wages.meal_price = MEAL_PRICE if value else Wages.MEAL_PRICE
## ค่าเช่าและค่าของที่เก็บได้ตั้งแต่บัญชีเย็นก่อน
var rent := 0
var sales := 0
var _town: Town
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	_town = sim.town
	_town.quarter.pays = _pay_for


## คนที่อยู่ในบ้านหลังนี้
func family_of(home: Building) -> Array[Villager]:
	var found: Array[Villager] = []
	for villager in _sim.residents():
		if villager.home == home.id:
			found.append(villager)
	return found


static func savings_of(family: Array[Villager]) -> int:
	return family.reduce(func(sum: int, who: Villager) -> int: return sum + maxi(who.purse - KEEP, 0), 0)


static func rent_of(home: Building) -> int:
	if not home.in_quarter:
		return 0
	return rent_of_tent(home.area()) if home.is_tent else maxi(roundi(home.area() * RENT[home.tier]), 1)


static func rent_of_tent(area: int) -> int:
	return maxi(roundi(area * TENT_RENT), 1)


## ราคาของที่ครอบครัวจ่ายให้เมือง
static func price_of(goods: Dictionary[int, int]) -> int:
	var total := 0.0
	for kind: int in goods:
		total += Market.base_unit_price(kind) * goods[kind] * MATERIAL_PRICE
	return ceili(total)


## ที่ว่างที่คนมากางเต็นท์เพิ่มได้ ใช้บอกว่ามีที่ให้คนย้ายเข้าไหม
func room() -> int:
	return _town.quarter.vacant().reduce(func(sum: int, lot: HomePlan.Lot) -> int: return sum + Housing.tent_places(lot.area()), 0) if enabled else 0


## วันแรกทุกคนนอนเต็นท์ข้างศาลากลาง บ้านถาวรต้องเก็บเงินสร้างเอง
func start_camp() -> void:
	var hall: Building = null
	for building: Building in _town.buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			hall = building
	if hall == null:
		return
	var around := hall.footprint().grow(1)
	var spots: Array[Rect2i] = []
	for x in range(-CAMP.x, around.size.x + 1):
		for side: Rect2i in [Rect2i(around.position + Vector2i(x, -CAMP.y), CAMP), Rect2i(around.position + Vector2i(x, around.size.y), CAMP),
				Rect2i(around.position + Vector2i(-CAMP.y, x), Vector2i(CAMP.y, CAMP.x)), Rect2i(around.position + Vector2i(around.size.x, x), Vector2i(CAMP.y, CAMP.x))]:
			spots.append(side)
	# ด้านหน้าศาลาเก็บไว้เป็นลาน เลือกที่โล่งที่สุดก่อน
	var open_of := func(spot: Rect2i) -> int: return Town.cells_in(spot).filter(func(cell: Vector2i) -> bool:
		return _town.check_cell(cell) == Town.BuildError.OK).size() - 6 * int(spot.intersects(Rect2i(around.position + Vector2i(0, around.size.y), Vector2i(around.size.x, 3))))
	var scores: Dictionary[Rect2i, int] = {}
	for spot in spots:
		scores[spot] = open_of.call(spot)
	spots.sort_custom(func(a: Rect2i, b: Rect2i) -> bool: return scores[a] > scores[b] if scores[a] != scores[b] else a.position < b.position)
	for spot in spots:
		if _homeless() == null:
			return
		if _town.quarter.vacant().is_empty():
			_town.paint_homes(Town.cells_in(spot).filter(func(cell: Vector2i) -> bool: return _town.check_cell(cell) == Town.BuildError.OK))
			# เต็นท์เดิมเปลี่ยนตามผังที่กว้างขึ้นก่อน
			_town.grow_homes()
			Housing.settle(_town, _sim.residents())
		while settle_in():
			Housing.settle(_town, _sim.residents())


func tick(ticks: int) -> void:
	if enabled and ticks % CHECK_TICKS == 0:
		settle_in()


## คนที่ยังพักศาลากลางเช่าแปลงและกางเต็นท์ทีละหลัง คืนเต็นท์ที่เพิ่งกาง หรือ null
func settle_in() -> Building:
	var who := _homeless()
	if who == null:
		return null
	var lots := _town.quarter.vacant()
	if lots.is_empty():
		return null
	# แปลงที่ติดถนนก่อน ทุกแปลงเรียงจากใกล้ศาลากลางแล้ว
	var best := lots[0]
	for lot in lots:
		if lot.edges().any(func(edge: Array[Vector2i]) -> bool: return edge.any(_town.has_road)):
			best = lot
			break
	var home := _town.pitch_tent(best)
	pitched.emit(home, who)
	return home


func _homeless() -> Villager:
	for villager in _sim.residents():
		var home: Building = _town.buildings.get(villager.home)
		if home == null or home.type != BuildingTypes.COTTAGE:
			return villager
	return null


## เรียกก่อนจ่ายค่าจ้าง คืนเหรียญที่จ่ายไป
func pay_odd_jobs() -> int:
	if not enabled:
		return 0
	var paid := 0
	for villager in _sim.villagers:
		if villager.labor <= 0.0 and villager.sold <= 0.0 and not Heroes.is_hero(villager) and _sim.trade.coins - paid - ODD_JOB >= SAFE:
			villager.purse += ODD_JOB
			paid += ODD_JOB
	_sim.trade.earn(-paid)
	return paid


## ทุกเย็นหลังจ่ายค่าจ้าง: เก็บค่าเช่า รื้อเต็นท์ที่ไม่มีคน แล้วครอบครัวที่เงินพอสร้างบ้าน
func end_day() -> void:
	if not enabled:
		return
	var families: Dictionary[int, Array] = {}
	for villager in _sim.residents():
		families.get_or_add(villager.home, []).append(villager)
	var empty: Array[Building] = []
	for home: Building in _town.buildings.values():
		if not home.in_quarter:
			continue
		if not families.has(home.id):
			if home.is_tent:
				empty.append(home)
			continue
		rent += _collect(families[home.id], rent_of(home), KEEP)
		if home.is_tent:
			_put_by(home, families[home.id])
	if not empty.is_empty():
		_town.strike_tents(empty)
	build_homes()
	_sim.wages.book["rent"] = rent
	_sim.wages.book["materials"] = sales
	rent = 0
	sales = 0


## เต็นท์ที่ครอบครัวมีเงินพอและคลังมีของพอเปลี่ยนเป็นบ้าน คืนจำนวนหลัง
func build_homes() -> int:
	# อยู่ค่ายเก็บเงินไว้ก่อน เป็นหมู่บ้านแล้วค่อยสร้างบ้านไม้
	if _town.is_camp:
		return 0
	var made := 0
	var sites := _town.sites().filter(func(site: Building) -> bool: return site.in_quarter).size()
	for home: Building in _town.buildings.values():
		if not home.is_tent or not home.connected or sites + made >= Quarter.MAX_SITES:
			continue
		var family := family_of(home)
		var cost := _town.quarter.worth_as_house(home)
		var price := price_of(cost)
		if family.is_empty() or home.fund < price or not _take_goods(cost, 1):
			continue
		sales += price
		_sim.trade.earn(price)
		# เงินทอนกลับไปหาคนที่จนที่สุด
		var poorest := family[0]
		for who in family:
			if who.purse < poorest.purse:
				poorest = who
		poorest.purse += home.fund - price
		home.fund = 0
		_town.build_over_tent(home)
		made += 1
		var by := family[0]
		for who in family:
			_sim.memories.record(who, Memories.Kind.SAVED_UP)
			if who.practice.size() > by.practice.size():
				by = who
		bought.emit(home, by, price)
	return made


## ครอบครัวจ่ายเหรียญให้เมืองแลกกับของในคลัง ไม่แตะของที่ผู้เล่นจองไว้
func buy(family: Array[Villager], goods: Dictionary[int, int], spare := 1) -> bool:
	var price := price_of(goods)
	if family.is_empty() or savings_of(family) < price:
		return false
	if not _take_goods(goods, spare):
		return false
	sales += _collect(family, price, KEEP)
	return true


func _take_goods(goods: Dictionary[int, int], spare: int) -> bool:
	for kind in goods:
		if _town.stock.amount(kind) < goods[kind] * spare + _town.quarter.reserve.get(kind, 0):
			_town.stock.request(kind)
			return false
	return _town.stock.spend(goods)


## หยอดกระปุกค่าบ้านเท่าที่ยังขาด
func _put_by(home: Building, family: Array) -> void:
	var left := price_of(_town.quarter.worth_as_house(home)) - home.fund
	for who: Villager in family:
		var part := clampi(ceili((who.purse - KEEP) * SAVE), 0, maxi(left, 0))
		who.purse -= part
		home.fund += part
		left -= part


## บ้านที่ผังเปลี่ยนต่อเติมด้วยเงินของคนในบ้านนั้น
func _pay_for(homes: Array[Building], goods: Dictionary[int, int]) -> bool:
	var family: Array[Villager] = []
	for home in homes:
		family.append_array(family_of(home))
	return buy(family, goods)


## คนที่มีมากจ่ายก่อน คืนเหรียญที่เก็บได้จริง
func _collect(family: Array, amount: int, keep: int) -> int:
	var people := family.duplicate()
	people.sort_custom(func(a: Villager, b: Villager) -> bool: return a.purse > b.purse if a.purse != b.purse else a.id < b.id)
	var left := amount
	for who: Villager in people:
		var part := clampi(who.purse - keep, 0, left)
		who.purse -= part
		left -= part
	_sim.trade.earn(amount - left)
	return amount - left


func to_data() -> Dictionary:
	return {"enabled": enabled, "rent": rent, "sales": sales}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	rent = data.get("rent", 0)
	sales = data.get("sales", 0)
