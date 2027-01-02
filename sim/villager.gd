class_name Villager
extends Traveler

enum Task { NONE, GO_TO_WORK, GATHER, HAUL, GO_TO_EAT, EAT,
	FETCH_FOOD, BRING_FOOD, COOK, GO_TO_YARD, GATHERED, SUPPER,
	GO_TO_BED, SLEEP, WATCH, LEAVE, GO_TO_BUILD, BUILD,
	GO_TO_REST_SPOT, GARDEN, FISH,
	FIGHT, MUSTER, FLEE, HIDE, DOWN, GO_TO_RESCUE, CARRY, RECOVER,
	PATROL, GO_TO_TRAIN, TRAIN, TEACH, LEARN,
	FETCH_INPUT, CARRY_INPUT, CRAFT, GO_TO_TAVERN, DRINK, SET_OUT, GO_TO_FESTIVAL, CELEBRATE, SIT, LOAF,
	GO_TO_WATER, DRAW_WATER, BRING_WATER, GO_TO_SHOP, SHOP, PERFORM, GO_TO_STUDY, STUDY, GO_TO_CARE, CARE, GO_TO_FIRE, DOUSE,
	JOIN_GUILD, GO_TO_DUEL, DUEL, GO_TO_CHEER, CHEER, FOLLOW_TRACKS, REPORT, MEET_TRADER, SIGN_UP,
	GO_TO_DIG, DIG, TEND, SELL }
## เหตุผลที่เลือกงานล่าสุด หรือที่ไม่มีงานทำ
enum Reason { NONE, ONLY_JOB, FAMINE, NEEDED, SKILLED, NEAR, NO_JOBS, STOCK_FULL, BUILDING, TRADE, CLEARING, GROUNDWORK }
## ช่วงเวลาที่ทำงาน (Shifts)
enum Shift { DAY, NIGHT, DAWN }

## ช่องต่อวินาทีบนถนน
const SPEED := 2.4
## ตัวแปรทั้งหมดที่ต้องบันทึก เพิ่มตัวแปรสถานะใหม่แล้วต้องเพิ่มที่นี่ด้วย (มีชุดทดสอบคอยเตือน)
const SAVED_FIELDS: Array[String] = [
	"id", "name", "position", "previous_position", "path", "rest_time", "task", "reason",
	"work_cell", "work_kind", "work_building", "work_left", "carried_kind", "carried",
	"hunger", "starving_time", "practice", "home", "loneliness",
	"tiredness", "indoors", "traits",
	"memories", "mood", "misery_time", "history",
	"health", "down_time", "partner", "target", "deeds",
	"hero", "valor", "skill_wait", "spirit", "next_task",
	"talent", "gift", "ambition", "dream", "lesson", "trade", "trade_days",
	"labor", "sold", "idle", "meals", "purse", "unpaid", "shame", "post", "post_days", "served", "craze", "mastery", "mentor", "is_master",
	"ill", "cure", "care", "well_until", "helped", "shift", "owed",
	"employer", "strength", "agility", "vigor", "gear", "has_coat", "boost", "boost_left", "course", "potions", "tonic_left", "life", "rank", "glory", "knacks", "wallet_copper",
]

var id: int
## หมายเลขบ้านที่อยู่ คนที่ยังไม่มีบ้านพักที่ศาลากลาง
var home := 0
## 0 เพิ่งพบเพื่อนบ้าน, 1 อยากพบเพื่อนที่สุด
var loneliness := 0.0
## นิสัยจาก Traits.Kind
var traits: Array[int] = []
## เรื่องที่จำได้ แต่ละเรื่องมี kind who tick times (Memories)
var memories: Array[Dictionary] = []
## เรื่องสำคัญในชีวิตเรียงตามเวลา ไม่หายไปแม้หมดผลต่ออารมณ์ แต่ละเรื่องมี kind who tick
var history: Array[Dictionary] = []
## 0 ทุกข์ใจ, 1 มีความสุข
var mood := Memories.CALM
## วินาทีที่ทุกข์ใจสะสม มากพอแล้วย้ายออก (Departures)
var misery_time := 0.0
## 0 สดชื่น, 1 เหนื่อยจัด
var tiredness := 0.0
## หลับอยู่ในบ้าน มองไม่เห็นจากข้างนอก
var indoors := false
## 0 ล้มลงบาดเจ็บสาหัส, 1 แข็งแรงดี
var health := 1.0
## วินาทีที่ยังช่วยทันหลังล้ม
var down_time := 0.0
## หมายเลขคนเจ็บที่ไปช่วย หรือคนที่กำลังหามเรา เป็น 0 ถ้าไม่มี
var partner := 0
## หมายเลขผู้บุกรุกที่กำลังสู้ด้วย
var target := 0
## จำนวนครั้งของแต่ละวีรกรรม (Battle.Deed)
var deeds: Dictionary[int, int] = {}
## อาชีพฮีโร่ (Heroes.Kind) -1 คือชาวบ้านธรรมดา
var hero := -1
## ประสบการณ์ของฮีโร่
var valor := 0.0
## วินาทีก่อนใช้ความสามารถได้อีก
var skill_wait := 0.0
## แรงบันดาลใจจากการเรียนกับฮีโร่
var spirit := 0.0
## ฝีมือที่ติดตัวมา 0 เรียนรู้ช้า 1 ทั่วไป 2 เก่งเป็นพิเศษ (Minds)
var talent := 1
## ทักษะที่ถนัดมาแต่เกิด -1 ถ้าไม่มี
var gift := -1
## 0 อยู่ไปวันๆ, 1 ทะเยอทะยาน
var ambition := 0.5
## สิ่งที่อยากได้จากชีวิต (Minds.Dream)
var dream := 1
## เศษของการเรียนรู้ที่ยังไม่ครบหนึ่งรอบ
var lesson := 0.0
## งานประจำ เป็นชนิดของที่ทำ (Goods.Kind) -1 คือยังไม่มี
var trade := -1
## ทำงานประจำนี้ต่อเนื่องมากี่วัน
var trade_days := 0
## ตำแหน่งในร้านของเมืองตามใบประกาศ เป็นชนิดอาคาร ว่างถ้าไม่มี (Shops) และทำมากี่วัน
var post := &""
var post_days := 0
## รอบที่ทำให้ร้านวันนี้
var served := 0.0
## คลั่งวิชาอะไร (Obsession.Craze) -1 คือคนทั่วไป ฝึกไปถึงไหนแล้ว 0 ถึง 1 หมายเลขอาจารย์ และถึงที่สุดแล้วหรือยัง
var craze := -1
var mastery := 0.0
var mentor := 0
var is_master := false
## ป่วยมากี่วัน 0 คือสบายดี (Sickness) หายไปกี่ส่วนแล้ว คนดูแลทำให้หายวันละกี่ส่วน และไม่ป่วยซ้ำจนถึง tick ไหน
var ill := 0.0
var cure := 0.0
var care := 0.0
var well_until := 0
## รักษาหายหรือดับไฟมาแล้วกี่ครั้งในงานบริการ
var helped := 0
## ทำงานกะไหน เวลานอนเลื่อนตามกะ
var shift := Shift.DAY
## งานที่ทำวันนี้ นับเป็นรอบ และวินาทีที่นั่งเล่นในเวลางาน
var labor := 0.0
## งานของวันนี้ที่ได้เงินจากการขายของหน้าคลังแล้ว ไม่ได้ค่าจ้างซ้ำตอนเย็น
var sold := 0.0
var idle := 0.0
## มื้อที่กินวันนี้
var meals := 0
## เงินเก็บ
var purse := 0
## กระเป๋าเงินส่วนตัวเป็นทองแดง (Currency) คือเงินก้อนเดียวกับ purse
var wallet_copper: int:
	get:
		return purse
	set(value):
		purse = maxi(value, 0)
## ความเก่งและความชอบของแต่ละงาน (Knacks)
var knacks: Dictionary[int, Dictionary] = {}
## เศษค่าข้าวที่ยังไม่ครบหนึ่งเหรียญ (Discipline)
var owed := 0.0
## แรง ไว อึด ที่ฝึกมา 0 ถึง 10 (Fitness.Stat) และขั้นของเกราะ
var strength := 0.0
var agility := 0.0
var vigor := 0.0
var gear := 0
## มีเสื้อขนสัตว์แล้ว (Fitness.COAT_TOUGH)
var has_coat := false
## อย่างที่เก่งขึ้นชั่วคราวจากจานพิเศษ -1 คือไม่มี และฤทธิ์เหลือกี่วินาที
var boost := -1
var boost_left := 0.0
## ขวดยาที่พก (Potions.Kind -> จำนวน) และยาเพิ่มแรงยังมีฤทธิ์กี่วินาที
var potions: Dictionary[int, int] = {}
var tonic_left := 0.0
## ตรากิลด์ (Guild.RANKS) -1 คือไม่ได้เป็นสมาชิก และผลงานสะสม
var rank := -1
var glory := 0.0
## คุณภาพชีวิตช่วงหลัง 0 ถึง 1 ระบบ Fitness คิดให้ใหม่เรื่อยๆ
var life := 0.0
## อย่างที่กำลังจ่ายเงินฝึกอยู่ -1 คือซ้อมเองตามปกติ
var course := -1
## จำนวนวันที่ทำงานแล้วไม่ได้ค่าจ้าง
var unpaid := 0
## เพื่อนบ้านไม่พอใจเรื่องไม่ช่วยงานมากี่วัน
var shame := 0.0
## สิ่งที่จะทำเมื่อถึงลานฝึก
var next_task := 0
var name: String
## วินาทีที่เหลือก่อนคิดว่าจะทำอะไรต่อ
var rest_time := 0.0
var task := Task.NONE
var reason := Reason.NONE
var work_cell: Vector2i
var work_kind: Goods.Kind
## อาคารที่ไปเก็บอาหาร เป็น 0 ถ้าเป็นงานในเขตที่ผู้เล่นกำหนด
var work_building := 0
var work_left := 0.0
## โรงที่เป็นงานประจำในเมืองแบบ SimpleTown 0 คือไม่มี (PlotCrew)
var employer := 0
var carried_kind: Goods.Kind
var carried := 0
## 0 อิ่ม, 1 หิวจัด
var hunger := 0.0
## วินาทีที่หิวจัดต่อเนื่องมา
var starving_time := 0.0
## จำนวนรอบงานสะสมของแต่ละทักษะ
var practice: Dictionary[int, int] = {}


## คนที่ยังถือของอยู่จะกลับไปส่งของต่อ ของจึงไม่หาย
func drop_task() -> void:
	if task in Heroes.TASKS:
		partner = 0
	task = Task.HAUL if carried > 0 else Task.NONE
	indoors = false
	path.clear()
	rest_time = 0.0


func skill_level(skill: Skills.Kind) -> int:
	return Skills.level_for(practice.get(skill, 0))


## ทักษะที่ฝึกมามากที่สุด คืน -1 ถ้ายังไม่เคยทำอะไร
func best_skill() -> int:
	var best := -1
	for skill in practice:
		if practice[skill] > practice.get(best, 0):
			best = skill
	return best


## แรง ไว หรืออึดที่ฝึกมา
func trained(stat: int) -> float:
	return strength if stat == Fitness.Stat.STRENGTH else agility if stat == Fitness.Stat.AGILITY else vigor


## รวมฤทธิ์ของจานพิเศษและยาที่เพิ่งกิน
func stat(kind: int) -> float:
	return trained(kind) + (Fitness.BOOST if boost == kind else 0.0) + (Potions.TONIC if tonic_left > 0.0 and kind == Fitness.Stat.STRENGTH else 0.0)


func train(kind: int, gain: float) -> void:
	var value := minf(trained(kind) + gain, Fitness.MOST)
	match kind:
		Fitness.Stat.STRENGTH:
			strength = value
		Fitness.Stat.AGILITY:
			agility = value
		Fitness.Stat.VIGOR:
			vigor = value


## หิวจัดแล้วเดินและทำงานช้าลงครึ่งหนึ่ง เหนื่อยจัดช้าลงหนึ่งในสี่ บาดเจ็บช้าลงได้ถึงสี่ในสิบ
func pace() -> float:
	return (0.5 if hunger >= 1.0 else 1.0) * (0.75 if tiredness >= 1.0 else 1.0) * lerpf(0.6, 1.0, health) * (0.75 if ill > 0.0 else 1.0)


func drift(at: Vector2i) -> Vector2:
	var pick := hash(Vector3i(at.x / 3, at.y / 3, id))
	return Vector2.from_angle(pick % 628 / 100.0) * 0.16


func speed() -> float:
	return SPEED * pace() * _hurry() * (1.0 + Fitness.SPEED * stat(Fitness.Stat.AGILITY))


func _hurry() -> float:
	match task:
		Task.WATCH:
			return Watch.PACE
		Task.FIGHT, Task.MUSTER, Task.FLEE, Task.GO_TO_RESCUE, Task.GO_TO_FIRE:
			return Battle.RUN
		Task.CARRY:
			return Battle.CARRY_PACE
		Task.PATROL:
			return Heroes.PATROL_PACE
	return 1.0


func to_data() -> Dictionary:
	var data := {}
	for field in SAVED_FIELDS:
		var value: Variant = get(field)
		data[field] = value.duplicate(true) if value is Array or value is Dictionary else value
	return data


func load_data(data: Dictionary) -> void:
	for field in SAVED_FIELDS:
		if not data.has(field):
			# ไฟล์ที่บันทึกก่อนมีตัวแปรนี้ ใช้ค่าเริ่มต้น
			continue
		if field == "path":
			path.assign(data.path)
		elif field == "traits":
			traits.assign(data.traits)
		elif field == "memories":
			memories.assign(data.memories.duplicate(true))
		elif field == "history":
			history.assign(data.history.duplicate(true))
		elif field == "practice":
			practice.assign(data.practice)
		elif field == "deeds":
			deeds.assign(data.deeds)
		elif field == "knacks":
			knacks.assign(data.knacks.duplicate(true))
		elif field == "potions":
			potions.assign(data.potions)
		else:
			set(field, data[field])
