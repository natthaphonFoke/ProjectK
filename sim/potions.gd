class_name Potions
extends RefCounted
## ยา 3 ชนิดของโรงปรุงยา: นักปรุงยาคิดค้นสูตรทีละอย่าง แล้วปรุงขึ้นชั้น ส่งโรงหมอและขายที่ร้านขายยา (Medicine) มีคนประจำสองคนแล้วคนหนึ่งปรุงกะดึก
## คนซื้อพกติดตัวและดื่มเองเมื่อถึงเวลา ยาไม่ใช่ของในคลัง (Goods) เจ้าเมืองเลือกได้ว่าคิดค้นอะไรก่อน และจะให้ยานักสู้ฟรีไหม

signal discovered(kind: Kind, by: Villager)
signal drunk(villager: Villager, kind: Kind)
signal changed

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { HEAL, STRENGTH, STAMINA }

const NAMES: Array[String] = ["ยาสมานแผล", "ยาเพิ่มแรง", "ยาตื่นตัว"]
const HINTS: Array[String] = [
	"ดื่มเองเมื่อเจ็บหนัก ฟื้นทันทีหนึ่งในสาม",
	"ดื่มตอนเริ่มสู้ แรงขึ้นครึ่งวัน คนที่ฝึกอยู่ดื่มก่อนฝึกแล้วเก่งเร็วขึ้น",
	"ดื่มเมื่อเหนื่อย หายเหนื่อยไปครึ่งหนึ่ง"]
## ของจากคลังที่ใช้ปรุงหนึ่งขวด
const USES: Array[Goods.Kind] = [Goods.Kind.FRUIT, Goods.Kind.MEAT, Goods.Kind.CROPS]
const PRICES: Array[int] = [4, 4, 3]
## วินาทีที่ต้องลงมือกว่าจะคิดค้นได้ และกว่าจะปรุงได้หนึ่งขวด
const RESEARCH: Array[float] = [300.0, 480.0, 420.0]
const BREW := 30.0
## กลางวันมีคนไข้และลูกค้ากวน จึงได้งานเท่านี้ของกลางคืน
const DAY_PACE := 0.5
const NIGHT_HOURS := Vector2(19.0, 5.0)
const SKILL_PACE := 0.06
const SHELF := 5
## คนที่มากับพ่อค้าซื้อเฉพาะส่วนที่เหลือเกินนี้
const SURPLUS := 3
const VISITOR_PRICE := 1.5

const HEALS := 0.35
const SIP_AT := 0.45
const TONIC := 3.0
const TONIC_DAYS := 0.5
const TONIC_GAIN := 1.4
const WAKES := 0.5
const TIRED := 0.7
## เหนื่อยเท่านี้แล้วคนที่อยากทำงานต่อไปหาซื้อ
const BUY_TIRED := 0.55
## ขวดที่พกได้ ฮีโร่พกยาสมานแผลได้มากกว่า
const CARRY := 1
const HERO_CARRY := 2
const CHECK_TICKS := 10
## ที่ที่ขายยาได้ เมืองที่ไม่มีสายยา 3 ขั้นขายที่โรงปรุงยาเลย
const COUNTERS: Array[StringName] = [BuildingTypes.HERBALIST, BuildingTypes.POTION_SHOP]

var enabled := false
## นักสู้ของเมืองไม่ต้องจ่ายค่ายา
var is_free_for_fighters := false
## สูตรที่กำลังคิดค้น -1 คือครบแล้ว
var project := 0
## คิดค้นไปแล้วเท่าไร 1 คือรู้สูตรแล้ว และมีบนชั้นกี่ขวด
var known: Array[float] = [0.0, 0.0, 0.0]
var shelf: Array[int] = [0, 0, 0]
var _pot := 0.0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func is_known(kind: int) -> bool:
	return known[kind] >= 1.0


## เลือกว่าจะคิดค้นอะไรก่อน งานที่ค้างไว้ไม่หาย
func choose(kind: Kind) -> void:
	if not is_known(kind):
		project = kind
		changed.emit()


# ===== นักปรุงยา

static func is_alchemist(villager: Villager) -> bool:
	return villager.post == BuildingTypes.HERBALIST


## ยาที่อยู่ในหม้อตอนนี้: สูตรที่กำลังคิดค้น หรือขวดที่เหลือน้อยที่สุด
func in_pot() -> Kind:
	return project as Kind if project != -1 else shelf.find(shelf.min()) as Kind


## กำลังปรุงยาอยู่หน้าโรงปรุงยา
static func is_brewing(villager: Villager) -> bool:
	return is_alchemist(villager) and villager.task == Villager.Task.PERFORM and not villager.is_walking()


## มีคนประจำสองคนขึ้นไป คนหนึ่งย้ายไปกะดึกได้โดยกลางวันยังมีหมอ
func night_staff() -> Array[Villager]:
	var staff: Array[Villager] = []
	if enabled and _sim.shops.enabled:
		staff = _sim.shops.staff_of(BuildingTypes.HERBALIST)
	if staff.size() < 2:
		staff.clear()
	return staff


## ทำงานไปหนึ่งรอบ เรียกจาก Shops
func work(villager: Villager, seconds: float) -> void:
	if not enabled:
		return
	seconds *= (1.0 if Shifts.is_within(_sim.hour(), NIGHT_HOURS) else DAY_PACE) * Minds.speed_of(villager) \
		* (1.0 + SKILL_PACE * villager.skill_level(Skills.Kind.CRAFT))
	if project != -1:
		_study(villager, seconds)
	else:
		_brew(seconds)
	changed.emit()


## ทดลองหนึ่งรอบใช้ของหนึ่งชิ้น
func _study(villager: Villager, seconds: float) -> void:
	if not _take(project):
		return
	known[project] = minf(known[project] + seconds / RESEARCH[project], 1.0)
	if not is_known(project):
		return
	var found := project as Kind
	project = -1
	for kind: int in Kind.values():
		if not is_known(kind):
			project = kind
			break
	shelf[found] += 1
	_sim.memories.record(villager, Memories.Kind.DISCOVERED, NAMES[found])
	_sim.chronicle.add(Chronicle.Kind.DISCOVERY, "%s คิดค้น%sได้สำเร็จ" % [villager.name, NAMES[found]])
	discovered.emit(found, villager)


## ปรุงอย่างที่เหลือน้อยที่สุดก่อน
func _brew(seconds: float) -> void:
	_pot += seconds / BREW
	while _pot >= 1.0:
		var next := -1
		for kind: int in Kind.values():
			if shelf[kind] < SHELF and _has(kind) and (next == -1 or shelf[kind] < shelf[next]):
				next = kind
		if next == -1:
			_pot = 0.0
			return
		_take(next)
		shelf[next] += 1
		_pot -= 1.0


## คลังมีพอโดยไม่แย่งมื้อปกติ
func _has(kind: int) -> bool:
	if _sim.medicine.enabled:
		return _sim.medicine.has_herbs()
	return _sim.town.stock.amount(USES[kind]) > _sim.town.stock.low_target(USES[kind]) / 2


## ของที่ขาดจนทำงานต่อไม่ได้ -1 ถ้าไม่ขาด สมุนไพรในสวนโตเองจึงไม่ต้องหา
func lacking() -> int:
	if _sim.medicine.enabled:
		return -1
	if project != -1:
		return -1 if _has(project) else USES[project]
	for kind: int in Kind.values():
		if shelf[kind] == 0 and not _has(kind):
			return USES[kind]
	return -1


func _take(kind: int) -> bool:
	if _sim.medicine.enabled:
		return _sim.medicine.take_herb()
	return _has(kind) and _sim.town.stock.spend({USES[kind]: 1})


# ===== คนซื้อ

func counter() -> StringName:
	return BuildingTypes.POTION_SHOP if _sim.medicine.enabled else BuildingTypes.HERBALIST

static func carried(villager: Villager, kind: Kind) -> int:
	return villager.potions.get(kind, 0)


static func room_for(villager: Villager, kind: Kind) -> int:
	return (HERO_CARRY if kind == Kind.HEAL and Heroes.is_hero(villager) else CARRY) - carried(villager, kind)


func price_for(villager: Villager, kind: Kind) -> int:
	return 0 if is_free_for_fighters and Fitness.is_fighter(villager) else PRICES[kind]


## ยาที่คนนี้อยากได้และซื้อไหวตอนนี้ -1 ถ้าไม่มี คนที่เก็บเงินซื้อเกราะอยู่รับเฉพาะยาฟรี คนที่ฝึกอยู่กันค่าฝึกไว้ก่อน ยกเว้นยาสมานแผล
func want_of(villager: Villager) -> int:
	if is_alchemist(villager):
		return -1
	var wants: Array[Kind] = []
	if Fitness.is_fighter(villager) or _sim.medicine.enabled and _sim.medicine.has_wounds and _sim.fitness.spare_of(villager) >= Medicine.HOUSEHOLD:
		wants.append(Kind.HEAL)
	if Fitness.wants_to_grow(villager):
		wants.append(Kind.STRENGTH)
	if villager.tiredness >= BUY_TIRED and (villager.shift != Villager.Shift.DAY or villager.dream in [Minds.Dream.MASTER, Minds.Dream.RICH] or Traits.Kind.DILIGENT in villager.traits):
		wants.append(Kind.STAMINA)
	var fee := Fitness.fee_of(villager, Fitness.focus_of(villager)) if Fitness.wants_to_grow(villager) else 0
	for kind in wants:
		var price := price_for(villager, kind)
		if shelf[kind] > 0 and room_for(villager, kind) > 0 and (price == 0 or not _sim.fitness.is_saving(villager) and _sim.fitness.spare_of(villager) >= price + (0 if kind == Kind.HEAL else fee)):
			return kind
	return -1


## ไปซื้อยา คืน false ถ้ายังไม่อยากได้หรือร้านปิด
func seek(villager: Villager, hour: float) -> bool:
	return enabled and (not _sim.medicine.enabled or _sim.medicine.is_shop_open()) and _sim.shops.enabled and hour >= Shops.SHOP_HOURS.x and hour < Shops.SHOP_HOURS.y and want_of(villager) != -1 \
		and _sim.shops.go_near(villager, counter(), Villager.Task.GO_TO_SHOP, Shops.LOOK_SECONDS)


## ถึงร้านแล้ว เรียกจาก Shops
func sell(villager: Villager) -> void:
	var kind := want_of(villager)
	if kind == -1:
		return
	var price := price_for(villager, kind as Kind)
	shelf[kind] -= 1
	villager.purse -= price
	villager.potions[kind] = carried(villager, kind as Kind) + 1
	if price > 0:
		_sim.shops.take_coins(counter(), villager, price)
	_sim.memories.record(villager, Memories.Kind.BOUGHT, NAMES[kind])
	changed.emit()


## คนที่มากับพ่อค้าซื้อขวดที่เหลือ คืน false ถ้าไม่มีอะไรจะขาย
func sell_to_visitor() -> bool:
	var most := 0
	for kind: int in Kind.values():
		if shelf[kind] > shelf[most]:
			most = kind
	if not enabled or shelf[most] <= SURPLUS or _sim.medicine.enabled and not _sim.medicine.is_shop_open():
		return false
	shelf[most] -= 1
	_sim.shops.take_coins(counter(), null, ceili(PRICES[most] * VISITOR_PRICE))
	changed.emit()
	return true


# ===== คนดื่ม

## เรียกทุก tick
func tick(now: int) -> void:
	if now % CHECK_TICKS:
		return
	var delta := CHECK_TICKS * Simulation.STEP
	for villager in _sim.residents():
		villager.tonic_left = maxf(villager.tonic_left - delta, 0.0)
	for villager in _sim.villagers:
		if villager.potions.is_empty() or villager.task in Rest.TASKS or villager.task == Villager.Task.DOWN:
			continue
		if villager.task == Villager.Task.FIGHT:
			brace(villager)
		elif villager.tiredness >= TIRED and not Rest.is_night_for(villager, _sim.hour()):
			_drink(villager, Kind.STAMINA)
		heal(villager)


## เจ็บหนักแล้วดื่มยาสมานแผล เรียกหลังโดนตีด้วย
func heal(villager: Villager) -> void:
	if villager.health > 0.0 and villager.health < SIP_AT:
		_drink(villager, Kind.HEAL)


## เริ่มสู้แล้วดื่มยาเพิ่มแรง
func brace(villager: Villager) -> void:
	if villager.tonic_left <= 0.0:
		_drink(villager, Kind.STRENGTH)


## ชาวบ้านดื่มก่อนฝึก ส่วนฮีโร่เก็บไว้ใช้ตอนสู้ คืน true ถ้ายังมีฤทธิ์อยู่
func prime(villager: Villager) -> bool:
	if not Heroes.is_hero(villager):
		brace(villager)
	return villager.tonic_left > 0.0


## ยาสมานแผลที่พกอยู่ช่วยให้ทนขึ้นเท่าใด ใช้คิดโอกาสชนะ
static func reserve(villager: Villager) -> float:
	return HEALS * carried(villager, Kind.HEAL)


func _drink(villager: Villager, kind: Kind) -> bool:
	if carried(villager, kind) <= 0:
		return false
	villager.potions[kind] -= 1
	if villager.potions[kind] <= 0:
		villager.potions.erase(kind)
	match kind:
		Kind.HEAL:
			villager.health = minf(villager.health + HEALS, 1.0)
			_sim.memories.record(villager, Memories.Kind.SIPPED, NAMES[kind])
		Kind.STRENGTH:
			villager.tonic_left = TONIC_DAYS * Simulation.DAY_SECONDS
		Kind.STAMINA:
			villager.tiredness = maxf(villager.tiredness - WAKES, 0.0)
	drunk.emit(villager, kind)
	return true


func to_data() -> Dictionary:
	return {"enabled": enabled, "free": is_free_for_fighters, "project": project, "known": known.duplicate(), "shelf": shelf.duplicate(), "pot": _pot}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	is_free_for_fighters = data.get("free", false)
	project = data.get("project", 0)
	known.assign(data.get("known", [0.0, 0.0, 0.0]))
	shelf.assign(data.get("shelf", [0, 0, 0]))
	_pot = data.get("pot", 0.0)
