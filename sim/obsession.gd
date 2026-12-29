class_name Obsession
extends RefCounted
## คนบ้าวิชา: บางคนคลั่งดาบ คลั่งตีเหล็ก หรือคลั่งศิลปะ ฝึกเองทั้งวันโดยไม่มีใครสั่ง ฝากตัวกับคนเก่งในเมือง
## ฝึกจนถึงที่สุดแล้วเป็นฮีโร่หรือปรมาจารย์ ไม่มีตารางเวลา อยากฝึกเมื่อไรก็ไป

signal caught(villager: Villager)
signal apprenticed(villager: Villager, mentor: Villager)
signal perfected(villager: Villager)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Craze { BLADE, FORGE, ART }

const NAMES: Array[String] = ["คนคลั่งดาบ", "คนคลั่งตีเหล็ก", "คนคลั่งศิลปะ"]
const MASTER_NAMES: Array[String] = ["ยอดนักดาบ", "ปรมาจารย์ช่างเหล็ก", "ปรมาจารย์ศิลปิน"]
const DOING: Array[String] = ["ฝึกดาบ", "ตีเหล็ก", "ฝึกงานศิลป์"]
const THOUGHTS: Array[String] = [
	"ฟันซ้ำพันครั้งยังไม่พอ ขออีกรอบ", "เหล็กก้อนนี้ยังร้อนไม่ถูกใจ ลองใหม่", "เห็นภาพในหัวชัดมาก ต้องทำออกมาให้ได้"]
## ที่ฝึกของแต่ละสาย ไม่มีก็ฝึกข้างบ้าน
const PLACES: Array[Array] = [
	[BuildingTypes.TRAINING_YARD], [BuildingTypes.SMITHY, BuildingTypes.ARMORY],
	[BuildingTypes.CARVER, BuildingTypes.TAILOR, BuildingTypes.THEATER, BuildingTypes.WEAVER]]
## ร้านที่ถูกใจ ยอมทำงานแม้ค่าจ้างน้อย
const SHOPS: Array[Array] = [
	[], [BuildingTypes.ARMORY], [BuildingTypes.CARVER, BuildingTypes.TAILOR, BuildingTypes.THEATER]]
const LOVED_ASK := 0.6
## หนึ่งในกี่คนที่มีนิสัยแบบนี้ และต้องอยู่มากี่วันจึงแสดงออก
const RARITY := 0.18
const SHOWS_AFTER := Vector2i(1, 4)
const HOURS := Vector2(6.0, 22.0)
const CHANCE := 0.4
const SECONDS := Vector2(26.0, 44.0)
const REACH := 40.0
## วินาทีที่ฝึกเองจนสุดทาง มีอาจารย์เร็วขึ้นเท่านี้
const SECONDS_ALONE := 1500.0
const WITH_MENTOR := 1.8
## เก่งงานช่างเท่านี้จึงเป็นอาจารย์ได้
const MENTOR_LEVEL := 5
## ฮีโร่จากคนคลั่งดาบเกินจำนวนปกติของเมืองได้เท่านี้ และเริ่มที่ประสบการณ์เท่านี้ (ระดับ 4)
const EXTRA_HEROES := 2
const START_VALOR := 60.0
const MASTER_SKILL := 8
const CHECK_TICKS := 50
const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_STUDY, Villager.Task.STUDY]

var enabled := false
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## สายที่คนนี้จะคลั่ง -1 ถ้าเป็นคนทั่วไป คิดจากหมายเลขคน คนเดิมจึงได้ผลเดิมเสมอ
static func calling_of(villager: Villager) -> int:
	if Traits.Kind.LAZY in villager.traits or villager.dream == Minds.Dream.EASY:
		return -1
	var roll := float(hash([villager.id, "craze"]) % 1000) / 1000.0
	if roll >= RARITY * (1.7 if villager.dream in [Minds.Dream.HERO, Minds.Dream.MASTER] else 0.7):
		return -1
	if villager.dream == Minds.Dream.HERO and Traits.Kind.TIMID not in villager.traits:
		return Craze.BLADE
	return Craze.FORGE if hash([villager.id, "forge"]) % 2 == 0 else Craze.ART


static func title_of(villager: Villager) -> String:
	if villager.craze == -1:
		return ""
	return MASTER_NAMES[villager.craze] if villager.is_master else NAMES[villager.craze]


func mentor_of(villager: Villager) -> Villager:
	for other in _sim.villagers:
		if other.id == villager.mentor:
			return other
	return null


func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS != 0:
		return
	for villager in _sim.villagers:
		if villager.craze == -1:
			if not Heroes.is_hero(villager) and _sim.day() > shows_after(villager) and calling_of(villager) != -1:
				villager.craze = calling_of(villager)
				caught.emit(villager)
		elif not villager.is_master and not Heroes.is_hero(villager):
			if mentor_of(villager) == null:
				villager.mentor = 0
				_find_mentor(villager)
			if villager.mastery >= 1.0:
				_perfect(villager)


static func shows_after(villager: Villager) -> int:
	return SHOWS_AFTER.x + villager.id % (SHOWS_AFTER.y - SHOWS_AFTER.x + 1)


## ฝากตัวกับคนที่เก่งกว่า สนิทกันอยู่แล้วได้ก่อน
func _find_mentor(villager: Villager) -> void:
	var best: Villager = null
	var closest := -INF
	for other in _sim.villagers:
		if other == villager or not _can_teach(other, villager) or other in _sim.bonds.rivals_of(villager):
			continue
		var close := _sim.bonds.between(villager, other)
		if close > closest:
			closest = close
			best = other
	if best:
		villager.mentor = best.id
		_sim.memories.record(villager, Memories.Kind.APPRENTICED, best.name)
		_sim.bonds.bring_closer(villager, best, 0.1)
		apprenticed.emit(villager, best)


func _can_teach(other: Villager, student: Villager) -> bool:
	if student.craze == Craze.BLADE:
		return Heroes.is_hero(other)
	if other.is_master and other.craze == student.craze:
		return true
	var level := other.skill_level(Skills.Kind.CRAFT)
	return other.craze == -1 and level >= MENTOR_LEVEL and level > student.skill_level(Skills.Kind.CRAFT)


## คืน false ถ้าไม่ได้คลั่งอะไรหรือตอนนี้ยังไม่อยากฝึก
func seek(villager: Villager, hour: float) -> bool:
	if not enabled or villager.craze == -1 or villager.is_master or Heroes.is_hero(villager) or not _sim.raids.is_calm() \
			or hour < HOURS.x or hour >= HOURS.y or villager.health < 0.6 or _luck(villager, 21) >= CHANCE:
		return false
	var place := _place_for(villager)
	if place == null:
		return false
	var spot := Town.NOWHERE
	var nearest := INF
	for cell in Town.adjacent_cells(place):
		var far := villager.position.distance_squared_to(cell)
		if far < nearest and _sim.pathfinder.is_reachable(villager.cell(), cell) and not _sim.villagers.any(func(other: Villager) -> bool:
				return other != villager and other.task != Villager.Task.NONE and other.work_cell == cell):
			nearest = far
			spot = cell
	if spot == Town.NOWHERE:
		return false
	villager.task = Villager.Task.GO_TO_STUDY
	villager.work_building = place.id
	villager.work_cell = spot
	villager.work_left = lerpf(SECONDS.x, SECONDS.y, _luck(villager, 22))
	villager.rest_time = 0.0
	villager.walk_to(spot, _sim.pathfinder)
	return true


func _place_for(villager: Villager) -> Building:
	var best: Building = null
	var nearest := REACH
	for building: Building in _sim.town.buildings.values():
		if building.type in PLACES[villager.craze] and building.connected and building.is_done():
			var far := building.middle().distance_to(villager.position)
			if far < nearest:
				nearest = far
				best = building
	return best if best else _sim.town.buildings.get(villager.home)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	if villager.cell() != villager.work_cell or not _sim.town.buildings.has(villager.work_building):
		villager.drop_task()
		return
	villager.task = Villager.Task.STUDY
	villager.work_left -= delta
	var pace := Minds.LEARNING[villager.talent] * (WITH_MENTOR if villager.mentor else 1.0)
	villager.mastery = minf(villager.mastery + delta * pace / SECONDS_ALONE, 1.0)
	if villager.work_left > 0.0:
		return
	if villager.craze == Craze.BLADE:
		villager.spirit = minf(villager.spirit + 0.1, Heroes.MAX_SPIRIT)
	else:
		_sim.memories.practice(villager, Skills.Kind.CRAFT)
	var mentor := mentor_of(villager)
	if mentor:
		_sim.bonds.bring_closer(villager, mentor, 0.02)
	villager.drop_task()


func _perfect(villager: Villager) -> void:
	if villager.craze == Craze.BLADE:
		if _sim.heroes.count() >= _sim.heroes.limit() + EXTRA_HEROES:
			return
		villager.is_master = true
		_sim.shops.release(villager)
		_sim.heroes.rise(villager, Heroes.Kind.SWORDSMAN)
		villager.valor = maxf(villager.valor, START_VALOR)
	else:
		villager.is_master = true
		villager.practice[Skills.Kind.CRAFT] = maxi(villager.practice.get(Skills.Kind.CRAFT, 0), Skills.rounds_for(MASTER_SKILL))
		_sim.memories.record(villager, Memories.Kind.BECAME_MASTER, MASTER_NAMES[villager.craze])
		_sim.chronicle.add(Chronicle.Kind.HERO, "%s ฝึกจนเป็น%sของเมือง" % [villager.name, MASTER_NAMES[villager.craze]])
	var mentor := mentor_of(villager)
	if mentor:
		_sim.memories.record(mentor, Memories.Kind.PROUD_OF_PUPIL, villager.name)
	perfected.emit(villager)


func drop_cancelled() -> void:
	for villager in _sim.villagers:
		if villager.task in TASKS and not _sim.town.buildings.has(villager.work_building):
			villager.drop_task()


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Minds
func _luck(villager: Villager, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, villager.id, salt)) % 10007) / 10007.0
