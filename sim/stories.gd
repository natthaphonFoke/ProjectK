class_name Stories
extends RefCounted
## เหตุการณ์ที่ให้ผู้เล่นเลือกหนึ่งในสองทาง ไม่มีทางไหนผิด แต่ผลต่างกัน
## ไม่ตอบภายในเวลา เมืองเลือกทางที่ไม่ต้องจ่ายอะไรเอง

signal came
signal ended(kind: Kind, choice: int, result: String)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { HUNGRY_TOWN, GUARD_TOWN, REFUGEES, FEVER, FOREST_SPIRIT, BARD, TEACHER, QUARREL, TOLL, OGRE, OLD_MAP, BROKEN_CART,
	GOOD_HARVEST, FALLEN_STAR }

const TITLES: Array[String] = ["เมืองข้างเคียงขาดอาหาร", "คำขอจากเมืองข้างเคียง", "ผู้ลี้ภัย", "ไข้ในเมือง", "แสงในป่า", "นักดนตรีพเนจร",
	"ครูช่างพเนจร", "ทะเลาะกัน", "โจรเรียกค่าผ่านทาง", "รอยเท้ายักษ์", "แผนที่เก่า", "เกวียนล้อหัก", "ปีนี้ผลผลิตดี", "ดาวตก"]
const TEXTS: Array[String] = [
	"ม้าเร็วจาก{place}มาถึง ที่นั่นแล้งมานาน คนกำลังอด พวกเขาขอ{goods} {amount}",
	"{place}กลัวโจรจะบุก อยากจ้างคนคุ้มกันแต่เงินไม่พอ พวกเขาขอยืม {coins} เหรียญ",
	"สามคนจากหมู่บ้านที่ไฟไหม้เดินมาถึงขอบเมือง ถามว่าขออยู่ด้วยได้ไหม",
	"{names} ตัวร้อนมาตั้งแต่เช้า ชาวบ้านเริ่มกังวล",
	"คนตัดไม้เห็นแสงลอยอยู่กลางป่า คนเฒ่าคนแก่ว่าภูตป่าเศร้าที่ต้นไม้หายไป",
	"นักดนตรีคณะหนึ่งผ่านมา ถ้าให้ค่าเหนื่อย คืนนี้จะเล่นให้ทั้งเมืองฟัง",
	"ช่างเฒ่าคนหนึ่งเดินทางสอนการใช้{skill} อยู่ได้แค่วันนี้วันเดียว",
	"{a} กับ {b} เถียงกันเสียงดังจนทั้งลานหยุดฟัง ต่างคนต่างว่าตัวเองถูก",
	"โจรกลุ่มหนึ่งดักอยู่หน้าเมือง ให้จ่าย {coins} เหรียญ ไม่อย่างนั้นจะบุกเดี๋ยวนี้",
	"มีรอยเท้ายักษ์ใหม่ๆ ห่างเมืองไปไม่ไกล มันกำลังหิว และกำลังมาทางนี้",
	"เด็กเลี้ยงแกะขุดเจอแผนที่เก่า มีกากบาทอยู่ในป่าใกล้เมือง",
	"พ่อค้าจาก{place}ติดอยู่นอกเมือง ล้อเกวียนหัก เขาขอไม้ {amount} ไปซ่อม",
	"ไร่ให้ผลมากกว่าทุกปี ชาวไร่ถามว่าจะเอาไปทำอะไรดี",
	"เมื่อคืนมีดาวตกกลางทุ่ง เศษดาวยังส่องแสงอ่อนๆ อยู่เลย",
]
## ชื่อปุ่มและผลที่จะได้ของแต่ละทาง
const CHOICES: Array[Array] = [
	[["ส่งอาหารไปช่วย", "ไมตรีดีขึ้นมาก ชาวเมืองภูมิใจ"], ["บอกว่าเราก็ไม่พอ", "ไมตรีลดลงเล็กน้อย"]],
	[["ให้ยืมเงิน", "ไมตรีดีขึ้นมาก เมืองเป็นที่รู้จัก"], ["ปฏิเสธ", "ไมตรีลดลงเล็กน้อย"]],
	[["รับไว้ทั้งสามคน", "ได้คนเพิ่ม 3 คน อาจต้องนอนศาลากลางไปก่อน"], ["บอกทางไปเมืองอื่น", "ชาวเมืองบางคนไม่สบายใจ"]],
	[["ต้มยาและให้พัก", "หายดี และรู้สึกว่าเมืองดูแล"], ["ให้ทำงานต่อ", "อาการแย่ลงและน้อยใจ"]],
	[["เอาของไปถวาย", "ป่าที่ตัดไปบางส่วนกลับมาทันที"], ["ปล่อยไว้", "ไม่มีอะไรเกิดขึ้น"]],
	[["จ้างเล่นคืนนี้", "จัดงานเทศกาลเย็นนี้"], ["ชวนนั่งที่กองไฟ", "บางคนได้ฟังเพลงเพราะๆ"]],
	[["จ้างสอน", "ห้าคนเก่ง{skill}ขึ้นสองระดับ"], ["ขอบคุณแล้วลากัน", "ไม่มีอะไรเกิดขึ้น"]],
	[["เลี้ยงเอลแล้วให้คุยกัน", "สองคนกลับมาดีกัน"], ["ตัดสินให้ {a} ถูก", "{a} พอใจ แต่ {b} เสียใจ"]],
	[["จ่ายให้จบๆ", "โจรไม่มายุ่งอีก 2 วัน"], ["ไม่จ่าย", "โจรบุกทันที"]],
	[["วางอาหารล่อไปทางอื่น", "ยักษ์ไม่เข้าเมือง"], ["เตรียมสู้", "ยักษ์ 1 ตัวมาถึงในไม่ช้า"]],
	[["ตามรอยไปขุดดู", "น่าจะเจอ ได้ราว 100 เหรียญ ถ้าไม่เจออาจเจ็บตัวกลับมา"], ["ขายแผนที่", "ได้ {coins} เหรียญแน่นอน"]],
	[["ให้ไม้ไปซ่อม", "ไมตรีดีขึ้น และได้เหรียญตอบแทน"], ["ปล่อยเขาจัดการเอง", "ไม่มีอะไรเกิดขึ้น"]],
	[["ฉลองกันทั้งเมือง", "จัดงานเทศกาลเย็นนี้"], ["เก็บเข้าคลัง", "ได้พืชผล {amount}"]],
	[["ตั้งไว้กลางเมือง", "ทุกคนมีความสุขขึ้นหลายวัน"], ["ขายให้พ่อค้า", "ได้ {coins} เหรียญ"]],
]
const RESULTS: Array[Array] = [
	["{place}จะไม่ลืมน้ำใจครั้งนี้", "คนจาก{place}กลับไปมือเปล่า"],
	["{place}จ้างคนคุ้มกันได้ทันเวลา", "{place}ต้องหาทางเอง"],
	["{names} มาอยู่กับเราแล้ว", "ทั้งสามคนเดินต่อไปตามถนน"],
	["{names} หายดีแล้ว", "{names} อาการแย่ลง"],
	["เช้านี้ป่ากลับมาเขียวกว่าเดิม", "แสงในป่าค่อยๆ หายไป"],
	["เย็นนี้มีงานที่ลานกลางเมือง", "เสียงเพลงดังรอบกองไฟเบาๆ"],
	["{names} ได้วิชาจากครูช่าง", "ครูช่างเดินทางต่อ"],
	["{a} กับ {b} หัวเราะด้วยกันแล้ว", "{b} เดินหนีไปคนเดียว"],
	["โจรรับเงินแล้วหายเข้าป่าไป", "โจรชักอาวุธแล้ว!"],
	["ยักษ์อิ่มแล้วเดินกลับถ้ำ", "ยักษ์กำลังมา!"],
	["", "ได้ {coins} เหรียญจากแผนที่"],
	["เกวียนวิ่งได้อีกครั้ง พ่อค้าให้ {coins} เหรียญ", "พ่อค้านั่งซ่อมล้ออยู่ทั้งวัน"],
	["เย็นนี้มีงานฉลองที่ลานกลางเมือง", "ยุ้งฉางเต็มแน่น"],
	["เศษดาวส่องแสงอยู่กลางเมือง", "ได้ {coins} เหรียญจากเศษดาว"],
]
## ทางที่เมืองเลือกเองเมื่อไม่มีใครตอบ ต้องไม่ต้องจ่ายอะไร
const DEFAULT := 1
## วินาทีที่รอคำตอบ
const PATIENCE := 100.0
const FIRST_DAY := 2
const HOURS := Vector2(9.0, 15.5)
## มาอีกหลังจากนี้กี่วัน
const GAP := Vector2i(1, 2)
## ไม่ซ้ำกับกี่เรื่องล่าสุด
const NO_REPEAT := 6
const HELP_FRIENDSHIP := 0.2
const REFUSE_FRIENDSHIP := -0.06
const REFUGEES := 3
const FEVER_HURT := 0.35
const TREES := 14
const PUPILS := 5
const TRUCE_DAYS := 2.0
const TREASURE_CHANCE := 0.6
const TREASURE := 110
const HARVEST := 60

## ปิดได้สำหรับชุดทดสอบเรื่องอื่น
var enabled := true
## เรื่องที่รอคำตอบ ว่างถ้าไม่มี มี kind place people goods amount coins skill time_left
var pending := {}
var next_tick := 0
var _recent: Array[int] = []
var _sim: Simulation
var _rng: RandomNumberGenerator


func _init(sim: Simulation, rng: RandomNumberGenerator) -> void:
	_sim = sim
	_rng = rng
	next_tick = Raids.tick_of(FIRST_DAY, HOURS.x + 2.0)


func tick(now: int, delta: float) -> void:
	if not pending.is_empty():
		pending.time_left -= delta * _sim.attention.pace(Attention.Topic.STORY, PATIENCE)
		if pending.time_left <= 0.0:
			choose(DEFAULT)
	elif enabled and now >= next_tick and _sim.raids.is_calm() and _sim.duels.state != Duels.State.ASKING:
		var possible: Array[int] = []
		for kind: int in Kind.values():
			if kind not in _recent and can_happen(kind as Kind):
				possible.append(kind)
		if possible.is_empty():
			next_tick = now + roundi(60.0 / Simulation.STEP)
		else:
			start(possible[_rng.randi_range(0, possible.size() - 1)] as Kind)


func can_happen(kind: Kind) -> bool:
	var people := _sim.villagers.size()
	var stock := _sim.town.stock
	var day := _sim.day()
	match kind:
		Kind.HUNGRY_TOWN:
			return people >= 12 and stock.amount(_most_food()) >= 50
		Kind.GUARD_TOWN:
			return _sim.trade.coins >= 40
		Kind.REFUGEES:
			return day >= 3 and stock.food() >= people * 3 and _sim.migration.applicant == null
		Kind.FEVER:
			return people >= 12
		Kind.FOREST_SPIRIT:
			return _sim.regrowth.count() >= 8
		Kind.BARD:
			return people >= 12 and _sim.trade.coins >= 20 and _sim.festival.on_day == 0
		Kind.TEACHER:
			return people >= 12 and _sim.trade.coins >= 30
		Kind.QUARREL:
			return people >= 10
		Kind.TOLL:
			return day >= 4 and people >= 16 and not _sim.raids.peaceful and _sim.region.sends(Foe.Kind.BANDIT, _sim.ticks)
		Kind.OGRE:
			return day >= 6 and people >= 30 and not _sim.raids.peaceful and _sim.region.sends(Foe.Kind.OGRE, _sim.ticks)
		Kind.OLD_MAP, Kind.FALLEN_STAR:
			return people >= 10
		Kind.BROKEN_CART:
			return people >= 10 and _sim.trade.state == Trade.State.AWAY
		Kind.GOOD_HARVEST:
			return _sim.festival.on_day == 0 and _sim.town.buildings.values().any(
				func(building: Building) -> bool: return building.type == BuildingTypes.FARM and building.connected)
	return false


## เริ่มเรื่องนั้นทันที ใช้ตอนถึงเวลาและในชุดทดสอบ
func start(kind: Kind) -> void:
	var town := _sim.town
	pending = {"kind": kind, "place": Region.TOWNS[_rng.randi_range(0, Region.TOWNS.size() - 1)], "people": [], "goods": -1, "amount": 0,
		"coins": 0, "skill": 0, "time_left": PATIENCE}
	match kind:
		Kind.HUNGRY_TOWN:
			_ask_for(_most_food(), 20 + _sim.villagers.size() / 20 * 10)
		Kind.GUARD_TOWN:
			pending.coins = 40
		Kind.FEVER:
			_ask_for(Goods.Kind.CROPS, 15)
			_pick_people(3)
		Kind.FOREST_SPIRIT:
			_ask_for(Goods.Kind.ALE if town.stock.amount(Goods.Kind.ALE) >= 5 else Goods.Kind.CROPS, 5)
		Kind.BARD:
			pending.coins = 20
		Kind.TEACHER:
			pending.coins = 30
			pending.skill = _rng.randi_range(0, (Skills.Kind.size() if Crafts.has_workshop(town) else Skills.GATHERING) - 1)
			_pick_people(PUPILS)
		Kind.QUARREL:
			_ask_for(Goods.Kind.ALE if town.stock.amount(Goods.Kind.ALE) >= 2 else Goods.Kind.CROPS, 2)
			_pick_rivals()
		Kind.TOLL:
			pending.coins = 25 + _sim.villagers.size() / 2
		Kind.OGRE:
			_ask_for(_most_food(), 40)
		Kind.OLD_MAP:
			pending.coins = 35
			_pick_people(2)
		Kind.BROKEN_CART:
			_ask_for(Goods.Kind.WOOD, 15)
			pending.coins = 25
		Kind.GOOD_HARVEST:
			pending.amount = HARVEST
		Kind.FALLEN_STAR:
			pending.coins = 60
	_recent.append(kind)
	if _recent.size() > NO_REPEAT:
		_recent.pop_front()
	came.emit()


## ของและเหรียญที่ต้องจ่ายถ้าเลือกทางแรก ทางที่สองไม่ต้องจ่าย
func cost() -> Dictionary[int, int]:
	if pending.goods == -1:
		return {} as Dictionary[int, int]
	return {pending.goods: pending.amount} as Dictionary[int, int]


func coin_cost() -> int:
	return pending.coins if pending.kind in [Kind.GUARD_TOWN, Kind.BARD, Kind.TEACHER, Kind.TOLL] else 0


func can_choose(choice: int) -> bool:
	if pending.is_empty():
		return false
	return choice == DEFAULT or (_sim.town.stock.missing(cost()).is_empty() and _sim.trade.coins >= coin_cost())


## คืน false ถ้าเลือกไม่ได้
func choose(choice: int) -> bool:
	if not can_choose(choice):
		return false
	if choice == 0:
		_sim.town.stock.spend(cost())
		_sim.trade.earn(-coin_cost())
	var story := pending
	var result: String = _apply(story, choice)
	if result.is_empty():
		result = fill(RESULTS[story.kind][choice], story)
	pending = {}
	next_tick = Raids.tick_of(_sim.day() + _rng.randi_range(GAP.x, GAP.y), _rng.randf_range(HOURS.x, HOURS.y))
	_sim.chronicle.add(Chronicle.Kind.STORY, "%s: %s" % [TITLES[story.kind], result])
	ended.emit(story.kind, choice, result)
	return true


## เติมชื่อคนและจำนวนลงในข้อความ
func fill(text: String, story := pending) -> String:
	var people := _people(story)
	return text.format({
		"place": Region.NAMES[story.place], "goods": Goods.NAMES[story.goods] if story.goods != -1 else "", "amount": story.amount,
		"coins": story.coins, "skill": Skills.NAMES[story.skill], "names": " ".join(people.map(func(who: Villager) -> String: return who.name)),
		"a": people[0].name if people.size() > 0 else "", "b": people[1].name if people.size() > 1 else "",
	})


func to_data() -> Dictionary:
	return {"enabled": enabled, "pending": pending.duplicate(true), "next_tick": next_tick, "recent": _recent.duplicate()}


## ไฟล์ที่บันทึกก่อนมีเหตุการณ์ จะเจอเรื่องแรกในวันถัดไป
func load_data(data: Dictionary, now: int) -> void:
	if data.is_empty():
		next_tick = maxi(next_tick, Raids.tick_of(Simulation.day_at(now) + 1, HOURS.x + 1.0))
		return
	enabled = data.enabled
	pending = data.pending.duplicate(true)
	next_tick = data.next_tick
	_recent.assign(data.recent)


## ผลของแต่ละทาง คืนข้อความถ้าไม่ใช้ข้อความปกติ
func _apply(story: Dictionary, choice: int) -> String:
	var people := _people(story)
	var everyone := _sim.villagers
	var is_first := choice == 0
	match story.kind:
		Kind.HUNGRY_TOWN, Kind.GUARD_TOWN:
			_sim.region.befriend(story.place, HELP_FRIENDSHIP if is_first else REFUSE_FRIENDSHIP)
			if is_first:
				_remember(everyone, Memories.Kind.KIND_TOWN, Region.NAMES[story.place])
				_sim.heroes.fame += int(story.kind == Kind.GUARD_TOWN)
		Kind.REFUGEES:
			if is_first:
				var names: Array[String] = []
				for i in REFUGEES:
					names.append(_sim.take_in().name)
				return RESULTS[story.kind][0].format({"names": " ".join(names)})
			_remember(everyone.filter(func(who: Villager) -> bool: return Traits.Kind.KIND in who.traits), Memories.Kind.TURNED_AWAY)
		Kind.FEVER:
			for who in people:
				if is_first:
					_sim.memories.record(who, Memories.Kind.NURSED)
				else:
					who.health = maxf(who.health - FEVER_HURT, 0.15)
					_sim.memories.record(who, Memories.Kind.WORKED_SICK)
		Kind.FOREST_SPIRIT:
			if is_first:
				_sim.regrowth.bless(TREES)
				_remember(everyone, Memories.Kind.WONDER)
		Kind.BARD, Kind.GOOD_HARVEST:
			if is_first:
				_sim.festival.plan(_sim.day(), _sim.hour())
			elif story.kind == Kind.BARD:
				_remember(everyone.slice(0, 6), Memories.Kind.SANG)
			else:
				_sim.town.stock.add(Goods.Kind.CROPS, story.amount)
		Kind.TEACHER:
			if is_first:
				for who in people:
					var level := mini(who.skill_level(story.skill) + 2, Skills.MAX_LEVEL)
					who.practice[story.skill] = maxi(who.practice.get(story.skill, 0), Skills.rounds_for(level))
					_sim.memories.record(who, Memories.Kind.LEARNED, Skills.NAMES[story.skill])
		Kind.QUARREL:
			if people.size() == 2:
				_sim.bonds.bring_closer(people[0], people[1], 0.45 if is_first else -0.2)
				if is_first:
					_remember(people, Memories.Kind.MADE_UP)
				else:
					_sim.memories.record(people[0], Memories.Kind.FAIR)
					_sim.memories.record(people[1], Memories.Kind.UNFAIR)
		Kind.TOLL:
			if is_first:
				_sim.region.calm(Region.Place.RED_CAMP, _sim.ticks, TRUCE_DAYS)
			else:
				_sim.raids.send(Foe.Kind.BANDIT, clampi(everyone.size() / 8, 2, 6))
		Kind.OGRE:
			if not is_first:
				_sim.raids.send(Foe.Kind.OGRE, 1)
		Kind.OLD_MAP:
			if not is_first:
				_sim.trade.earn(story.coins)
			elif _rng.randf() < TREASURE_CHANCE:
				_sim.trade.earn(TREASURE)
				_remember(people, Memories.Kind.TREASURE)
				return fill("{names} ขุดเจอหีบสมบัติ ได้ %d เหรียญ!" % TREASURE, story)
			else:
				for who in people:
					who.health = maxf(who.health - FEVER_HURT, 0.15)
				return fill("{names} กลับมามือเปล่า แถมตกหลุมจนถลอก", story)
		Kind.BROKEN_CART:
			if is_first:
				_sim.region.befriend(story.place, 0.12)
				_sim.trade.earn(story.coins)
		Kind.FALLEN_STAR:
			if is_first:
				_remember(everyone, Memories.Kind.WONDER)
			else:
				_sim.trade.earn(story.coins)
	return ""


func _remember(people: Array[Villager], kind: Memories.Kind, who := "") -> void:
	for villager in people:
		_sim.memories.record(villager, kind, who)


func _ask_for(goods: int, amount: int) -> void:
	pending.goods = goods
	pending.amount = amount


func _most_food() -> int:
	var best: int = Goods.FOODS[0]
	for kind in Goods.FOODS:
		if _sim.town.stock.amount(kind) > _sim.town.stock.amount(best):
			best = kind
	return best


func _pick_people(count: int) -> void:
	var pool := _sim.villagers.filter(func(who: Villager) -> bool: return Battle.is_target(who) and who.health > 0.6)
	while pending.people.size() < count and not pool.is_empty():
		pending.people.append(pool.pop_at(_rng.randi_range(0, pool.size() - 1)).id)


## สองคนที่ไม่ถูกกันที่สุด
func _pick_rivals() -> void:
	var worst := INF
	for i in _sim.villagers.size():
		for j in range(i + 1, _sim.villagers.size()):
			var bond := _sim.bonds.between(_sim.villagers[i], _sim.villagers[j])
			if bond < worst:
				worst = bond
				pending.people = [_sim.villagers[i].id, _sim.villagers[j].id]


## คนในเรื่องที่ยังอยู่ในเมือง
func _people(story: Dictionary) -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return who.id in story.people)
