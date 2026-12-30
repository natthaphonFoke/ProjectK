class_name Wages
extends RefCounted
## เงินของชาวบ้าน: ทุกเย็นเมืองจ่ายค่าจ้างตามงานที่ทำ หักภาษี แล้วทุกคนจ่ายค่าข้าว คนไม่ทำงานไม่ได้เงิน
## เงินที่เก็บได้เอาไปนั่งโรงเตี๊ยมและแต่งบ้านเอง จึงวนกลับเข้าเมือง

signal paid(book: Dictionary)
## บ้านที่คนในบ้านเก็บเงินยกระดับเอง
signal home_improved(home: Building, by: Villager)
signal changed

enum Level { LOW, FAIR, HIGH }

const WAGE_NAMES: Array[String] = ["ค่าจ้างต่ำ", "ค่าจ้างพอดี", "ค่าจ้างสูง"]
const TAX_NAMES: Array[String] = ["ภาษีต่ำ", "ภาษีพอดี", "ภาษีสูง"]
## เหรียญต่องานหนึ่งรอบ
const RATE: Array[float] = [0.5, 0.8, 1.2]
const TAX: Array[float] = [0.1, 0.25, 0.45]
## ยิ่งเก่งยิ่งได้มากขึ้นต่อระดับทักษะ
const SKILL_PAY := 0.08
## ฮีโร่ได้เท่ากับทำงานเท่านี้รอบต่อวัน
const HERO_LABOR := 6.0
## คนที่มีงานประจำและมาทำงานได้ค่าแรงรายวันเท่ากับงานเท่านี้รอบ แม้วันนั้นของเต็มคลังจนงานน้อย
const DAY_LABOR := 2.0
const MEAL_PRICE := 0.7
const DRINK_PRICE := 2
## ค่าจ้างมีผลต่อแรงใจทำงานและความสุข ภาษีมีผลต่อความสุข
const DRIVE: Array[float] = [-0.12, 0.0, 0.12]
const WAGE_JOY: Array[float] = [-0.05, 0.0, 0.05]
const TAX_JOY: Array[float] = [0.04, 0.0, -0.07]
## เงินของเมืองตอนก่อตั้ง
const START_COINS := 120
## มีเงินเกินนี้แล้วซื้อของดีจากคลังไปใช้ ราคาแพงกว่าพ่อค้าให้เท่านี้
const COMFORTABLE := 10
const SHOP_PRICE := 1.5
const TREATS: Array[Goods.Kind] = [Goods.Kind.CLOTH, Goods.Kind.ALE, Goods.Kind.BREAD]
## คนในบ้านต้องมีเงินรวมกันเท่านี้เท่าของภาษีบ้านขั้นถัดไป จึงแต่งบ้านเอง และคลังต้องมีของเหลือ
const HOME_PRICE := 5
const SPARE := 2

var wage := Level.FAIR
var tax := Level.FAIR
## สมุดบัญชีของเย็นล่าสุด: day wages tax meals goods drinks homes workers idle unpaid
var book: Dictionary = {}
var market: Market
var shops: Shops
var discipline: Discipline
var fitness: Fitness
## เมืองที่ให้เช่าที่ขายข้าวถูกลง คนจึงมีเงินเก็บสร้างบ้าน (Leases)
var meal_price := MEAL_PRICE
var _drinks := 0
var _town: Town
var _trade: Trade
var _villagers: Array[Villager]
var _memories: Memories


func _init(town: Town, trade: Trade, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_trade = trade
	_villagers = villagers
	_memories = memories


func set_wage(level: Level) -> void:
	wage = level
	changed.emit()


func set_tax(level: Level) -> void:
	tax = level
	changed.emit()


## ค่าจ้างของงานที่ทำวันนี้ก่อนหักภาษี (รวมตัวคูณดีมานด์-ซัพพลายของตลาดแรงงานในอาชีพนั้น)
func due_of(villager: Villager) -> float:
	# ค่าแรงรายวันมีไว้ช่วยคนที่วันนี้ไม่มีของให้ขาย
	var labor := HERO_LABOR if Heroes.is_hero(villager) else villager.labor + (DAY_LABOR if villager.trade != -1 and villager.labor > 0.0 and villager.sold == 0.0 else 0.0)
	labor = maxf(labor - villager.sold, 0.0)
	var skill := villager.best_skill()
	var market_mult := market.job_wage_multiplier(villager.trade as Goods.Kind) if market != null and villager.trade != -1 and not Heroes.is_hero(villager) else 1.0
	return (shops.due_of(villager) if shops != null else 0.0) + labor * RATE[wage] * market_mult * (1.0 + SKILL_PAY * (villager.skill_level(skill as Skills.Kind) if skill != -1 else 0))


## เรียกทุกเย็น homes คือภาษีจากบ้านหลังงามที่เพิ่งเก็บได้
func pay_day(day: int, homes: int) -> void:
	var due: Dictionary[int, int] = {}
	var total := 0
	var taxed := 0
	for villager in _villagers:
		var gross := roundi(due_of(villager))
		var cut := roundi(gross * TAX[tax])
		due[villager.id] = gross - cut
		total += gross - cut
		taxed += cut
	var share := minf(1.0, _trade.coins / float(total)) if total > 0 else 1.0
	var given := 0
	var meals := 0
	var unpaid := 0
	var workers := 0
	for villager in _villagers:
		var net := due[villager.id]
		var got := floori(net * share)
		villager.purse += got
		given += got
		workers += int(net > 0 or villager.sold > 0.0)
		if net > 0 and got * 2 < net:
			unpaid += 1
			villager.unpaid += 1
			_memories.record(villager, Memories.Kind.UNPAID)
		else:
			villager.unpaid = 0
		# เปิดวินัยงานแล้วจ่ายไปทุกมื้อที่กิน
		var bill := 0 if discipline and discipline.enabled else mini(roundi(villager.meals * meal_price), villager.purse)
		villager.purse -= bill
		meals += bill
	_trade.earn(meals - given)
	var bought := _go_shopping()
	var purchases := market.daily_purchases if market != null else 0
	book = {"day": day, "wages": given + roundi(taxed * share), "tax": roundi(taxed * share), "meals": meals, "goods": bought, "drinks": _drinks, "homes": homes,
		"purchases": purchases, "workers": workers, "idle": _villagers.size() - workers, "unpaid": unpaid, "shops": shops.end_day() if shops != null else 0}
	if discipline and discipline.enabled:
		var eaten := discipline.end_day()
		book.meals = eaten.coins
		book["soup"] = eaten.eaters
	_drinks = 0
	paid.emit(book)


## คนมีเงินเหลือซื้อผ้า เอล หรือขนมปังจากคลัง คนที่กำลังเก็บเงินแต่งบ้านยังไม่ซื้อ คืนเหรียญที่เมืองได้
func _go_shopping() -> int:
	var total := 0
	for villager in _villagers:
		var home: Building = _town.buildings.get(villager.home)
		var is_saving := villager.dream == Minds.Dream.RICH and home and home.type == BuildingTypes.COTTAGE and home.tier < BuildingTypes.MAX_TIER
		if villager.purse < COMFORTABLE * (3 if is_saving else 1) or (fitness and fitness.is_saving(villager)):
			continue
		for kind in TREATS:
			var price := market.retail_unit_price(kind) if market != null else price_of(kind)
			if villager.purse - price < COMFORTABLE / 2 or _town.stock.amount(kind) <= _town.stock.low_target(kind) / 2:
				continue
			_town.stock.spend({kind: 1})
			if market != null:
				market.record_outflow(kind, 1)
			villager.purse -= price
			total += price
			_memories.record(villager, Memories.Kind.BOUGHT, Goods.NAMES[kind])
			break
	_trade.earn(total)
	return total


static func price_of(kind: Goods.Kind) -> int:
	return ceili(Trade.PRICES[kind] / float(Trade.LOT) * SHOP_PRICE)


## ล้างยอดของวัน เรียกหลังทุกระบบอ่านแล้ว
func start_day() -> void:
	for villager in _villagers:
		villager.labor = 0.0
		villager.sold = 0.0
		villager.served = 0.0
		villager.idle = 0.0
		villager.meals = 0


## จ่ายค่าเครื่องดื่มถ้ามีเงิน
func buy_drink(villager: Villager) -> void:
	# เก็บเงินซื้อเกราะอยู่ นั่งคุยเฉยๆ
	if fitness and fitness.is_saving(villager):
		return
	var price := mini(DRINK_PRICE, villager.purse)
	if price > 0:
		villager.purse -= price
		_drinks += price
		_trade.earn(price)


## เงินที่คนในบ้านต้องมีเพื่อแต่งบ้านเอง
static func price_of_better_home(home: Building) -> int:
	return Taxes.coins_of(home, home.tier + 1) * HOME_PRICE if home.tier < BuildingTypes.MAX_TIER else 0


## ครอบครัวที่เก็บเงินครบแต่งบ้านเอง วันละหลัง เมื่อของในคลังเหลือพอ
func improve_a_home() -> void:
	var families: Dictionary[int, Array] = {}
	for villager in _villagers:
		families.get_or_add(villager.home, []).append(villager)
	for id in families:
		var home: Building = _town.buildings.get(id)
		if home == null or home.type != BuildingTypes.COTTAGE or not home.is_done() or _town.check_upgrade(home.origin) != Town.UpgradeError.OK \
				or _town.home_to_upgrade(home.origin) != home:
			continue
		var price := price_of_better_home(home)
		var savings := 0
		for villager: Villager in families[id]:
			savings += _home_money(villager)
		var cost := _town.upgrade_cost_of(home)
		if price <= 0 or savings < price or cost.keys().any(func(kind: int) -> bool: return _town.stock.amount(kind) < cost[kind] * SPARE):
			continue
		var by: Villager = families[id][0]
		for villager: Villager in families[id]:
			if villager.purse > by.purse:
				by = villager
		if _town.upgrade(home.origin) == null:
			continue
		var left := price
		for villager: Villager in families[id]:
			var part := mini(ceili(price * _home_money(villager) / float(savings)), mini(_home_money(villager), left))
			villager.purse -= part
			left -= part
			_memories.record(villager, Memories.Kind.SAVED_UP)
		_trade.earn(price - left)
		home_improved.emit(home, by)
		return


## เงินที่คนนี้ช่วยแต่งบ้านได้
func _home_money(villager: Villager) -> int:
	return villager.purse - (fitness.gear_fund(villager) if fitness else 0)


## ความรู้สึกต่อค่าจ้างและภาษี ใช้ใน Memories
func feelings(villager: Villager) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if villager.trade != -1 and WAGE_JOY[wage] != 0.0:
		found.append({"text": "ค่าจ้างดี" if wage == Level.HIGH else "ค่าจ้างน้อย", "effect": WAGE_JOY[wage]})
	if TAX_JOY[tax] != 0.0:
		found.append({"text": "ภาษีแพง" if tax == Level.HIGH else "ภาษีเบา", "effect": TAX_JOY[tax]})
	if villager.post != &"":
		found.append({"text": "ผูกพันกับงานที่%s" % BuildingTypes.NAMES[villager.post], "effect": Shops.LOYAL_JOY})
	return found


func to_data() -> Dictionary:
	return {"wage": wage, "tax": tax, "book": book.duplicate(), "drinks": _drinks}


func load_data(data: Dictionary) -> void:
	wage = data.get("wage", Level.FAIR)
	tax = data.get("tax", Level.FAIR)
	book = data.get("book", {}).duplicate()
	_drinks = data.get("drinks", 0)
