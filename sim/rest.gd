class_name Rest
extends RefCounted
## ความเหนื่อยและการนอน: กลางคืนกลับไปนอนที่บ้าน เหนื่อยจัดแล้วนอนได้แม้เป็นกลางวัน

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_BED, Villager.Task.SLEEP]
## วินาทีที่ตื่นอยู่จนเหนื่อยจัด หนึ่งวันยาว Simulation.DAY_SECONDS
const SECONDS_TO_TIRED := 420.0
## วินาทีที่นอนในบ้านจากเหนื่อยจัดจนหายเหนื่อย
const SECONDS_TO_REST := 200.0
## ศาลากลางแออัดและพื้นดินแข็ง คนที่ไม่มีบ้านจึงหลับได้ไม่เต็มที่และตื่นสาย
const POOR_BED := 0.75
const BEDTIME := 21.0
const WAKE_TIME := 5.5
## เวลาเข้านอนและตื่นของแต่ละกะ (Villager.Shift)
const SLEEP_HOURS: Array[Vector2] = [Vector2(BEDTIME, WAKE_TIME), Vector2(2.5, 12.0), Vector2(19.5, 3.0)]
## เข้านอนและตื่นเหลื่อมกันกี่ชั่วโมงต่อคน และมีกี่กลุ่มเวลา
const STAGGER := 0.25
const GROUPS := 5
## เหนื่อยน้อยกว่านี้ยังไม่นอน แม้ดึกแล้ว
const SLEEPY := 0.25
## เฝ้ายามมาทั้งคืนจนเหนื่อยเกินนี้ นอนตอนเช้าได้ถึงกี่โมง
const LIE_IN := 0.55
const LIE_IN_UNTIL := 11.0
## หิวจัดแล้วหลับต่อไม่ลง เมื่อหายเหนื่อยถึงระดับนี้
const HUNGRY_WAKE := 0.5
## ตอนหลับหิวช้าลงเหลือเท่านี้
const SLEEPING_HUNGER := 0.25

var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories


func grow_tired(villager: Villager, delta: float) -> void:
	if villager.task != Villager.Task.SLEEP:
		villager.tiredness = minf(villager.tiredness + delta / (SECONDS_TO_TIRED * (1.0 + Fitness.STAMINA * villager.stat(Fitness.Stat.VIGOR))), 1.0)


## ดึกแล้วสำหรับคนทั่วไป
static func is_late(hour: float) -> bool:
	return hour >= BEDTIME or hour < WAKE_TIME


static func is_night_for(villager: Villager, hour: float) -> bool:
	var shift := villager.id % GROUPS * STAGGER
	var bed := SLEEP_HOURS[villager.shift].x + shift + Traits.shift(villager.traits, Traits.BED_SHIFT)
	var wake := SLEEP_HOURS[villager.shift].y + shift + Traits.shift(villager.traits, Traits.WAKE_SHIFT)
	# คนนอนดึกอาจเข้านอนหลังเที่ยงคืน
	return fposmod(hour - bed, 24.0) < fposmod(wake - bed, 24.0)


## กลับไปนอน คืน false ถ้ายังไม่ถึงเวลา คนที่หิวจัดจะหาอาหารต่อจนกว่าจะหมดแรง
func seek_sleep(villager: Villager, hour: float) -> bool:
	if villager.tiredness < 1.0 \
			and (villager.hunger >= 1.0 or villager.tiredness < SLEEPY or not _may_sleep(villager, hour)):
		return false
	villager.task = Villager.Task.GO_TO_BED
	villager.rest_time = 0.0
	var door := door_of(villager)
	# ไปไม่ถึงบ้านก็นอนตรงที่ยืนอยู่
	villager.work_cell = villager.cell() if door == Town.NOWHERE else door
	villager.walk_to(villager.work_cell, _pathfinder)
	return true


static func _may_sleep(villager: Villager, hour: float) -> bool:
	return is_night_for(villager, hour) or (hour >= WAKE_TIME and hour < LIE_IN_UNTIL and villager.tiredness > LIE_IN)


## เรียกทุก tick เมื่อกำลังจะนอนหรือหลับอยู่ และไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float, hour: float) -> void:
	if villager.task == Villager.Task.GO_TO_BED:
		if villager.cell() != villager.work_cell:
			villager.drop_task()
			return
		villager.task = Villager.Task.SLEEP
		villager.indoors = villager.cell() in Town.adjacent_cells(_town.buildings[villager.home])
		return
	villager.tiredness = maxf(villager.tiredness - delta * _bed_quality(villager) / SECONDS_TO_REST, 0.0)
	var rested := villager.tiredness <= 0.0 and not is_night_for(villager, hour)
	if rested or (villager.hunger >= 1.0 and villager.tiredness <= HUNGRY_WAKE):
		if not villager.indoors:
			_memories.record(villager, Memories.Kind.SLEPT_ROUGH)
		villager.drop_task()


## เรียกเมื่อเมืองเปลี่ยน คนที่บ้านถูกรื้อหรือเพิ่งได้บ้านใหม่จะตื่นมาหาที่นอนใหม่
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task not in TASKS:
			continue
		var at_home := villager.work_cell in Town.adjacent_cells(_town.buildings[villager.home])
		var moved := villager.task == Villager.Task.SLEEP and villager.cell() != villager.work_cell
		if moved or not at_home:
			villager.drop_task()


## คนเจ็บที่นอนพักอยู่ก็นับด้วย
func sleeping() -> int:
	return _villagers.filter(func(v: Villager) -> bool: return v.task in [Villager.Task.SLEEP, Villager.Task.RECOVER]).size()


func _bed_quality(villager: Villager) -> float:
	return 1.0 if villager.indoors and _town.buildings[villager.home].type == BuildingTypes.COTTAGE else POOR_BED


## ช่องข้างบ้านที่ใกล้ที่สุด เลือกฝั่งถนนก่อน
func door_of(villager: Villager) -> Vector2i:
	var best := Town.NOWHERE
	var best_score := INF
	for cell in Town.adjacent_cells(_town.buildings[villager.home]):
		if not _pathfinder.is_reachable(villager.cell(), cell):
			continue
		var score := villager.position.distance_to(cell) + (0.0 if _town.has_road(cell) else 1000.0)
		if score < best_score:
			best = cell
			best_score = score
	return best
