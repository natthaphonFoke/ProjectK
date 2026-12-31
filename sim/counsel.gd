class_name Counsel
extends RefCounted
## หัวหน้าหมู่บ้านคัดกรองเรื่องที่ต้องจัดการก่อนมาถึงเจ้าเมือง: ค้าขาย เรื่องด่วน ของที่ชาวบ้านขอ อาชีพ และถนน (Petitions)
## บ้านละหนึ่งเสียงคิดจากของในคลัง นิสัย และฤดูจริง คำขอสร้างทั่วไปชาวบ้านยังมาบอกเองตรงๆ (Initiatives)

signal changed
## หัวหน้านำเรื่องมาบอก
signal raised(card: Dictionary)
## ตัดสินแล้ว by_self คือหัวหน้าจัดการเอง
signal settled(card: Dictionary, choice: Choice, by_self: bool)
## หัวหน้าเดินไปคุยกับพ่อค้าแล้ว
signal met(who: Villager)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { TRADE, URGENT, WISH, FIGHT, CARAVAN, JOB, ROAD, PAVE, STORE, CARE }
enum Choice { YES, SELF, NO }

const TASKS: Array[Villager.Task] = [Villager.Task.MEET_TRADER]
const CHECK_TICKS := 50
## คุยกับพ่อค้านานเท่านี้ และรอหัวหน้าเดินมาไม่เกินเท่านี้ (วินาที)
const TALK_SECONDS := 10.0
const WAIT_SECONDS := 45.0
const NEAR := 2.2
const MOST_LINES := 3
const MAJORITY := 0.5
## ขายอาหารแล้วต้องเหลือกินกี่วัน และขายไม้แล้วต้องเหลือก่อไฟกี่คืน
const FOOD_DAYS := 3.0
const MEALS_A_DAY := 3
const FIRE_NIGHTS := 3
## ของอย่างอื่นเหลือไว้เท่านี้ของเป้าคลัง
const KEEP := 0.3
## เสียงของแต่ละบ้านต่างกันในช่วงนี้: ของเต็มคลังแค่ไหนจึงอยากขาย และเหลือน้อยแค่ไหนจึงอยากซื้อ
const SELL_AT := Vector2(0.5, 0.95)
const BUY_AT := Vector2(0.05, 0.45)
## เมืองมีของอย่างหนึ่งกี่เท่าของที่เมืองเพื่อนบ้านขนาดเท่ากันขอ จึงถือว่าพอใช้
const ENOUGH := 1.5
## เรื่องด่วน: รอเจ้าเมืองกี่วินาทีก่อนหัวหน้าสั่งสร้างเอง ห้ามแล้วไม่ถามอีกกี่วัน
const URGENT_SECONDS := 40.0
const WAKE := 6.0
## หาที่สร้างไม่ได้แล้ว พูดซ้ำอีกทีในกี่วัน
const NO_ROOM_REST := 3
const VETO_DAYS := 2
## คำขอของ: วันละเรื่อง รอคำตอบกี่วินาที
const WISH_HOURS := Vector2(9.5, 17.0)
const WISH_SECONDS := 100.0
const WISH_GAP := 1
const WISH_REST := 4
const WISH_LOTS := 2
## เรื่องสู้: ถามเรื่องฝูงหนึ่งครั้งเดียว และไม่ถามถ้าฝูงจะมาถึงก่อนคนทันออกไป (วัน)
const FIGHT_SECONDS := 90.0
const TOO_LATE := 0.12
## คาราวาน: เริ่มวันที่เท่านี้ ขนครั้งละเท่านี้ และต้องได้เงินอย่างน้อยเท่านี้
const CARAVAN_DAY := 4
const CARAVAN_LOAD := 40
const CARAVAN_WORTH := 30
## ขอขึ้นค่าจ้างเมื่อคนมีเงินติดตัวเฉลี่ยไม่ถึงเท่านี้ และเมืองมีเงินพอจ่ายกี่วัน
const POOR := 3.0
const PAY_DAYS := 6
## เรื่องที่ลงมือสร้างอะไรสักอย่าง ของไม่พอก็หาก่อนแล้วค่อยทำ
const BUILDS: Array[Kind] = [Kind.URGENT, Kind.JOB, Kind.ROAD, Kind.PAVE, Kind.STORE, Kind.CARE]
const LIMITS: Array[int] = [20, 50, 100, 200]

var enabled := false
## เรื่องที่รอเจ้าเมืองอยู่ เรื่องด่วนมาก่อน
var cards: Array[Dictionary] = []
## ให้หัวหน้าจัดการค้าขายเองทุกครั้ง ซื้อไม่เกินเท่านี้เหรียญต่อเที่ยว
var is_trusted := false
var limit := LIMITS[1]
## เจ้าเมืองขอเลือกซื้อขายเองรอบนี้
var is_market_open := false
var _sim: Simulation
## วินาทีที่พ่อค้ารอหัวหน้า ติดลบคือไม่ได้รอ
var _waited := -1.0
var _talked := 0.0
## เรื่อง -> วันที่ถามได้อีก
var _rests: Dictionary[String, int] = {}
var _next_wish := 2


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.trade.arrived.connect(func(_place: Region.Place) -> void: _greet())
	sim.trade.left.connect(func(_place: Region.Place) -> void: _drop(Kind.TRADE))


## ใบที่รอคำตอบอยู่ ไม่รวมเรื่องที่สั่งแล้วแต่กำลังหาของ
func top() -> Dictionary:
	for card in cards:
		if not card.get("is_waiting", false):
			return card
	return {}


func tick(now: int, delta: float) -> void:
	if not enabled:
		return
	_wait_for_elder(delta)
	# เรื่องอื่นบังใบค้าขายอยู่ พ่อค้ารอก่อน
	_sim.trade.is_held = is_talking() or cards.any(func(card: Dictionary) -> bool: return card.kind == Kind.TRADE and card != top())
	for card: Dictionary in cards.duplicate():
		if card.get("is_waiting", false):
			if now % CHECK_TICKS == 0 and can_do(card):
				_settle(card, Choice.YES, true)
		elif card.has("time_left"):
			card.time_left -= delta * _pace_of(card.kind)
			if card.time_left <= 0.0:
				# เรื่องด่วนหัวหน้าสั่งเองได้เมื่อปล่อยให้ชาวบ้านลงมือเอง ที่เหลือถือว่าเจ้าเมืองไม่ว่าง
				_settle(card, Choice.YES if _acts_alone(card) else Choice.NO, true)
	if now % CHECK_TICKS != 0:
		return
	_look_for_trouble()
	_look_for_packs()
	_sim.petitions.tick()
	if top().is_empty() and _sim.elder.head():
		var card := _sim.petitions.hear(func(topic: String) -> bool: return _is_resting(topic) or cards.any(func(old: Dictionary) -> bool: return old.topic == topic))
		if card:
			_raise(card)
	if not cards.any(func(card: Dictionary) -> bool: return card.kind in [Kind.WISH, Kind.CARAVAN]):
		_hear_wishes()


func _pace_of(kind: Kind) -> float:
	if kind == Kind.URGENT:
		return _sim.attention.pace(Attention.Topic.URGENT, URGENT_SECONDS)
	return _sim.attention.pace(Attention.Topic.COUNSEL, FIGHT_SECONDS if kind == Kind.FIGHT else WISH_SECONDS)


## ปล่อยให้ชาวบ้านลงมือเองเมื่อครบเวลาแล้ว เรื่องด่วนทำเสมอ เรื่องอื่นทำเมื่อของเหลือพอ
func _acts_alone(card: Dictionary) -> bool:
	if card.kind == Kind.URGENT:
		return _sim.initiatives.auto_act or not _sim.attention.enabled
	# ทางเดินมีเฉพาะที่ผู้เล่นวาดหรือตอบตกลง
	if card.kind in [Kind.ROAD, Kind.PAVE] and not _sim.initiatives.clears_paths:
		return false
	return card.kind in BUILDS and _sim.initiatives.auto_act and _sim.initiatives._can_spare(price_of(card))


## ของที่ต้องใช้ทำเรื่องนี้
func price_of(card: Dictionary) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	cost.assign(_sim.town.path_cost(Array(card.path, TYPE_VECTOR2I, &"", null)) if card.has("path") else _sim.town.price_of(card.target))
	return cost


func answer(card: Dictionary, choice: Choice) -> void:
	if card in cards:
		_settle(card, choice, false)


## ของพอทำเรื่องนี้ตอนนี้หรือไม่
func can_do(card: Dictionary) -> bool:
	return card.kind not in BUILDS or _sim.town.stock.missing(price_of(card)).is_empty()


# ===== ค้าขาย

func _greet() -> void:
	if not enabled:
		return
	is_market_open = false
	_sim.trade.auto_sell = false
	_waited = 0.0
	_talked = 0.0
	_sim.trade.is_held = true


func is_talking() -> bool:
	return _waited >= 0.0


func _wait_for_elder(delta: float) -> void:
	if _waited < 0.0:
		return
	_waited += delta
	var head := _sim.elder.head()
	var spot := _sim.trade.merchant.cell()
	var can_come := head != null and head in _sim.villagers and head.task not in Battle.TASKS and head.task not in Lookouts.TASKS and _sim.raids.is_calm() \
		and _sim.pathfinder.is_reachable(head.cell(), spot)
	if can_come and _waited < WAIT_SECONDS:
		if head.task != Villager.Task.MEET_TRADER:
			head.drop_task()
			head.task = Villager.Task.MEET_TRADER
			head.walk_to(spot, _sim.pathfinder)
		elif not head.is_walking() or head.position.distance_to(spot) <= NEAR:
			if _talked == 0.0:
				head.path.clear()
				met.emit(head)
			_talked += delta
		if _talked < TALK_SECONDS:
			return
	if head and head.task == Villager.Task.MEET_TRADER:
		head.drop_task()
	_waited = -1.0
	_sim.trade.is_held = false
	_advise()


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน คุยเสร็จหรือพ่อค้าไปแล้วก็เลิก
func advance(villager: Villager) -> void:
	if _waited < 0.0:
		villager.drop_task()


func _advise() -> void:
	var lines := _pick_lines(limit if is_trusted else _sim.trade.coins)
	var order := _missing_ware(lines)
	var card := {"kind": Kind.TRADE, "topic": "trade", "place": _sim.trade.place, "lines": lines, "order": order, "homes": _homes().size()}
	if is_trusted:
		_do_trade(card)
		settled.emit(card, Choice.YES, true)
		return
	_raise(card)


## บ้านละหนึ่งเสียง ใช้คนที่อยู่มานานที่สุดของบ้านเป็นคนพูด
func _homes() -> Array[Villager]:
	var found: Array[Villager] = []
	var seen: Dictionary[int, bool] = {}
	for who in _sim.residents():
		if who.home == 0 or not seen.has(who.home):
			seen[who.home] = true
			found.append(who)
	return found


## เต็มคลังแค่ไหน 1 คือเต็มเป้า
func _fullness(kind: Goods.Kind) -> float:
	return _sim.town.stock.amount(kind) / maxf(_sim.town.stock.stop_amount(kind), 1.0)


## พอใช้แค่ไหนเมื่อเทียบกับคนทั้งเมือง
func _supply(kind: Goods.Kind) -> float:
	return _sim.town.stock.amount(kind) / maxf(_sim.residents().size() * Requests.SHARE.get(kind, 0.3) * ENOUGH, 1.0)


func food_days() -> float:
	return _sim.town.stock.food() / maxf(_sim.residents().size() * Needs.MEAL * MEALS_A_DAY, 1.0)


## ขายได้อีกเท่าไรโดยเมืองไม่เดือดร้อน
func spare(kind: Goods.Kind) -> int:
	var stock := _sim.town.stock
	if kind == Goods.Kind.PELT:
		# เก็บไว้ตัดเสื้อให้คนที่ยังไม่มีก่อน ถ้าเมืองมีช่างตัดเสื้อ
		var bare := _sim.residents().filter(func(who: Villager) -> bool: return not who.has_coat).size() if _sim.town.has_any(BuildingTypes.TAILOR) else 0
		return maxi(stock.amount(kind) - bare * Fitness.COAT_PELTS, 0)
	var left := stock.amount(kind) - roundi(stock.stop_amount(kind) * KEEP)
	if kind in Goods.FOODS:
		left = mini(left, stock.food() - roundi(_sim.residents().size() * Needs.MEAL * MEALS_A_DAY * FOOD_DAYS))
	elif kind == Goods.Kind.WOOD:
		left = mini(left, stock.amount(kind) - _sim.hearth.wood_needed() * FIRE_NIGHTS)
	return maxi(left, 0)


## เมืองนี้เอาไปใช้อะไรได้บ้าง ของที่ไม่มีใครใช้ไม่ซื้อ
func is_useful(kind: Goods.Kind) -> bool:
	var town := _sim.town
	match kind:
		Goods.Kind.PELT:
			return false
		Goods.Kind.ORE:
			return town.has_any(BuildingTypes.SMITHY)
		Goods.Kind.WOOL:
			return town.has_any(BuildingTypes.WEAVER)
		Goods.Kind.TOOLS:
			return town.has_any(BuildingTypes.ARMORY) or town.era >= Eras.Era.TOWN
		Goods.Kind.ALE:
			return town.has_any(BuildingTypes.TAVERN)
	return true


## เสียงของบ้านนี้ต่อการขาย (หรือซื้อ) ของชนิดหนึ่ง
func _agrees(who: Villager, kind: Goods.Kind, is_sale: bool) -> bool:
	var taste := float(hash(Vector3i(who.id, kind, int(is_sale))) % 1000) / 1000.0
	if is_sale and kind == Goods.Kind.PELT:
		return spare(kind) >= Trade.LOT
	if is_sale:
		var bar := lerpf(SELL_AT.x, SELL_AT.y, taste)
		if who.dream == Minds.Dream.RICH:
			bar -= 0.12
		if kind in Goods.FOODS and Traits.Kind.TIMID in who.traits or kind == Goods.Kind.WOOD and _sim.season() >= Seasons.Kind.AUTUMN:
			bar += 0.15
		return _fullness(kind) >= bar
	var need := lerpf(BUY_AT.x, BUY_AT.y, taste)
	if kind in Goods.FOODS and food_days() > FOOD_DAYS:
		need -= 0.2
	if kind == Goods.Kind.CLOTH and _sim.season() >= Seasons.Kind.AUTUMN:
		need += 0.2
	return _supply(kind) <= need


func votes_for(kind: Goods.Kind, is_sale: bool) -> int:
	return _homes().filter(func(who: Villager) -> bool: return _agrees(who, kind, is_sale)).size()


## ข้อเสนอที่บ้านเกินครึ่งเห็นด้วย มากที่สุดก่อน budget คือเหรียญที่ใช้ซื้อได้ไม่รวมที่เพิ่งขายได้
func _pick_lines(budget: int) -> Array[Dictionary]:
	var homes := _homes().size()
	var found: Array[Dictionary] = []
	for i in _sim.trade.deals.size():
		var deal := _sim.trade.deals[i]
		var votes := votes_for(deal.kind, deal.is_sale)
		if votes <= homes * MAJORITY or deal.lots <= 0 or not deal.is_sale and not is_useful(deal.kind):
			continue
		var lots: int = mini(deal.lots, (spare(deal.kind) if deal.is_sale else _sim.town.stock.free_space(deal.kind)) / Trade.LOT)
		if lots > 0:
			found.append({"deal": i, "is_sale": deal.is_sale, "kind": deal.kind, "lots": lots, "price": deal.price, "votes": votes})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.votes > b.votes if a.votes != b.votes else a.deal < b.deal)
	found = found.slice(0, MOST_LINES)
	# ขายก่อน แล้วเอาเหรียญที่ได้ไปซื้อ ต้องเหลือพอจ่ายค่าจ้างเย็นนี้
	var purse := mini(budget, _sim.trade.coins)
	for line in found:
		if line.is_sale:
			purse += line.lots * line.price
	purse -= maxi(int(_sim.wages.book.get("wages", 0)) - maxi(_sim.trade.coins - budget, 0), 0)
	for line: Dictionary in found.duplicate():
		if line.is_sale:
			continue
		line.lots = mini(line.lots, floori(maxf(purse, 0.0) / line.price))
		purse -= line.lots * line.price
		if line.lots == 0:
			found.erase(line)
	for line in found:
		line["reason"] = _reason(line)
	return found


func _reason(line: Dictionary) -> String:
	var many := _sim.town.stock.amount(line.kind)
	if line.kind == Goods.Kind.PELT:
		return "มี %d เหลือจากตัดเสื้อแล้ว" % many if _sim.town.has_any(BuildingTypes.TAILOR) else "มี %d เมืองเรายังไม่มีร้านตัดเสื้อ" % many
	if line.is_sale:
		return "มี %d เกินครึ่งคลังแล้ว" % many if _fullness(line.kind) < 1.0 else "มี %d เต็มเป้าแล้ว" % many
	if line.kind == Goods.Kind.CLOTH and _sim.season() >= Seasons.Kind.AUTUMN:
		return "เหลือ %d หน้าหนาวต้องใช้" % many
	return "เหลือแค่ %d" % many if many > 0 else "ไม่เหลือเลย"


## ของที่บ้านเกินครึ่งอยากได้แต่พ่อค้าคนนี้ไม่มี -1 ถ้าไม่มี
func _missing_ware(lines: Array[Dictionary]) -> int:
	var best := -1
	var most := _homes().size() * MAJORITY
	for kind: int in Trade.PRICES:
		if lines.any(func(line: Dictionary) -> bool: return line.kind == kind) or _sim.trade.deals.any(func(deal: Dictionary) -> bool: return deal.kind == kind) \
				or not is_useful(kind as Goods.Kind) or not Goods.CRAFTED.has(kind) or _sim.town.has_any(Goods.CRAFTED[kind]):
			continue
		var votes := votes_for(kind as Goods.Kind, false)
		if votes > most:
			most = votes
			best = kind
	return best


## เหรียญที่ได้ลบที่จ่าย
static func profit_of(card: Dictionary) -> int:
	return card.lines.reduce(func(sum: int, line: Dictionary) -> int: return sum + line.lots * line.price * (1 if line.is_sale else -1), 0)


func _do_trade(card: Dictionary) -> void:
	for sales: bool in [true, false]:
		for line: Dictionary in card.lines:
			if line.is_sale == sales:
				for i in line.lots:
					_sim.trade.deal_with(line.deal)
	if card.order != -1:
		_sim.trade.ordered = card.order
	# บ้านที่ออกเสียงให้ข้อแรกดีใจที่เจ้าเมืองฟัง
	if card.lines:
		var first: Dictionary = card.lines[0]
		_please(first.kind, first.is_sale, "เงินเข้าเมือง" if first.is_sale else Goods.NAMES[first.kind])


func _please(kind: Goods.Kind, is_sale: bool, what: String) -> void:
	for who in _homes():
		if _agrees(who, kind, is_sale):
			_sim.memories.record(who, Memories.Kind.HEARD, what)


# ===== เรื่องด่วน

func _look_for_trouble() -> void:
	# กลางดึกไม่ปลุกเจ้าเมือง รอเช้าค่อยบอก
	if top().get("kind", -1) == Kind.URGENT or not _sim.raids.is_calm() or _sim.hour() < WAKE:
		return
	var town := _sim.town
	var hurt := _sim.villagers.filter(func(who: Villager) -> bool: return who.health < Battle.HEALED)
	var ill := _sim.sickness.patients()
	var has_care := _has(BuildingTypes.INFIRMARY)
	var has_doctor := _has(BuildingTypes.HERBALIST)
	if _sim.medicine.enabled:
		if hurt and not has_care and _call(BuildingTypes.INFIRMARY, hurt[0], "%s บาดเจ็บ" % _names(hurt), "ยังไม่มีที่ทำแผล ปล่อยไว้หายช้ามาก ตั้งโรงหมอไว้ก่อน แล้วค่อยหาทางปรุงยา"):
			return
	elif hurt and not has_care and not has_doctor or hurt.size() >= 3 and not has_care and town.era >= Eras.Era.TOWN:
		var type := BuildingTypes.INFIRMARY if town.era >= Eras.Era.TOWN and town.stock.missing(BuildingTypes.cost_of(BuildingTypes.INFIRMARY)).is_empty() or has_doctor else BuildingTypes.HERBALIST
		if _call(type, hurt[0], "%s บาดเจ็บ" % _names(hurt), "ยังไม่มีที่ทำแผล ปล่อยไว้หายช้ามาก"):
			return
	if ill and not has_doctor and _call(BuildingTypes.HERBALIST, ill[0], "%s ป่วยอยู่" % _names(ill), "ไม่มีหมอยา อาจทรุดและติดกันทั้งบ้าน"):
		return
	if not _sim.fires.burning.is_empty() and not _has(BuildingTypes.BELL_HALL):
		_call(BuildingTypes.BELL_HALL, null, "ไฟไหม้%s" % BuildingTypes.NAMES[town.buildings[_sim.fires.burning.keys()[0]].type], "ถ้ามีระฆังเรียกคน ครั้งหน้าจะดับทัน")


func _has(type: StringName) -> bool:
	return _sim.town.buildings.values().any(func(building: Building) -> bool: return building.type == type)


static func _names(people: Array[Villager]) -> String:
	var shown := people.slice(0, 2).map(func(who: Villager) -> String: return who.name)
	return " ".join(shown) + (" และอีก %d คน" % (people.size() - 2) if people.size() > 2 else "")


func _call(type: StringName, about: Villager, what: String, why: String) -> bool:
	if _is_resting("urgent:" + type) or cards.any(func(card: Dictionary) -> bool: return card.topic == "urgent:" + type) or not _sim.town.is_known(type):
		return false
	_raise({"kind": Kind.URGENT, "topic": "urgent:" + type, "target": type, "about": about.id if about else 0, "what": what, "why": why,
		"cell": _sim.initiatives.spot_for(type), "time_left": URGENT_SECONDS})
	return true


func _build(card: Dictionary) -> bool:
	match card.kind as Kind:
		Kind.JOB, Kind.STORE, Kind.CARE:
			return _sim.petitions.do_job(card)
		Kind.ROAD, Kind.PAVE:
			return _sim.petitions.order(card)
	return _do_urgent(card)


func _do_urgent(card: Dictionary) -> bool:
	# จุดเดิมถูกใช้ไปแล้ว ให้หาจุดใหม่
	if card.cell == Town.NOWHERE or _sim.initiatives.problem_of(card) not in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]:
		card.erase("at")
		card.cell = _sim.initiatives.spot_for(card.target)
	var site: Building = _sim.initiatives.build(card) if card.cell != Town.NOWHERE else null
	if site == null:
		return false
	site.is_urgent = true
	return true


# ===== ของที่ชาวบ้านขอ

func _hear_wishes() -> void:
	var day := _sim.day()
	var hour := _sim.hour()
	if day < _next_wish or hour < WISH_HOURS.x or hour >= WISH_HOURS.y or not top().is_empty() or not _sim.raids.is_calm() or _sim.elder.head() == null:
		return
	var homes := _homes()
	var best := {}
	for kind: int in Trade.PRICES:
		if kind in [Goods.Kind.WOOD, Goods.Kind.STONE, Goods.Kind.ORE, Goods.Kind.WOOL] or kind in Goods.FOODS or not is_useful(kind as Goods.Kind) \
				or _is_resting("wish:%d" % kind) or _sim.trade.ordered == kind:
			continue
		var votes := votes_for(kind as Goods.Kind, false)
		if votes > homes.size() * MAJORITY and votes > int(best.get("votes", 0)):
			best = {"topic": "wish:%d" % kind, "goods": kind, "votes": votes, "is_made": _sim.town.has_any(Goods.CRAFTED[kind])}
	if best.is_empty() and not _is_resting("wish:pay") and _sim.wages.wage < Wages.Level.HIGH:
		var purses: float = homes.reduce(func(sum: float, who: Villager) -> float: return sum + who.purse, 0.0) / maxf(homes.size(), 1.0)
		var poor := homes.filter(func(who: Villager) -> bool: return who.purse < POOR)
		if purses < POOR * 2.0 and poor.size() > homes.size() * MAJORITY and _sim.trade.coins > int(_sim.wages.book.get("wages", 0)) * PAY_DAYS and _sim.wages.book.get("wages", 0) > 0:
			best = {"topic": "wish:pay", "goods": -1, "votes": poor.size()}
	if best.is_empty():
		_suggest_caravan(homes.size())
		return
	_next_wish = day + WISH_GAP
	best.merge({"kind": Kind.WISH, "homes": homes.size(), "time_left": WISH_SECONDS})
	_raise(best)


# ===== เรื่องสู้

## มีคนกลับมาแจ้งแล้วว่าเห็นฝูง หัวหน้าประเมินให้ว่าควรรับกี่คน จ่ายเท่าไร และจะชนะไหม
func _look_for_packs() -> void:
	for card: Dictionary in cards.duplicate():
		if card.kind == Kind.FIGHT and _sim.packs.find(card.target) == null:
			cards.erase(card)
			changed.emit()
	if not _sim.postings.enabled or not _sim.raids.is_calm():
		return
	for pack in _sim.packs.seen():
		var topic := "fight:%d" % pack.id
		if _is_resting(topic) or cards.any(func(card: Dictionary) -> bool: return card.topic == topic) or _sim.packs.days_left(_sim.ticks) < TOO_LATE \
				or _sim.postings.about(Postings.Kind.HUNT, pack.id) or _sim.expeditions.hunters_of(pack):
			continue
		var plan := _sim.postings.plan(Postings.Kind.HUNT, pack.id)
		_raise({"kind": Kind.FIGHT, "topic": topic, "target": pack.id, "foe": pack.kind, "count": pack.count, "cell": pack.spot,
			"want": plan.want, "pay": plan.pay, "odds": plan.odds, "likely": plan.team.size(), "time_left": FIGHT_SECONDS})


# ===== คาราวาน

## ของเหลือใช้ที่เมืองเพื่อนบ้านรับซื้อ ขนไปขายที่ได้เงินมากที่สุด ขากลับเอาของที่บ้านส่วนใหญ่อยากได้
func _suggest_caravan(homes: int) -> void:
	if not _sim.postings.enabled or _sim.day() < CARAVAN_DAY or _is_resting("caravan") or _sim.trade.state != Trade.State.AWAY or _sim.postings.room_left() < 2 \
			or _sim.expeditions.trips.any(func(trip: Trip) -> bool: return trip.kind == Trip.Kind.TRADE) \
			or _sim.postings.open.any(func(posting: Dictionary) -> bool: return posting.kind == Postings.Kind.CARAVAN):
		return
	var best := {}
	for place: int in Region.WANTS.size():
		if _sim.expeditions.stranded_at(place):
			continue
		var cargo: Dictionary[int, int] = {}
		var room := CARAVAN_LOAD
		for kind: Goods.Kind in Region.WANTS[place]:
			var lots := mini(spare(kind), room) / Trade.LOT
			if lots > 0:
				cargo[kind] = lots * Trade.LOT
				room -= lots * Trade.LOT
		var worth := _sim.expeditions.worth(place, cargo) if cargo else 0
		if worth < CARAVAN_WORTH or worth <= int(best.get("worth", 0)):
			continue
		var buy := -1
		var most := homes * MAJORITY
		for kind: Goods.Kind in Region.OFFERS[place]:
			var votes := votes_for(kind, false)
			if is_useful(kind) and votes > most:
				most = votes
				buy = kind
		best = {"target": place, "cargo": cargo, "worth": worth, "buy": buy}
	if best.is_empty():
		return
	var plan := _sim.postings.plan(Postings.Kind.CARAVAN, best.target, 0, best.cargo)
	_next_wish = _sim.day() + WISH_GAP
	best.merge({"kind": Kind.CARAVAN, "topic": "caravan", "want": plan.want, "pay": plan.pay, "likely": plan.team.size(), "time_left": WISH_SECONDS})
	_raise(best)


func _do_wish(card: Dictionary) -> void:
	if card.goods == -1:
		_sim.wages.set_wage(_sim.wages.wage + 1 as Wages.Level)
		for who in _homes():
			_sim.memories.record(who, Memories.Kind.HEARD, "ค่าจ้างเพิ่ม")
		return
	var kind := card.goods as Goods.Kind
	if card.is_made:
		var stock := _sim.town.stock
		stock.set_buying(kind, true)
		stock.set_targets(kind, maxi(stock.low_target(kind), Trade.LOT * WISH_LOTS), stock.high_target(kind))
	else:
		_sim.trade.ordered = kind
	_please(kind, false, Goods.NAMES[kind])


# ===== ใบเรื่อง

func _is_resting(topic: String) -> bool:
	return _rests.get(topic, 0) > _sim.day()


func _raise(card: Dictionary) -> void:
	var head := _sim.elder.head()
	card["who"] = head.id if head else 0
	card["who_name"] = head.name if head else "ชาวบ้าน"
	if card.kind in [Kind.URGENT, Kind.FIGHT]:
		cards.push_front(card)
	else:
		cards.append(card)
	raised.emit(card)
	changed.emit()


func _settle(card: Dictionary, choice: Choice, by_self: bool) -> void:
	cards.erase(card)
	match card.kind as Kind:
		Kind.TRADE:
			if choice == Choice.YES:
				_do_trade(card)
			elif choice == Choice.SELF:
				is_market_open = true
			else:
				_sim.trade.send_home()
		_ when card.kind in BUILDS:
			if choice == Choice.YES and not _sim.gather_for(price_of(card)).is_empty():
				# ของยังไม่พอ ชาวบ้านไปหามาก่อน ครบเมื่อไรลงมือเลย
				choice = Choice.SELF
				card["is_waiting"] = true
				cards.append(card)
			elif choice == Choice.YES and not _build(card):
				card["has_no_room"] = true
				choice = Choice.NO
				_rests[card.topic] = _sim.day() + NO_ROOM_REST
			elif choice == Choice.NO:
				_rests[card.topic] = _sim.day() + (VETO_DAYS if card.kind == Kind.URGENT else Petitions.REST_DAYS)
			if card.kind == Kind.JOB:
				_sim.initiatives.rest(card.target, Petitions.REST_DAYS)
		Kind.WISH:
			if choice == Choice.YES:
				_do_wish(card)
			_rests[card.topic] = _sim.day() + WISH_REST
		Kind.FIGHT:
			_rests[card.topic] = _sim.day() + 99
			if choice == Choice.YES:
				_sim.postings.post(Postings.Kind.HUNT, card.target, card.want, card.pay)
		Kind.CARAVAN:
			_rests[card.topic] = _sim.day() + (2 if choice == Choice.YES else WISH_REST)
			if choice == Choice.YES:
				_sim.postings.post(Postings.Kind.CARAVAN, card.target, card.want, card.pay, card.cargo, card.buy)
	settled.emit(card, choice, by_self)
	_sim.trade.changed.emit()
	changed.emit()


func _drop(kind: Kind) -> void:
	var before := cards.size()
	cards = cards.filter(func(card: Dictionary) -> bool: return card.kind != kind)
	if kind == Kind.TRADE:
		_waited = -1.0
		is_market_open = false
	if cards.size() != before:
		changed.emit()


func to_data() -> Dictionary:
	return {"enabled": enabled, "cards": cards.duplicate(true), "is_trusted": is_trusted, "limit": limit, "is_market_open": is_market_open,
		"waited": _waited, "talked": _talked, "rests": _rests.duplicate(), "next_wish": _next_wish}


func load_data(data: Dictionary) -> void:
	# ไฟล์เก่าที่ตั้งขายเองไว้ ให้หัวหน้าดูแลแทน และพ่อค้าที่จอดอยู่เปิดให้เลือกเองตามเดิม
	enabled = data.get("enabled", false)
	cards.assign(data.get("cards", []).duplicate(true))
	is_trusted = data.get("is_trusted", _sim.trade.auto_sell)
	limit = data.get("limit", LIMITS[1])
	is_market_open = data.get("is_market_open", _sim.trade.state == Trade.State.STAYING)
	_waited = data.get("waited", -1.0)
	_talked = data.get("talked", 0.0)
	_rests.assign(data.get("rests", {}))
	_next_wish = data.get("next_wish", 2)
	_sim.trade.is_held = _waited >= 0.0
