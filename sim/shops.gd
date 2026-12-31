class_name Shops
extends RefCounted
## ร้านปลายน้ำของเมือง: เจ้าเมืองติดใบประกาศรับคน ชาวบ้านมาสมัครเองถ้าค่าจ้างถูกใจ คนในร้านเบิกของจากคลังมาทำขาย
## ชาวบ้านที่มีเงินเหลือและคนที่มากับพ่อค้าแวะซื้อ เงินเข้าเมือง

signal changed
signal hired(villager: Villager, type: StringName)
signal quit(villager: Villager, type: StringName)
## buyer เป็น null ถ้าเป็นนักเดินทาง
signal sold(type: StringName, buyer: Villager, coins: int)

const TYPES: Array[StringName] = [BuildingTypes.KITCHEN, BuildingTypes.CARVER, BuildingTypes.TAILOR, BuildingTypes.ARMORY, BuildingTypes.THEATER]
## งานบริการของเมือง ไม่มีของขาย เมืองจ่ายค่าจ้างให้มาประจำ
const SERVICES: Array[StringName] = [BuildingTypes.HERBALIST, BuildingTypes.BELL_HALL, BuildingTypes.GUARD_HALL, BuildingTypes.INFIRMARY, BuildingTypes.POTION_SHOP]
const DUTIES: Dictionary[StringName, String] = {
	BuildingTypes.HERBALIST: "ดูแลคนป่วยได้คนละ 2 คน และคิดค้นปรุงยา", BuildingTypes.BELL_HALL: "เฝ้าไฟและตีระฆังเรียกคน", BuildingTypes.GUARD_HALL: "เดินตรวจเมืองทุกคืน",
	BuildingTypes.INFIRMARY: "ทำแผลและคลายเหนื่อยได้คนละ 2 คน", BuildingTypes.POTION_SHOP: "เฝ้าร้านและขายยาที่ปรุงเสร็จแล้ว"}
## นิสัยที่อยากทำงานนี้
const DRAWN: Dictionary[StringName, Traits.Kind] = {
	BuildingTypes.HERBALIST: Traits.Kind.KIND, BuildingTypes.BELL_HALL: Traits.Kind.DILIGENT, BuildingTypes.GUARD_HALL: Traits.Kind.BRAVE,
	BuildingTypes.INFIRMARY: Traits.Kind.KIND, BuildingTypes.POTION_SHOP: Traits.Kind.SOCIABLE}
const DUTY_HOURS := Vector2(7.5, 18.5)
const GUARD_HOURS := Vector2(15.0, 21.0)
const TITLES: Dictionary[StringName, String] = {
	BuildingTypes.KITCHEN: "เชฟ", BuildingTypes.CARVER: "ช่างแกะสลัก", BuildingTypes.TAILOR: "ช่างเย็บเสื้อผ้า",
	BuildingTypes.ARMORY: "ช่างดาบและเกราะ", BuildingTypes.THEATER: "นักแสดง",
	BuildingTypes.HERBALIST: "หมอยา", BuildingTypes.BELL_HALL: "คนดับไฟ", BuildingTypes.GUARD_HALL: "ยามเมือง",
	BuildingTypes.INFIRMARY: "ผู้ดูแล", BuildingTypes.POTION_SHOP: "คนขายยา"}
const WARES: Dictionary[StringName, String] = {
	BuildingTypes.KITCHEN: "ขนมและของอร่อย", BuildingTypes.CARVER: "งานแกะสลัก", BuildingTypes.TAILOR: "เสื้อผ้าชุดใหม่",
	BuildingTypes.ARMORY: "ดาบและเกราะ", BuildingTypes.THEATER: "ตั๋วละคร"}
## ของที่เบิกจากคลัง ของที่ได้วางขาย และวินาทีที่คนไม่มีทักษะใช้
const RECIPES: Dictionary[StringName, Dictionary] = {
	BuildingTypes.KITCHEN: {"uses": Goods.Kind.CROPS, "amount": 3, "yield": 4, "time": 18.0},
	BuildingTypes.CARVER: {"uses": Goods.Kind.WOOD, "amount": 2, "yield": 2, "time": 24.0},
	BuildingTypes.TAILOR: {"uses": Goods.Kind.CLOTH, "amount": 1, "yield": 2, "time": 28.0},
	BuildingTypes.ARMORY: {"uses": Goods.Kind.TOOLS, "amount": 1, "yield": 2, "time": 32.0},
}
const PRICES: Dictionary[StringName, int] = {
	BuildingTypes.KITCHEN: 2, BuildingTypes.CARVER: 5, BuildingTypes.TAILOR: 8, BuildingTypes.ARMORY: 12, BuildingTypes.THEATER: 2}
## ซื้อแล้วกี่วันจึงอยากได้อีก
const AGAIN: Dictionary[StringName, float] = {
	BuildingTypes.KITCHEN: 0.7, BuildingTypes.CARVER: 4.0, BuildingTypes.TAILOR: 4.0, BuildingTypes.ARMORY: 6.0}
const MOST_PER_SHOP := 2
const SHELF := 8
const WORK_HOURS := Vector2(7.0, 17.5)
const SHOP_HOURS := Vector2(9.5, 20.5)
const SHOW_HOURS := Vector2(16.0, 21.5)
const SHOW_SECONDS := 45.0
const LOOK_SECONDS := 9.0
const CHANCE := 0.35
## เงินที่คนซื้อเหลือติดกระเป๋าไว้
const KEEP := 2
## ค่าจ้างต่อวันที่คนทั่วไปยอมมาทำ
const PAY := 3.0
const PAY_RANGE := Vector2i(1, 20)
const CHECK_TICKS := 200
const VISITOR_TICKS := 160
const VISITOR_PRICE := 1.3
## ได้ทำงานในร้านของเมืองแล้วผูกพันกับที่นี่
const LOYAL_JOY := 0.05
const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_SHOP, Villager.Task.SHOP, Villager.Task.PERFORM]

var enabled := false
## เงินที่ร้านทำได้ตั้งแต่เย็นที่แล้ว
var income := 0
## ใบประกาศ: จำนวนคนที่รับและค่าจ้างต่อวันของแต่ละร้าน
var _posts: Dictionary[StringName, int] = {}
var _offers: Dictionary[StringName, int] = {}
## ซื้ออะไรไปเมื่อไร: หมายเลขคน -> ชนิดร้าน -> tick
var _bought: Dictionary[int, Dictionary] = {}
## ร้านที่ติดใบประกาศให้แล้ว
var _known: Dictionary[int, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


static func title_of(villager: Villager) -> String:
	return TITLES.get(villager.post, "")


func wanted(type: StringName) -> int:
	return mini(_posts.get(type, 0), most(type))


func most(type: StringName) -> int:
	return _shops(type).size() * MOST_PER_SHOP


func set_wanted(type: StringName, count: int) -> void:
	if not _offers.has(type):
		_offers[type] = recommended(type)
	_posts[type] = clampi(count, 0, most(type))
	var staff := staff_of(type)
	while staff.size() > wanted(type):
		_let_go(staff.pop_back())
	changed.emit()


func offer(type: StringName) -> int:
	return _offers.get(type, recommended(type))


func set_offer(type: StringName, coins: int) -> void:
	_offers[type] = clampi(coins, PAY_RANGE.x, PAY_RANGE.y)
	changed.emit()


func staff_of(type: StringName) -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return who.post == type)


## ค่าจ้างที่ควรตั้ง ประกาศแล้วไม่มีคนมาให้เพิ่ม
func recommended(type: StringName) -> int:
	var short := wanted(type) - staff_of(type).size()
	return clampi(ceili(PAY * _level() * (1.0 + 0.2 * maxi(short, 0))), PAY_RANGE.x, PAY_RANGE.y)


func _level() -> float:
	return Wages.RATE[_sim.wages.wage] / Wages.RATE[Wages.Level.FAIR]


## ค่าจ้างต่ำสุดที่คนนี้ยอมมาทำ
func ask_of(villager: Villager, type: StringName) -> float:
	var ask := PAY * _level()
	if type in SERVICES:
		ask *= 0.7 if DRAWN[type] in villager.traits else 1.0
		if type not in [BuildingTypes.HERBALIST, BuildingTypes.INFIRMARY, BuildingTypes.POTION_SHOP] and Traits.Kind.TIMID in villager.traits:
			ask *= 2.0
	elif type == BuildingTypes.THEATER:
		ask *= 0.7 if Traits.Kind.SOCIABLE in villager.traits else 1.3 if Traits.Kind.LONER in villager.traits or Traits.Kind.TIMID in villager.traits else 1.0
	elif villager.gift == Skills.Kind.CRAFT:
		ask *= 0.7
	if villager.dream == Minds.Dream.MASTER and type != BuildingTypes.THEATER:
		ask *= 0.85
	elif villager.dream == Minds.Dream.HERO:
		ask *= 0.85 if type == BuildingTypes.ARMORY else 1.3
	if Traits.Kind.GREEDY in villager.traits:
		ask *= 1.25
	if villager.craze != -1:
		ask *= Obsession.LOVED_ASK if type in Obsession.SHOPS[villager.craze] else 1.3
	return ask


func price_of(type: StringName) -> int:
	var pull := clampf(_sim.market.price_multiplier(RECIPES[type].uses), 0.8, 1.5) if RECIPES.has(type) else 1.0
	return maxi(1, roundi(PRICES[type] * pull))


## เรียกทุก tick
func tick(now: int) -> void:
	if not enabled:
		return
	if now % CHECK_TICKS == 0:
		_check_staff()
	if now % VISITOR_TICKS == 0 and _sim.trade.state == Trade.State.STAYING:
		_sell_to_visitor()


## ร้านเปิดใหม่ติดใบประกาศให้หนึ่งใบ เจ้าเมืองปรับหรือปลดทีหลังได้
func _open_new_shops() -> void:
	for type in TYPES + SERVICES:
		for shop in _shops(type):
			if not _known.has(shop.id):
				_known[shop.id] = true
				set_wanted(type, wanted(type) + 1)


func _check_staff() -> void:
	_open_new_shops()
	for villager in _sim.villagers:
		if villager.post != &"" and (Heroes.is_hero(villager) or _shops(villager.post).is_empty()
				or offer(villager.post) < ask_of(villager, villager.post) * 0.7 or villager.unpaid >= 2):
			_let_go(villager)
	for type in TYPES + SERVICES:
		if staff_of(type).size() < wanted(type):
			var who := _applicant_for(type)
			if who:
				who.post = type
				who.post_days = 0
				who.trade = -1
				who.trade_days = 0
				hired.emit(who, type)
				changed.emit()


func _applicant_for(type: StringName) -> Villager:
	var best: Villager = null
	var lowest := INF
	for who in _sim.villagers:
		if who.post != &"" or Heroes.is_hero(who) or who.health < 0.5 or _sim.works.shop_of(who) != null:
			continue
		if who.trade != -1 and who.dream == Minds.Dream.MASTER and who.trade_days > 1:
			continue
		var ask := ask_of(who, type)
		# คนที่ฝีมือดีกว่าได้งานก่อน
		var rank := ask / (1.0 + 0.1 * who.skill_level(Skills.Kind.CRAFT))
		if ask <= offer(type) and rank < lowest:
			best = who
			lowest = rank
	return best


## เลิกทำงานร้าน เช่นเมื่อกลายเป็นฮีโร่
func release(villager: Villager) -> void:
	if villager.post != &"":
		_let_go(villager)


func _let_go(villager: Villager) -> void:
	var type := villager.post
	villager.post = &""
	villager.post_days = 0
	if villager.task == Villager.Task.PERFORM or villager.task in Crafts.TASKS:
		villager.drop_task()
	quit.emit(villager, type)
	changed.emit()


# ===== คนในร้าน

## คืน false ถ้าไม่มีอะไรให้ทำที่ร้านตอนนี้ ไปช่วยงานอื่นได้
func seek_work(villager: Villager, hour: float) -> bool:
	if not enabled or villager.post == &"":
		return false
	if villager.post == BuildingTypes.THEATER:
		return hour >= SHOW_HOURS.x and hour < SHOW_HOURS.y and _go(villager, BuildingTypes.THEATER, Villager.Task.PERFORM)
	if villager.post in SERVICES:
		var duty := GUARD_HOURS if villager.post == BuildingTypes.GUARD_HALL else DUTY_HOURS
		if villager.ill <= 0.0 and Potions.is_alchemist(villager) and hour >= duty.x and hour < duty.y and _sim.medicine.wants_delivery(villager) \
				and go_near(villager, BuildingTypes.INFIRMARY, Villager.Task.GO_TO_SHOP, LOOK_SECONDS):
			return true
		return villager.ill <= 0.0 and hour >= duty.x and hour < duty.y and _go(villager, villager.post, Villager.Task.PERFORM)
	if hour < WORK_HOURS.x or hour >= WORK_HOURS.y:
		return false
	var recipe := RECIPES[villager.post]
	if _sim.town.stock.amount(recipe.uses) < recipe.amount:
		return false
	for shop in _shops(villager.post):
		var makers := _sim.villagers.filter(func(other: Villager) -> bool: return other != villager and other.task in Crafts.TASKS and other.work_building == shop.id).size()
		if shop.ready + makers * recipe.yield >= SHELF or makers >= MOST_PER_SHOP:
			continue
		var spot := spot_at(shop, villager)
		if spot != Town.NOWHERE:
			return _sim.crafts.start(villager, shop, spot)
	return false


## ทำเสร็จหนึ่งรอบ ของขึ้นชั้น เรียกจาก Crafts
static func stock_shelf(villager: Villager, shop: Building) -> void:
	var extra := 2 if villager.is_master else 1 if villager.skill_level(Skills.Kind.CRAFT) >= 5 else 0
	shop.ready = minf(shop.ready + RECIPES[shop.type].yield + extra, SHELF)
	villager.served += 1.0


# ===== คนซื้อ

func seek(villager: Villager, hour: float) -> bool:
	if not enabled or hour < SHOP_HOURS.x or hour >= SHOP_HOURS.y or villager.purse <= KEEP or _luck(villager, 11) >= CHANCE:
		return false
	# เก็บเงินซื้อเกราะอยู่ ยังไม่แวะร้านอื่น
	var is_saving := _sim.fitness.is_saving(villager)
	# มีหนังขนเข้าคลังแล้วรีบไปตัดเสื้อก่อนหมด
	if not is_saving and _sim.fitness.wants_coat(villager) and villager.purse >= cost_for(villager, BuildingTypes.TAILOR) + KEEP \
			and _go(villager, BuildingTypes.TAILOR, Villager.Task.SHOP):
		return true
	for type: StringName in AGAIN:
		if is_saving and type != BuildingTypes.ARMORY:
			continue
		if likes(villager, type) and villager.purse >= cost_for(villager, type) + KEEP \
				and has_ware(type) and _go(villager, type, Villager.Task.SHOP):
			return true
	return false


## เงินครบแล้วไปซื้อเกราะเลย ไม่รอว่างจากงานอื่น เรียกจาก Fitness
func seek_gear(villager: Villager, hour: float) -> bool:
	return enabled and hour >= SHOP_HOURS.x and hour < SHOP_HOURS.y and _sim.fitness.wants_gear(villager) \
		and _sim.fitness.spare_of(villager) >= _sim.fitness.gear_price(villager) and _go(villager, BuildingTypes.ARMORY, Villager.Task.SHOP)


func has_ware(type: StringName) -> bool:
	return _shops(type).any(func(shop: Building) -> bool: return shop.ready >= 1.0)


## ราคาสำหรับคนนี้ เกราะขั้นสูงแพงกว่า
func cost_for(villager: Villager, type: StringName) -> int:
	if type == BuildingTypes.TAILOR and _sim.fitness.wants_coat(villager):
		return roundi(price_of(type) * Fitness.COAT_PRICE)
	return _sim.fitness.gear_price(villager) if type == BuildingTypes.ARMORY and _sim.fitness.wants_gear(villager) else price_of(type)


## อยากได้ของร้านนี้ไหม
func likes(villager: Villager, type: StringName) -> bool:
	var last: int = _bought.get(villager.id, {}).get(type, -1000000)
	if (_sim.ticks - last) * Simulation.STEP < AGAIN[type] * Simulation.DAY_SECONDS:
		return false
	match type:
		BuildingTypes.ARMORY:
			return Heroes.is_hero(villager) or villager.dream == Minds.Dream.HERO or Traits.Kind.BRAVE in villager.traits
		BuildingTypes.CARVER:
			var home: Building = _sim.town.buildings.get(villager.home)
			return home != null and home.type == BuildingTypes.COTTAGE and not home.is_tent
	return true


func _shops(type: StringName) -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if building.type == type and building.connected and building.is_open():
			found.append(building)
	return found


func _go(villager: Villager, type: StringName, task: Villager.Task) -> bool:
	for shop in _shops(type):
		if task == Villager.Task.SHOP and shop.ready < 1.0:
			continue
		var spot := spot_at(shop, villager)
		if spot == Town.NOWHERE:
			continue
		villager.task = Villager.Task.GO_TO_SHOP
		villager.work_building = shop.id
		villager.work_cell = spot
		villager.work_left = SHOW_SECONDS if task == Villager.Task.PERFORM else LOOK_SECONDS
		villager.rest_time = 0.0
		villager.walk_to(spot, _sim.pathfinder)
		return true
	return false


## เดินไปยืนข้างอาคารชนิดนี้ ใช้กับงานของระบบอื่น
func go_near(villager: Villager, type: StringName, task: Villager.Task, seconds: float) -> bool:
	if not _go(villager, type, Villager.Task.PERFORM):
		return false
	villager.task = task
	villager.work_left = seconds
	return true


func spot_at(shop: Building, villager: Villager) -> Vector2i:
	var best := Town.NOWHERE
	var nearest := INF
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _sim.villagers:
		if other != villager and other.work_building == shop.id and other.task != Villager.Task.NONE:
			taken[other.work_cell] = true
	for cell in Town.adjacent_cells(shop):
		var far := villager.position.distance_squared_to(cell)
		if _sim.potions.enabled and Potions.is_alchemist(villager) and shop.type == BuildingTypes.HERBALIST:
			# ตั้งหม้อยาหน้าบ้าน ไม่ใช่ที่ใกล้ตัว
			far = -(Vector2(cell) - shop.middle()).normalized().dot(Vector2.from_angle(PI / 2.0 - shop.yaw()))
		if far < nearest and not taken.has(cell) and _sim.pathfinder.is_reachable(villager.cell(), cell):
			nearest = far
			best = cell
	return best


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	var shop: Building = _sim.town.buildings.get(villager.work_building)
	if shop == null or villager.cell() != villager.work_cell:
		villager.drop_task()
		return
	if villager.task == Villager.Task.GO_TO_SHOP:
		villager.task = Villager.Task.SHOP if RECIPES.has(shop.type) or shop.type in Potions.COUNTERS and shop.type != villager.post else Villager.Task.PERFORM
		return
	villager.work_left -= delta
	if villager.work_left > 0.0:
		return
	if villager.task == Villager.Task.PERFORM:
		villager.served += 1.0
		villager.labor += Crafts.LABOR
		# คนเฝ้าโรงเตี๊ยมกะดึกไม่มีใบประกาศ ได้ค่าจ้างตามงานเหมือนงานอื่น
		villager.sold += Crafts.LABOR * float(villager.post != &"")
		if Potions.is_alchemist(villager) and shop.type == BuildingTypes.HERBALIST:
			_sim.potions.work(villager, SHOW_SECONDS)
		elif Potions.is_alchemist(villager) and shop.type == BuildingTypes.INFIRMARY:
			_sim.medicine.deliver()
	elif shop.type in Potions.COUNTERS:
		_sim.potions.sell(villager)
	else:
		_buy(villager, shop)
	villager.drop_task()


func _buy(villager: Villager, shop: Building) -> void:
	var price := cost_for(villager, shop.type)
	if shop.ready < 1.0 or villager.purse < price:
		return
	shop.ready -= 1.0
	villager.purse -= price
	(_bought.get_or_add(villager.id, {}) as Dictionary)[shop.type] = _sim.ticks
	take_coins(shop.type, villager, price)
	var is_coat := shop.type == BuildingTypes.TAILOR and _sim.fitness.wants_coat(villager)
	if not is_coat:
		_sim.memories.record(villager, Memories.Kind.BOUGHT, WARES[shop.type])
	match shop.type:
		BuildingTypes.TAILOR when is_coat:
			_sim.fitness.put_on_coat(villager)
		BuildingTypes.KITCHEN:
			villager.hunger = maxf(villager.hunger - 0.35, 0.0)
			var dish := _sim.fitness.dish_for(villager)
			if dish != -1:
				_sim.fitness.serve(villager, dish as Fitness.Stat)
		BuildingTypes.ARMORY:
			if _sim.fitness.wants_gear(villager):
				_sim.fitness.put_on(villager)
			elif Heroes.is_hero(villager):
				villager.valor += 3.0
			else:
				villager.spirit = minf(villager.spirit + 1.0, Heroes.MAX_SPIRIT)


func take_coins(type: StringName, buyer: Villager, coins: int) -> void:
	income += coins
	_sim.trade.earn(coins)
	sold.emit(type, buyer, coins)


## คนที่มากับพ่อค้าเดินดูร้าน จ่ายแพงกว่าคนในเมือง
func _sell_to_visitor() -> void:
	# ยาซื้อเพิ่มจากของอื่น ไม่แย่งลูกค้าของร้านที่ขายแพงกว่า
	if _sim.ticks / VISITOR_TICKS % 2 == 0:
		_sim.potions.sell_to_visitor()
	var open: Array[Building] = []
	for type: StringName in AGAIN:
		open.append_array(_shops(type).filter(func(shop: Building) -> bool: return shop.ready >= 1.0))
	if open.is_empty():
		return
	var shop: Building = open[absi(hash([_sim.ticks, 77])) % open.size()]
	shop.ready -= 1.0
	take_coins(shop.type, null, ceili(price_of(shop.type) * VISITOR_PRICE))


# ===== โรงละคร

func is_showing(theater: int) -> bool:
	return enabled and _sim.villagers.any(func(who: Villager) -> bool: return who.task == Villager.Task.PERFORM and who.work_building == theater)


## คนดูจ่ายค่าตั๋วเมื่อมีคนแสดงอยู่ คืน false ถ้าไม่ได้จ่าย
func buy_ticket(villager: Villager, theater: int) -> bool:
	if not is_showing(theater):
		return false
	var price := mini(price_of(BuildingTypes.THEATER), villager.purse)
	villager.purse -= price
	if price > 0:
		take_coins(BuildingTypes.THEATER, villager, price)
	return true


# ===== ค่าจ้าง

## ค่าจ้างของวันนี้ ได้เมื่อวันนี้ทำงานที่ร้านอย่างน้อยหนึ่งรอบ
func due_of(villager: Villager) -> float:
	return float(offer(villager.post)) if enabled and villager.post != &"" and villager.served > 0.0 else 0.0


## เรียกหลังจ่ายค่าจ้าง คืนเงินที่ร้านทำได้ทั้งวัน
func end_day() -> int:
	for villager in _sim.villagers:
		if villager.post != &"" and villager.served > 0.0:
			villager.post_days += 1
	for id: int in _bought.keys():
		if not _sim.residents().any(func(who: Villager) -> bool: return who.id == id):
			_bought.erase(id)
	var made := income
	income = 0
	return made


func drop_cancelled() -> void:
	for villager in _sim.villagers:
		if villager.task in TASKS and not _sim.town.buildings.has(villager.work_building):
			villager.drop_task()


func to_data() -> Dictionary:
	return {"enabled": enabled, "income": income, "posts": _posts.duplicate(), "offers": _offers.duplicate(), "bought": _bought.duplicate(true), "known": _known.keys()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	income = data.get("income", 0)
	_posts.assign(data.get("posts", {}))
	_offers.assign(data.get("offers", {}))
	_bought.assign(data.get("bought", {}).duplicate(true))
	for id: int in data.get("known", []):
		_known[id] = true


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Minds
func _luck(villager: Villager, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, villager.id, salt)) % 10007) / 10007.0
