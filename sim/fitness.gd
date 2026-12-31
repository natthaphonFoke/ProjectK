class_name Fitness
extends RefCounted
## เงินมีที่ใช้: ชาวบ้านและฮีโร่จ่ายเงินให้ตัวเองเก่งขึ้นและอยู่ดีขึ้น
## ค่าฝึกที่ลานฝึก จานพิเศษที่ครัวเชฟ เกราะเป็นขั้นที่ร้านดาบ คลายเครียดที่โรงเตี๊ยม และรักษาตัวที่โรงหมอ
## ผลของแรง ไว อึด และเกราะคิดจากตัวเลขในคน (Villager.stat) ทุกคนเริ่มที่ศูนย์ ปิดระบบแล้วจึงเหมือนไม่มี

signal improved(villager: Villager, stat: Stat)
signal geared(villager: Villager)
signal treated(villager: Villager)
signal coated(villager: Villager)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Stat { STRENGTH, AGILITY, VIGOR }

const NAMES: Array[String] = ["แรง", "ไว", "อึด"]
const HINTS: Array[String] = ["สู้และทำงานได้แรงขึ้น", "เดินเร็วและหลบได้ดีขึ้น", "เจ็บน้อยลง เหนื่อยช้าลง และหายเร็วขึ้น"]
const MOST := 10.0
## ผลต่อหนึ่งแต้ม
const DAMAGE := 0.03
const WORK := 0.01
const SPEED := 0.012
const DODGE := 0.015
const TOUGH := 0.03
const STAMINA := 0.03
const MENDING := 0.05

## เกราะแต่ละขั้น: ชื่อ ราคาเป็นกี่เท่าของของในร้าน โดนตีแล้วเจ็บเหลือเท่าใด และตีแรงขึ้นเท่าใด
const GEAR_NAMES: Array[String] = ["ยังไม่มีเกราะ", "เกราะหนัง", "เกราะเหล็ก", "เกราะตราเมือง"]
const GEAR_PRICE: Array[float] = [0.7, 1.3, 2.0]
const GEAR_TOUGH: Array[float] = [1.0, 0.88, 0.78, 0.68]
const GEAR_DAMAGE: Array[float] = [1.0, 1.06, 1.12, 1.18]
## เสื้อขนสัตว์: ใส่ได้ทุกคน เกราะ +1 ใช้หนังขนกี่ชิ้น แพงกว่าเสื้อธรรมดากี่เท่า และป่วยหน้าหนาวน้อยลงเหลือเท่าใด
const COAT_NAME := "เสื้อขนสัตว์"
const COAT_TOUGH := 0.92
const COAT_PELTS := 3
const COAT_PRICE := 1.6
const COAT_WARMTH := 0.5
const HERO_GEAR := 3
const FIGHTER_GEAR := 2
## มีเงินถึงสัดส่วนนี้ของราคาแล้วเลิกซื้ออย่างอื่นเพื่อเก็บให้ครบ
const SAVING := 0.4
## ศัตรูเพิ่มเท่านี้ของกำลังที่เมืองเพิ่ม และไม่เกินกี่เท่า
const RENOWN := 0.35
const MOST_RENOWN := 1.4

## ค่าฝึกหนึ่งครั้ง แพงขึ้นตามความเก่ง ฝึกได้วันละครั้ง
const FEE := 2
const FEE_PER_POINT := 0.5
const GAIN := 0.6
## กินจานที่ตรงกับที่ฝึก และมีฮีโร่สอนอยู่ที่ลานเดียวกัน ได้มากขึ้นเท่านี้
const FED := 1.5
const COACHED := 1.4
const COACH_COINS := 1
const TRAIN_TIRED := 0.08
const TRAIN_CHANCE := 0.5
const AMBITIOUS := 0.7
## สายที่ถนัดฝึกนำหน้าอีกสองอย่างได้กี่แต้ม
const LEAD := 2.0
const HERO_FOCUS: Array[Stat] = [Stat.STRENGTH, Stat.VIGOR, Stat.STRENGTH, Stat.AGILITY, Stat.AGILITY, Stat.VIGOR, Stat.AGILITY, Stat.STRENGTH]
const TRADE_FOCUS: Dictionary[int, Stat] = {
	Goods.Kind.WOOD: Stat.STRENGTH, Goods.Kind.STONE: Stat.STRENGTH, Goods.Kind.ORE: Stat.STRENGTH, Goods.Kind.TOOLS: Stat.STRENGTH,
	Goods.Kind.MEAT: Stat.AGILITY, Goods.Kind.FISH: Stat.AGILITY, Goods.Kind.FRUIT: Stat.AGILITY}

## จานพิเศษของแต่ละอย่าง ใช้ของจากคลังหนึ่งชิ้น เก่งขึ้นชั่วคราวเท่านี้แต้ม
const DISHES: Array[String] = ["สเต็กกระทะร้อน", "ปลาย่างสมุนไพร", "ซุปขนมปังอบ"]
const DISH_USES: Array[Goods.Kind] = [Goods.Kind.MEAT, Goods.Kind.FISH, Goods.Kind.BREAD]
const DISH_PRICE := 3
const BOOST := 2.0
const BOOST_DAYS := 1.0
## คนที่ไม่ได้อยากเก่งสั่งจานพิเศษเมื่อมีเงินเหลือเท่านี้
const TREAT_SELF := 10

const PAMPER_PRICE := 3
const PAMPER_MOOD := 0.55
const PAMPER_REST := 0.2

const CARE_PRICE := 3
const CARE_SECONDS := 16.0
const CARE_HOURS := Vector2(7.0, 20.0)
const PATIENTS := 2
const CARE_HEAL := 0.35
const CARE_REST := 0.5
const WEARY := 0.75
## คนเจ็บที่นอนพักหายเร็วขึ้นเท่านี้เมื่อโรงหมอมีคนประจำ
const WARD := 1.3

## เงินที่เหลือติดตัวเสมอ ฮีโร่มีรายได้แน่นอนกว่าจึงเก็บน้อยกว่า
const KEEP := 4
const HERO_KEEP := 2
const CHECK_TICKS := 20
## คุณภาพชีวิต: บ้านแต่ละขั้น อาหารแต่ละอย่าง และบริการแต่ละอย่างที่ได้ในไม่กี่วันนี้
const TENT_LIFE := 0.1
const HOME_LIFE: Array[float] = [0.25, 0.35, 0.4]
const FOOD_LIFE := 0.15
const CARE_LIFE := 0.15
const MOST_CARE := 0.3
const LIFE_DAYS := 3.0
const LIFE_TICKS := 400

var enabled := false
var _sim: Simulation
## หมายเลขคน -> วันที่ฝึกแบบจ่ายเงิน และวันที่ไปโรงหมอเพราะเหนื่อย ครั้งล่าสุด
var _trained: Dictionary[int, int] = {}
var _rested: Dictionary[int, int] = {}
## คนที่กำลังซ้อมกันเองโดยไม่ได้จ่ายค่าฝึก
var _sparring: Dictionary[int, bool] = {}


func _init(sim: Simulation) -> void:
	_sim = sim


## เรียกทุก tick ฤทธิ์ของอาหารค่อยๆ หมด
func tick(now: int) -> void:
	if now % CHECK_TICKS:
		return
	if enabled and now % LIFE_TICKS == 0:
		for villager in _sim.residents():
			villager.life = quality_of(villager)
	for villager in _sim.residents():
		if villager.boost != -1:
			villager.boost_left -= CHECK_TICKS * Simulation.STEP
			if villager.boost_left <= 0.0:
				villager.boost = -1
				villager.boost_left = 0.0


# ===== ใครอยากได้อะไร

## เงินที่ใช้กับตัวเองได้ คนที่ยังอยู่เต็นท์เก็บเงินสร้างบ้านก่อน
func spare_of(villager: Villager) -> int:
	if Heroes.is_hero(villager):
		return maxi(villager.purse - HERO_KEEP, 0)
	var home: Building = _sim.town.buildings.get(villager.home)
	return 0 if home and home.is_tent else maxi(villager.purse - KEEP, 0)


## คนที่ต้องสู้หรืออยากสู้
static func is_fighter(villager: Villager) -> bool:
	return Heroes.is_hero(villager) or Traits.Kind.TIMID not in villager.traits and (villager.dream == Minds.Dream.HERO
		or Traits.Kind.BRAVE in villager.traits or villager.post == BuildingTypes.GUARD_HALL)


static func wants_to_grow(villager: Villager) -> bool:
	return is_fighter(villager) or villager.dream != Minds.Dream.RICH and Traits.Kind.TIMID not in villager.traits \
		and Traits.Kind.LAZY not in villager.traits and villager.ambition >= AMBITIOUS


## อย่างที่คนนี้ควรฝึก: สายที่ถนัดนำหน้าอย่างอื่นนิดหน่อย
static func focus_of(villager: Villager) -> Stat:
	var main: Stat = HERO_FOCUS[villager.hero] if Heroes.is_hero(villager) else TRADE_FOCUS.get(villager.trade, Stat.VIGOR)
	var best := main
	for stat: int in Stat.values():
		if villager.trained(stat) + (LEAD if stat != main else 0.0) < villager.trained(best) + (LEAD if best != main else 0.0):
			best = stat as Stat
	return best


# ===== ค่าฝึก

static func fee_of(villager: Villager, stat: Stat) -> int:
	return FEE + int(villager.trained(stat) * FEE_PER_POINT)


## เรียกตอนว่าง คืน false ถ้าตอนนี้ไม่ได้อยากใช้บริการอะไร
func seek(villager: Villager, hour: float) -> bool:
	return enabled and (_seek_care(villager, hour) or _sim.shops.seek_gear(villager, hour) or _seek_course(villager, hour))


func _seek_course(villager: Villager, hour: float) -> bool:
	var is_hero := Heroes.is_hero(villager)
	var from := Rest.WAKE_TIME if is_hero else Minds.PRACTICE_HOURS.x
	var until := Simulation.EVENING if is_hero else Minds.PRACTICE_HOURS.y
	if hour < from or hour >= until or villager.health < Battle.HEALED or villager.ill > 0.0 or _trained.get(villager.id, -1) == _sim.day() \
			or not wants_to_grow(villager) or not _sim.raids.is_calm() or _luck(villager, 31) >= TRAIN_CHANCE:
		return false
	var stat := focus_of(villager)
	if villager.trained(stat) >= MOST or not _sim.medicine.enabled and spare_of(villager) < fee_of(villager, stat) or is_saving(villager) or not _sim.heroes.go_train(villager):
		return false
	villager.course = stat
	return true


## ถึงลานฝึกแล้ว จ่ายค่าฝึก ฮีโร่ที่สอนอยู่ได้ส่วนแบ่ง เรียกจาก Heroes
func begin_course(villager: Villager) -> void:
	var fee := fee_of(villager, villager.course as Stat)
	if enabled and _sim.medicine.enabled and spare_of(villager) < fee:
		# ไม่มีเงินจ่ายค่าฝึก ซ้อมกันเองได้ผลน้อยกว่า
		_trained[villager.id] = _sim.day()
		_sparring[villager.id] = true
		return
	if not enabled or villager.purse < fee:
		villager.course = -1
		return
	villager.purse -= fee
	_trained[villager.id] = _sim.day()
	_sim.potions.prime(villager)
	var coach := _coach_of(villager)
	if coach:
		coach.purse += COACH_COINS
		fee -= COACH_COINS
	_sim.shops.take_coins(BuildingTypes.TRAINING_YARD, villager, fee)


func finish_course(villager: Villager) -> void:
	var stat := villager.course as Stat
	villager.course = -1
	var gain := GAIN * Minds.LEARNING[villager.talent] * (1.0 - villager.trained(stat) / MOST)
	if villager.boost == stat:
		gain *= FED
	if villager.tonic_left > 0.0:
		gain *= Potions.TONIC_GAIN
	if _coach_of(villager):
		gain *= COACHED
	if _sparring.erase(villager.id):
		gain *= Medicine.SPAR
	var before := int(villager.trained(stat))
	villager.train(stat, gain)
	villager.tiredness = minf(villager.tiredness + TRAIN_TIRED, 1.0)
	if int(villager.trained(stat)) > before:
		improved.emit(villager, stat)


func _coach_of(villager: Villager) -> Villager:
	for other in _sim.villagers:
		if other != villager and other.task == Villager.Task.TEACH and other.work_building == villager.work_building:
			return other
	return null


# ===== เกราะ

static func best_gear_for(villager: Villager) -> int:
	return HERO_GEAR if Heroes.is_hero(villager) else FIGHTER_GEAR if is_fighter(villager) else 0


func wants_gear(villager: Villager) -> bool:
	return enabled and villager.gear < best_gear_for(villager)


func gear_price(villager: Villager) -> int:
	return roundi(_sim.shops.price_of(BuildingTypes.ARMORY) * GEAR_PRICE[mini(villager.gear, GEAR_PRICE.size() - 1)])


## ใกล้ซื้อเกราะขั้นต่อไปได้แล้ว จึงยังไม่ซื้ออย่างอื่น
func is_saving(villager: Villager) -> bool:
	if not wants_gear(villager) or not _sim.shops.has_ware(BuildingTypes.ARMORY):
		return false
	var spare := spare_of(villager)
	var price := gear_price(villager)
	return spare < price and spare >= price * SAVING


## เงินที่ฮีโร่กันไว้ซื้อเกราะ ไม่เอาไปรวมแต่งบ้าน
func gear_fund(villager: Villager) -> int:
	return mini(gear_price(villager) + HERO_KEEP, villager.purse) if Heroes.is_hero(villager) and wants_gear(villager) and _sim.shops.has_ware(BuildingTypes.ARMORY) else 0


## จ่ายเงินแล้วที่ร้าน เรียกจาก Shops
func put_on(villager: Villager) -> void:
	villager.gear += 1
	_sim.memories.record(villager, Memories.Kind.GEARED, GEAR_NAMES[villager.gear])
	geared.emit(villager)


## ตัวเลขเกราะที่เห็นบนหน้าคน เสื้อขนนับเป็นหนึ่ง
static func armor_of(villager: Villager) -> int:
	return villager.gear + int(villager.has_coat)


## คลังมีหนังขนพอทำเสื้อให้คนนี้ คนที่ต้องสู้ได้ก่อน
func wants_coat(villager: Villager) -> bool:
	return enabled and not villager.has_coat and _sim.town.stock.amount(Goods.Kind.PELT) >= COAT_PELTS * (1 if is_fighter(villager) else 2)


func put_on_coat(villager: Villager) -> void:
	_sim.town.stock.spend({Goods.Kind.PELT: COAT_PELTS})
	villager.has_coat = true
	_sim.memories.record(villager, Memories.Kind.GEARED, COAT_NAME)
	coated.emit(villager)


## เมืองที่เก่งขึ้นเจอศัตรูมากขึ้นตามไปบางส่วน การลงทุนยังได้เปรียบเสมอ 1 คือเท่าเดิม
func renown() -> float:
	if not enabled:
		return 1.0
	var plain := 0.0
	var real := 0.0
	for villager in _sim.villagers:
		var edge := Heroes.strike_of(villager)
		var damage := Battle.damage_of(villager)
		plain += damage / edge
		real += damage / resist_of(villager)
	return clampf(1.0 + (real / plain - 1.0) * RENOWN, 1.0, MOST_RENOWN) if plain > 0.0 else 1.0


## โดนตีหนึ่งหน่วยเจ็บจริงเท่าใด จากเกราะ การหลบ และความอึด
static func resist_of(villager: Villager) -> float:
	return GEAR_TOUGH[villager.gear] * (COAT_TOUGH if villager.has_coat else 1.0) * (1.0 - DODGE * villager.stat(Stat.AGILITY)) / (1.0 + TOUGH * villager.stat(Stat.VIGOR))


# ===== จานพิเศษ

## จานที่คนนี้จะสั่ง -1 ถ้าไม่มีเงิน ไม่อยากได้ หรือคลังไม่มีของ
func dish_for(villager: Villager) -> int:
	if not enabled or villager.boost != -1 or is_saving(villager):
		return -1
	var focus := focus_of(villager)
	# คนอยากเก่งกินก่อนไปฝึก จึงต้องเหลือพอจ่ายค่าฝึกด้วย
	if spare_of(villager) < (DISH_PRICE + fee_of(villager, focus) if wants_to_grow(villager) else TREAT_SELF):
		return -1
	if has_dish(focus):
		return focus
	for stat: int in Stat.values():
		if has_dish(stat as Stat):
			return stat
	return -1


## คลังมีของพอทำจานนี้โดยไม่แย่งมื้อปกติ
func has_dish(stat: Stat) -> bool:
	var kind := DISH_USES[stat]
	return _sim.town.stock.amount(kind) > _sim.town.stock.low_target(kind) / 2


func serve(villager: Villager, stat: Stat) -> void:
	_sim.town.stock.spend({DISH_USES[stat]: 1})
	villager.purse -= DISH_PRICE
	_sim.shops.take_coins(BuildingTypes.KITCHEN, villager, DISH_PRICE)
	villager.boost = stat
	villager.boost_left = BOOST_DAYS * Simulation.DAY_SECONDS
	_sim.memories.record(villager, Memories.Kind.FINE_MEAL, DISHES[stat])


# ===== โรงเตี๊ยมดูแลใจ โรงหมอดูแลกาย

## คนที่ไม่สบายใจจ่ายเพิ่มให้ได้โต๊ะดี เพลงเพราะ และน้ำอุ่น เรียกจาก Tavern
func pamper(villager: Villager) -> void:
	if not enabled or villager.mood >= PAMPER_MOOD or spare_of(villager) < PAMPER_PRICE:
		return
	villager.purse -= PAMPER_PRICE
	_sim.shops.take_coins(BuildingTypes.TAVERN, villager, PAMPER_PRICE)
	villager.tiredness = maxf(villager.tiredness - PAMPER_REST, 0.0)
	_sim.memories.record(villager, Memories.Kind.RELAXED)


func nurses() -> int:
	return _sim.shops.staff_of(BuildingTypes.INFIRMARY).size() if _sim.shops.enabled else 0


## คนเจ็บที่นอนพักอยู่ได้รับการดูแล เรียกจาก Battle
func ward_pace() -> float:
	return WARD if enabled and nurses() > 0 else 1.0


func _seek_care(villager: Villager, hour: float) -> bool:
	if hour < CARE_HOURS.x or hour >= CARE_HOURS.y:
		return false
	var is_hurt := villager.health < Battle.HEALED
	var is_weary: bool = villager.tiredness >= WEARY and spare_of(villager) >= CARE_PRICE and _rested.get(villager.id, -1) != _sim.day()
	if not is_hurt and not is_weary or nurses() == 0:
		return false
	var busy := _sim.villagers.filter(func(other: Villager) -> bool:
		return other != villager and other.task in Sickness.TASKS and is_infirmary(other.work_building)).size()
	return busy < nurses() * PATIENTS and _sim.shops.go_near(villager, BuildingTypes.INFIRMARY, Villager.Task.GO_TO_CARE, CARE_SECONDS)


func is_infirmary(id: int) -> bool:
	var place: Building = _sim.town.buildings.get(id)
	return place != null and place.type == BuildingTypes.INFIRMARY


## ดูแลเสร็จแล้ว จ่ายเท่าที่มี คนไม่มีเงินรักษาฟรี เรียกจาก Sickness
func treat(villager: Villager) -> void:
	if nurses() == 0:
		return
	var price := mini(CARE_PRICE, maxi(villager.purse, 0))
	villager.purse -= price
	if price > 0:
		_sim.shops.take_coins(BuildingTypes.INFIRMARY, villager, price)
	villager.health = minf(villager.health + (_sim.medicine.heal_of(villager) if _sim.medicine.enabled else CARE_HEAL), 1.0)
	villager.tiredness = maxf(villager.tiredness - CARE_REST, 0.0)
	_rested[villager.id] = _sim.day()
	_sim.memories.record(villager, Memories.Kind.NURSED)
	treated.emit(villager)


# ===== คุณภาพชีวิต

## 0 ถึง 1 คิดจากบ้าน อาหาร และบริการที่ได้จริงช่วงหลัง
func quality_of(villager: Villager) -> float:
	var life := life_of(villager)
	return minf(life.home + life.food + life.care, 1.0)


func life_of(villager: Villager) -> Dictionary[String, float]:
	var home: Building = _sim.town.buildings.get(villager.home)
	var shelter := 0.0
	if home and home.type == BuildingTypes.COTTAGE:
		shelter = TENT_LIFE if home.is_tent else HOME_LIFE[mini(home.tier, HOME_LIFE.size() - 1)]
	var food := FOOD_LIFE * (float(_had(villager, Memories.Kind.VARIED_MEAL)) + float(_had(villager, Memories.Kind.FINE_MEAL)))
	var care := 0.0
	for kind: Memories.Kind in [Memories.Kind.RELAXED, Memories.Kind.NURSED, Memories.Kind.TAVERN_NIGHT, Memories.Kind.THEATER_NIGHT]:
		care += CARE_LIFE * float(_had(villager, kind))
	return {"home": shelter, "food": food, "care": minf(care, MOST_CARE)}


func _had(villager: Villager, kind: Memories.Kind) -> bool:
	return villager.memories.any(func(memory: Dictionary) -> bool:
		return memory.kind == kind and (_sim.ticks - memory.tick) * Simulation.STEP < LIFE_DAYS * Simulation.DAY_SECONDS)


## วันนี้มาฝึกแล้วกี่คน
func trained_today() -> int:
	return _trained.values().count(_sim.day())


func to_data() -> Dictionary:
	return {"enabled": enabled, "sparring": _sparring.keys(), "trained": _trained.duplicate(), "rested": _rested.duplicate()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_trained.assign(data.get("trained", {}))
	_rested.assign(data.get("rested", {}))
	for id: int in data.get("sparring", []):
		_sparring[id] = true


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Minds
func _luck(villager: Villager, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, villager.id, salt)) % 10007) / 10007.0
