class_name Memories
extends RefCounted
## ความทรงจำและอารมณ์: เรื่องที่เจอทำให้สุขหรือเศร้า แล้วค่อยๆ จาง เรื่องสำคัญจำไว้ตลอดแม้หายเศร้าแล้ว
## อารมณ์อยู่ระหว่าง 0 ทุกข์ใจ ถึง 1 มีความสุข

## บันทึกเรื่องใหม่ ใช้แสดงภาพเหนือหัว
signal recorded(villager: Villager, kind: Kind)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { FOUNDED, ARRIVED, NEW_HOME, LOST_HOME, SHARED_MEAL, COOKED, SANG, WENT_HUNGRY, NEARLY_STARVED,
	LOST_NEIGHBOR, SAD_NEWS, MASTERED, KEPT_WATCH, SLEPT_ROUGH,
	LOST_FRIEND, MADE_FRIEND, QUARREL, MOVED_AWAY, BUILT, COLD_NIGHT,
	GARDENED, WENT_FISHING,
	FOUGHT, WOUNDED, FELL, RESCUED, SAVED_LIFE, FELLED, WON, RAIDED, ROBBED,
	BECAME_HERO, PROUD_OF, TAUGHT_BY, FRESH_BREAD, TAVERN_NIGHT,
	FESTIVAL, KIND_TOWN, TURNED_AWAY, NURSED, WORKED_SICK, WONDER, LEARNED, MADE_UP, FAIR, UNFAIR, TREASURE,
	NEW_ERA, CASTLE, SAT_BY_FOUNTAIN, FIRST_SNOW, SPRING_CAME, SAT_ON_BENCH, STARGAZED,
	UNPAID, FED_IDLER, SCOLDED, TURNED_OVER, OWN_SHOP, SAVED_UP, BOUGHT, TALKED, VARIED_MEAL, THEATER_NIGHT,
	APPRENTICED, BECAME_MASTER, PROUD_OF_PUPIL, LEFT_HOME, FOUGHT_FIRE,
	ATE_SOUP, NUDGED, CHAMPION, HEARD, FINE_MEAL, RELAXED, GEARED, DISCOVERED, SIPPED,
	JOINED_GUILD, RANKED, DUEL_WON, DUEL_LOST, WATCHED_DUEL }

const TEXTS: Array[String] = [
	"ร่วมก่อตั้งหมู่บ้าน", "ย้ายมาอยู่ที่นี่", "ได้บ้านเป็นของตัวเอง", "เสียบ้านไป",
	"กินข้าวกับเพื่อนบ้าน", "ทำอาหารเลี้ยงเพื่อนบ้าน", "ร้องเพลงรอบกองไฟ", "ต้องอดข้าว", "เกือบอดตาย",
	"%s เพื่อนบ้านจากไป", "%s คนร่วมหมู่บ้านจากไป", "ชำนาญการใช้%s", "เฝ้ายามให้หมู่บ้าน", "ต้องนอนกลางแจ้ง",
	"%s เพื่อนรักจากไป", "ได้เป็นเพื่อนกับ%s", "ไม่ถูกกับ%s", "%s เพื่อนย้ายออกไป",
	"ช่วยสร้าง%s", "บ้านหนาวเพราะไม่มีฟืน", "ดูแลสวนหน้าบ้าน", "ไปตกปลา",
	"สู้กับ%s", "ถูก%sทำร้าย", "บาดเจ็บสาหัสจาก%s", "%s ช่วยชีวิตไว้", "ช่วยชีวิต %s ไว้", "ล้ม%sได้",
	"หมู่บ้านไล่%sไปได้", "%sบุกหมู่บ้าน", "ของในคลังถูกขโมย",
	"กลายเป็น%sของหมู่บ้าน", "ภูมิใจที่ %s เป็นฮีโร่", "ได้เรียนกับ %s", "ได้กินขนมปังอบใหม่", "ไปนั่งเล่นที่โรงเตี๊ยม",
	"ไปงานเทศกาล", "เมืองเราช่วย%s", "คนลำบากถูกไล่ไปที่อื่น", "มีคนดูแลตอนไม่สบาย", "ไม่สบายแต่ต้องทำงาน", "ได้เห็นสิ่งมหัศจรรย์",
	"ได้เรียนใช้%sกับครูช่าง", "คืนดีกับเพื่อน", "ได้รับความเป็นธรรม", "ไม่ได้รับความเป็นธรรม", "ขุดเจอสมบัติ",
	"ได้เห็นที่นี่เติบโตเป็น%s", "ได้ร่วมสร้างปราสาทของนคร", "นั่งเล่นริมน้ำพุ",
	"ได้เห็นหิมะแรกของปี", "ดอกไม้บานอีกครั้งหลังหนาวยาว", "นั่งเล่นบนม้านั่งในเมือง", "ดูฝนดาวตกด้วยกัน",
	"ทำงานแล้วไม่ได้ค่าจ้าง", "%s ไม่ช่วยงานแต่กินของทุกคน", "%s ว่าเรื่องไม่ช่วยงาน", "ลุกมาช่วยงานจนเพื่อนบ้านยอมรับ", "ได้เปิด%sเป็นของตัวเอง", "เก็บเงินแต่งบ้านจนงาม", "ได้ซื้อ%sด้วยเงินตัวเอง", "ผู้นำเมืองแวะมาคุยด้วย", "ได้กินอาหารหลากหลาย", "ไปชมการแสดงที่โรงละคร",
	"ฝากตัวเป็นศิษย์ของ %s", "ฝึกจนเป็น%s", "ภูมิใจที่ %s ลูกศิษย์ได้ดี", "ทิ้งเมือง%sมาตั้งต้นใหม่ด้วยกัน", "ช่วยกันดับไฟไหม้",
	"เงินหมด ได้กินแค่ข้าวต้มหม้อรวม", "%s เรียกให้ลุกไปช่วยงาน", "เป็นยอดนักสู้ในศึก%s", "ที่เคยบ่นไว้ ตอนนี้มี%sแล้ว",
	"ได้กิน%sจานพิเศษ", "ได้คลายเครียดที่โรงเตี๊ยม", "ได้ใส่%sของตัวเอง",
	"คิดค้น%sได้สำเร็จ", "%sช่วยไว้ตอนเจ็บหนัก",
	"เข้ากิลด์นักผจญภัย", "ได้%sของกิลด์", "ดวลชนะ %s", "แพ้ดวลให้ %s", "ไปเชียร์คู่ดวล",
]
## ผลต่ออารมณ์ตอนเพิ่งเกิด
const EFFECT: Array[float] = [0.10, 0.15, 0.25, -0.30, 0.10, 0.08, 0.15, -0.20, -0.35, -0.30, -0.12, 0.30, 0.10, -0.15,
	-0.50, 0.20, -0.10, -0.20, 0.10, -0.15, 0.05, 0.07,
	0.10, -0.15, -0.25, 0.35, 0.30, 0.20, 0.12, -0.12, -0.08,
	0.40, 0.12, 0.08, 0.06, 0.12,
	0.25, 0.08, -0.08, 0.12, -0.15, 0.10, 0.10, 0.12, 0.12, -0.20, 0.25,
	0.25, 0.35, 0.07, 0.08, 0.10, 0.07, 0.15,
	-0.08, -0.04, -0.10, 0.15, 0.25, 0.25, 0.06, 0.10, 0.07, 0.14,
	0.20, 0.40, 0.20, -0.08, 0.14,
	-0.06, -0.04, 0.30, 0.10,
	0.10, 0.14, 0.18, 0.30, 0.06,
	0.12, 0.20, 0.28, -0.06, 0.08]
## กี่วันจึงหมดผล
const DAYS: Array[float] = [2.0, 2.0, 3.0, 3.0, 1.0, 1.0, 1.0, 2.0, 4.0, 4.0, 2.0, 3.0, 1.0, 1.0,
	6.0, 3.0, 2.0, 3.0, 2.0, 1.0, 1.0, 1.0,
	2.0, 2.0, 3.0, 5.0, 4.0, 3.0, 2.0, 2.0, 1.0,
	6.0, 3.0, 1.5, 1.0, 1.5,
	3.0, 2.0, 1.5, 2.0, 2.0, 3.0, 2.0, 2.0, 2.0, 3.0, 3.0,
	4.0, 6.0, 1.0, 1.0, 1.5, 1.0, 2.0,
	1.0, 1.0, 2.0, 2.0, 3.0, 3.0, 1.0, 1.5, 1.0, 1.5,
	3.0, 6.0, 3.0, 2.0, 2.0,
	1.0, 0.7, 4.0, 2.0,
	1.0, 1.5, 3.0, 5.0, 1.0,
	2.0, 3.0, 4.0, 1.0, 1.0]
## เรื่องสำคัญที่ไม่ลืม
const LASTING: Array[Kind] = [Kind.FOUNDED, Kind.ARRIVED, Kind.NEW_HOME, Kind.LOST_HOME, Kind.NEARLY_STARVED,
	Kind.LOST_NEIGHBOR, Kind.MASTERED, Kind.LOST_FRIEND, Kind.MADE_FRIEND, Kind.MOVED_AWAY,
	Kind.FELL, Kind.RESCUED, Kind.SAVED_LIFE, Kind.FELLED, Kind.BECAME_HERO, Kind.NEW_ERA, Kind.CASTLE,
	Kind.OWN_SHOP, Kind.SAVED_UP, Kind.APPRENTICED, Kind.BECAME_MASTER, Kind.PROUD_OF_PUPIL, Kind.LEFT_HOME, Kind.CHAMPION, Kind.GEARED, Kind.DISCOVERED,
	Kind.JOINED_GUILD, Kind.RANKED, Kind.DUEL_WON, Kind.DUEL_LOST]
## เรื่องที่ได้จากการอยู่กับคนอื่น
const COMPANY: Array[Kind] = [Kind.SHARED_MEAL, Kind.COOKED, Kind.SANG]
const MAX_MEMORIES := 24
## ทักษะถึงระดับเหล่านี้คือเรื่องน่าภูมิใจ
const PROUD_LEVELS: Array[int] = [5, 10]
const MAX_HISTORY := 60
## เรื่องที่ตัดออกจากประวัติก่อนเมื่อยาวเกินไป
const COMMON: Array[Kind] = [Kind.MADE_FRIEND, Kind.MOVED_AWAY, Kind.LOST_NEIGHBOR, Kind.FELLED]
## เรื่องเดิมที่เกิดซ้ำภายในเท่านี้ถือเป็นครั้งเดียวกัน
const SAME_EVENT_TICKS := 400
## อารมณ์ของคนที่ไม่มีเรื่องอะไรเลย
const CALM := 0.6
## ผลน้อยกว่านี้ถือว่าไม่รู้สึก
const FELT := 0.01
## ผลจากสภาพตอนนี้
const HUNGRY_EFFECT := -0.08
const STARVING_EFFECT := -0.3
const TIRED_EFFECT := -0.1
const NO_HOUSE_EFFECT := -0.08
const TENT_EFFECT := -0.03
const LONELY_EFFECT := -0.08
const FINE_HOME_EFFECT := 0.08
## คฤหาสน์ดีกว่าบ้านงามอีกเท่านี้
const GRAND_HOME_EFFECT := 0.05
## อารมณ์เปลี่ยนได้วินาทีละเท่านี้
const CHANGE_SPEED := 0.02
const CHECK_TICKS := 10
## ต่ำกว่านี้คืออยากหาเพื่อนปลอบใจ
const SAD := 0.4
## อารมณ์เต็มที่ทำงานเร็วขึ้นหรือช้าลงได้เท่าใดต่ออารมณ์หนึ่งหน่วย
const WORK_EFFECT := 0.4
const LEVELS: Array[float] = [0.2, 0.4, 0.6, 0.8]
const LEVEL_NAMES: Array[String] = ["ทุกข์ใจ", "เศร้า", "เฉยๆ", "สบายใจ", "มีความสุข"]

## tick ปัจจุบัน ตั้งโดย Simulation
var now := 0
## ค่าจ้างและภาษี ตั้งโดย Simulation
var wages: Wages
## น้ำใช้ในบ้าน ตั้งโดย Simulation
var water: Water
var pollution: Pollution
var _town: Town
var _surroundings: Surroundings


## ความสุขที่บ้านขั้นนี้ให้คนที่อยู่
static func joy_of_tier(tier: int) -> float:
	return FINE_HOME_EFFECT + GRAND_HOME_EFFECT * (tier - 1) if tier > 0 else 0.0


func _init(town: Town, surroundings: Surroundings) -> void:
	_town = town
	_surroundings = surroundings


## who คือชื่อคนหรือสิ่งที่เกี่ยวข้อง
func record(villager: Villager, kind: Kind, who := "") -> void:
	for memory in villager.memories:
		if memory.kind == kind and memory.who == who:
			var is_new: bool = now - memory.tick >= SAME_EVENT_TICKS
			memory.tick = now
			if is_new:
				memory.times += 1
				_write_history(villager, kind, who)
				recorded.emit(villager, kind)
			return
	villager.memories.append({"kind": kind, "who": who, "tick": now, "times": 1})
	if villager.memories.size() > MAX_MEMORIES:
		_forget_one(villager)
	_write_history(villager, kind, who)
	recorded.emit(villager, kind)


## ทำงานครบหนึ่งรอบแล้วเก่งขึ้น ถึงระดับสำคัญแล้วภูมิใจ
func practice(villager: Villager, skill: Skills.Kind) -> void:
	var level := villager.skill_level(skill)
	# คนเก่งและคนที่ถนัดเรียนรู้เร็วกว่า เศษเก็บไว้รวมรอบหน้า
	villager.lesson += Minds.learning_of(villager, skill) * (2.0 if _town.has_school else 1.0)
	villager.practice[skill] = villager.practice.get(skill, 0) + int(villager.lesson)
	villager.lesson -= int(villager.lesson)
	if villager.skill_level(skill) > level and level + 1 in PROUD_LEVELS:
		record(villager, Kind.MASTERED, Skills.NAMES[skill])


## ไฟล์ที่บันทึกก่อนมีประวัติ เริ่มจากเรื่องสำคัญที่ยังจำได้
static func restore_history(villager: Villager) -> void:
	for memory in villager.memories:
		if memory.kind in LASTING:
			villager.history.append({"kind": memory.kind, "who": memory.who, "tick": memory.tick})
	villager.history.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tick < b.tick)


func _write_history(villager: Villager, kind: Kind, who: String) -> void:
	if kind not in LASTING:
		return
	villager.history.append({"kind": kind, "who": who, "tick": now})
	if villager.history.size() > MAX_HISTORY:
		for i in range(1, villager.history.size()):
			if villager.history[i].kind in COMMON:
				villager.history.remove_at(i)
				return
		villager.history.remove_at(1)


## เรียกทุก CHECK_TICKS
func update(villager: Villager) -> void:
	var goal := goal_of(villager)
	villager.memories.assign(villager.memories.filter(func(memory: Dictionary) -> bool:
		return _strength(memory) > 0.0 or memory.kind in LASTING))
	villager.mood = move_toward(villager.mood, clampf(goal, 0.0, 1.0), CHANGE_SPEED * CHECK_TICKS * Simulation.STEP)


## อารมณ์ที่กำลังมุ่งไป เท่ากับ CALM รวมทุกข้อใน causes แต่ไม่สร้างข้อความ เพราะคิดให้ทุกคนทุกวินาที
func goal_of(villager: Villager) -> float:
	var goal := CALM
	for memory in villager.memories:
		# เรื่องเก่าที่จำไว้แต่หมดผลแล้วมีมากที่สุด
		if _strength(memory) > 0.0:
			var effect := _effect(villager, memory)
			if absf(effect) >= FELT:
				goal += effect
	for cause in _conditions(villager):
		goal += cause.effect
	return goal


## ทุกเรื่องที่มีผลต่ออารมณ์ตอนนี้ แรงที่สุดก่อน แต่ละข้อมี text และ effect
func causes(villager: Villager) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for memory in villager.memories:
		var effect := _effect(villager, memory)
		if absf(effect) >= FELT:
			found.append({"text": text(memory), "effect": effect})
	found.append_array(_conditions(villager))
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return absf(a.effect) > absf(b.effect))
	return found


## ผลจากสภาพตอนนี้ของตัวเขาและบ้าน
func _conditions(villager: Villager) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if villager.hunger >= 1.0:
		found.append({"text": "หิวจัด", "effect": STARVING_EFFECT})
	elif villager.hunger >= Needs.HUNGRY:
		found.append({"text": "หิว", "effect": HUNGRY_EFFECT})
	if villager.ill > 0.0:
		found.append({"text": "ไม่สบาย มีคนดูแลอยู่" if villager.care > 0.0 else "ไม่สบาย ยังไม่มีคนดูแล", "effect": Sickness.MOOD * (0.5 if villager.care > 0.0 else 1.0)})
	if villager.tiredness >= 1.0:
		found.append({"text": "เหนื่อยจัด", "effect": TIRED_EFFECT})
	if _town.buildings.has(villager.home) and _town.buildings[villager.home].type != BuildingTypes.COTTAGE:
		found.append({"text": "ยังไม่มีบ้านของตัวเอง", "effect": NO_HOUSE_EFFECT})
	elif _town.buildings.has(villager.home) and _town.buildings[villager.home].is_tent:
		found.append({"text": "ยังนอนในเต็นท์", "effect": TENT_EFFECT})
	elif _town.buildings.has(villager.home) and _town.buildings[villager.home].tier > 0:
		var tier := _town.buildings[villager.home].tier
		found.append({"text": "อยู่%s" % ("คฤหาสน์หรู" if tier > 1 else "บ้านหลังงาม"), "effect": joy_of_tier(tier)})
	for liked: StringName in _surroundings.cheers_of(villager.home):
		found.append({"text": Surroundings.CHEER_NAMES[liked], "effect": Surroundings.CHEER[liked]})
	var beauty := _surroundings.beauty_of(villager.home)
	if beauty > 0.0:
		found.append({"text": "แถวบ้านตกแต่งสวย", "effect": beauty})
	var noise := _surroundings.level_of(villager.home)
	if noise > 0.0:
		found.append({"text": _surroundings.reason_of(villager.home), "effect": Surroundings.MOOD_EFFECT * noise})
	if pollution and pollution.enabled:
		found.append_array(pollution.feelings(villager.home))
	if water and water.is_short(villager.home):
		found.append({"text": "แถวบ้านไม่มีน้ำใช้", "effect": Water.LACK_EFFECT})
	if villager.loneliness >= 1.0 and Traits.Kind.LONER not in villager.traits:
		found.append({"text": "คิดถึงเพื่อน", "effect": LONELY_EFFECT})
	if wages:
		found.append_array(wages.feelings(villager))
	return found


static func text(memory: Dictionary) -> String:
	var line := TEXTS[memory.kind]
	return line % memory.who if "%s" in line else line


static func level_name(mood: float) -> String:
	return LEVEL_NAMES[LEVELS.filter(func(level: float) -> bool: return mood >= level).size()]


static func work_factor(villager: Villager) -> float:
	return 1.0 + (villager.mood - CALM) * WORK_EFFECT


func _effect(villager: Villager, memory: Dictionary) -> float:
	var effect: float = EFFECT[memory.kind] * _strength(memory)
	if effect < 0.0:
		return effect * Traits.factor(villager.traits, Traits.WORRY)
	return effect * (Traits.factor(villager.traits, Traits.LONELINESS) if memory.kind in COMPANY else 1.0)


## 1 ตอนเพิ่งเกิด แล้วลดลงจนเป็น 0
func _strength(memory: Dictionary) -> float:
	return maxf(1.0 - (now - memory.tick) * Simulation.STEP / (DAYS[memory.kind] * Simulation.DAY_SECONDS), 0.0)


## ลืมเรื่องเล็กที่เก่าที่สุดก่อน
func _forget_one(villager: Villager) -> void:
	var oldest := villager.memories[0]
	for memory in villager.memories:
		var is_small: bool = memory.kind not in LASTING
		var oldest_is_small: bool = oldest.kind not in LASTING
		if (is_small and not oldest_is_small) or (is_small == oldest_is_small and memory.tick < oldest.tick):
			oldest = memory
	villager.memories.erase(oldest)
