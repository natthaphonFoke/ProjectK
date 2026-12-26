class_name Villager
extends RefCounted

enum Task { NONE, GO_TO_WORK, GATHER, HAUL, GO_TO_EAT, EAT,
	FETCH_FOOD, BRING_FOOD, COOK, GO_TO_YARD, GATHERED, SUPPER,
	GO_TO_BED, SLEEP, WATCH, LEAVE, GO_TO_BUILD, BUILD,
	GO_TO_REST_SPOT, GARDEN, FISH,
	FIGHT, MUSTER, FLEE, HIDE, DOWN, GO_TO_RESCUE, CARRY, RECOVER,
	PATROL, GO_TO_TRAIN, TRAIN, TEACH, LEARN,
	FETCH_INPUT, CARRY_INPUT, CRAFT, GO_TO_TAVERN, DRINK }
## เหตุผลที่เลือกงานล่าสุด หรือที่ไม่มีงานทำ
enum Reason { NONE, ONLY_JOB, FAMINE, NEEDED, SKILLED, NEAR, NO_JOBS, STOCK_FULL, BUILDING }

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
## สิ่งที่จะทำเมื่อถึงลานฝึก
var next_task := 0
var name: String
## หน่วยเป็นช่อง จำนวนเต็มคือกึ่งกลางช่อง
var position: Vector2
## ตำแหน่งก่อน tick ล่าสุด ให้ส่วนแสดงผลใช้เกลี่ยการเคลื่อนไหว
var previous_position: Vector2
var path: Array[Vector2i] = []
## วินาทีที่เหลือก่อนคิดว่าจะทำอะไรต่อ
var rest_time := 0.0
var task := Task.NONE
var reason := Reason.NONE
var work_cell: Vector2i
var work_kind: Goods.Kind
## อาคารที่ไปเก็บอาหาร เป็น 0 ถ้าเป็นงานในเขตที่ผู้เล่นกำหนด
var work_building := 0
var work_left := 0.0
var carried_kind: Goods.Kind
var carried := 0
## 0 อิ่ม, 1 หิวจัด
var hunger := 0.0
## วินาทีที่หิวจัดต่อเนื่องมา
var starving_time := 0.0
## จำนวนรอบงานสะสมของแต่ละทักษะ
var practice: Dictionary[int, int] = {}


func cell() -> Vector2i:
	return Vector2i(position.round())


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


## หิวจัดแล้วเดินและทำงานช้าลงครึ่งหนึ่ง เหนื่อยจัดช้าลงหนึ่งในสี่ บาดเจ็บช้าลงได้ถึงสี่ในสิบ
func pace() -> float:
	return (0.5 if hunger >= 1.0 else 1.0) * (0.75 if tiredness >= 1.0 else 1.0) * lerpf(0.6, 1.0, health)


func is_walking() -> bool:
	return not path.is_empty()


## คืน false ถ้าไปไม่ถึง และจะหยุดเดิน
func walk_to(goal: Vector2i, pathfinder: Pathfinder, is_chasing := false) -> bool:
	path = pathfinder.redirect(path, cell(), goal) if is_chasing else pathfinder.find_path(cell(), goal)
	var reachable := not path.is_empty()
	# อยู่กลางช่องเริ่มแล้วไม่ต้องเดินซ้ำ แต่ถ้าอยู่ระหว่างช่องให้กลับเข้ากลางช่องก่อน กันเดินตัดมุมอาคาร
	if reachable and position == Vector2(path[0]):
		path.pop_front()
	return reachable


func walk(delta: float, pathfinder: Pathfinder) -> void:
	var time := delta
	while time > 0.0 and is_walking():
		var target := Vector2(path[0])
		var speed := SPEED * pace() * _hurry() / pathfinder.cost_at(path[0])
		var needed := position.distance_to(target) / speed
		if needed > time:
			position = position.move_toward(target, speed * time)
			return
		position = target
		path.pop_front()
		time -= needed


func _hurry() -> float:
	match task:
		Task.WATCH:
			return Watch.PACE
		Task.FIGHT, Task.MUSTER, Task.FLEE, Task.GO_TO_RESCUE:
			return Battle.RUN
		Task.CARRY:
			return Battle.CARRY_PACE
		Task.PATROL:
			return Heroes.PATROL_PACE
	return 1.0


## เรียกเมื่อถนนหรืออาคารเปลี่ยน
func map_changed(pathfinder: Pathfinder) -> void:
	if not pathfinder.is_walkable(cell()):
		# มีอาคารมาสร้างทับ ย้ายออกมาที่ช่องว่างใกล้สุด
		position = Vector2(pathfinder.nearest_walkable(cell())[0])
		previous_position = position
	if is_walking():
		walk_to(path[-1], pathfinder)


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
		else:
			set(field, data[field])
