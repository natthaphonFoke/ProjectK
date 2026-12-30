class_name Sickness
extends RefCounted
## หวัดและไข้: ควัน น้ำเสีย หน้าหนาว และคนป่วยในบ้านเดียวกันทำให้ติดง่าย
## ฮีโร่ผู้รักษาดูแลเองได้ หมอยาที่เรือนสมุนไพรดูแลคนที่มาหา ไม่มีใครดูแลหายเองช้าและอาจทรุด

signal caught(who: Villager)
signal cured(who: Villager)
signal worsened(who: Villager)

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_CARE, Villager.Task.CARE]
const CHECK_TICKS := 100
## หมู่บ้านเล็กกว่านี้ยังไม่มีโรค
const PEOPLE := 20
## โอกาสป่วยต่อคนต่อวัน
const CHANCE := 0.008
const WINTER := 0.016
const HARM := 0.05
const HOUSEMATE := 0.12
const IMMUNE_DAYS := 6.0
## หายกี่ส่วนต่อวัน
const HERO_CARE := 2.0
const STAFF_CARE := 0.5
const HERO_PATIENTS := 4
const STAFF_PATIENTS := 2
## ไม่มีคนดูแล: ครบวันนี้บางคนหายเอง ที่เหลือทรุด แล้วเสี่ยงตาย
const ALONE_DAYS := 4.0
const ALONE_HEALS := 0.6
const LATER_HEALS := 0.25
const DEADLY_DAYS := 6.0
const DEATH := 0.15
const WEAK_HEALTH := 0.45
const CARE_SECONDS := 14.0
const HOURS := Vector2(7.0, 20.0)
const MOOD := -0.12
## แผลดีขึ้นต่อครั้งที่หมอยาทำให้
const MEND := 0.2
## รักษาหายกี่คนจึงมีสิทธิ์เป็นผู้รักษา
const HERO_CURES := 15

var enabled := false
## หมอยาทำแผลเบื้องต้นได้เมื่อเมืองยังไม่มีเรือนฟื้นฟู
var mends := false
## หมายเลขคน -> วันที่หมอยาทำแผลให้ครั้งล่าสุด
var _mended: Dictionary[int, int] = {}
## คนที่ป่วยตายใน tick นี้ Simulation เก็บไป
var dying: Dictionary[int, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func patients() -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return who.ill > 0.0)


## เรียกทุก tick
func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS:
		return
	var part := CHECK_TICKS * Simulation.STEP / Simulation.DAY_SECONDS
	_send_healers(now)
	var ill_homes: Dictionary[int, bool] = {}
	for who in patients():
		ill_homes[who.home] = true
		_go_on(who, part, now)
	if _sim.villagers.size() < PEOPLE:
		return
	for who in _sim.villagers:
		if who.ill <= 0.0 and who.well_until <= now and _luck(who, 21) < risk_of(who, ill_homes.has(who.home)) * part:
			infect(who)


## โอกาสป่วยต่อวัน
func risk_of(who: Villager, has_sick_home: bool) -> float:
	var home: Building = _sim.town.buildings.get(who.home)
	return CHANCE + (WINTER * (Fitness.COAT_WARMTH if who.has_coat else 1.0) if _sim.season() == Seasons.Kind.WINTER else 0.0) \
		+ (HARM * _sim.pollution.harm_of(who.home) if home else 0.0) + (HOUSEMATE if has_sick_home and home and home.type == BuildingTypes.COTTAGE else 0.0)


func infect(who: Villager) -> void:
	who.ill = 0.001
	who.cure = 0.0
	who.care = 0.0
	caught.emit(who)


func staff() -> Array[Villager]:
	return _sim.shops.staff_of(BuildingTypes.HERBALIST) if _sim.shops.enabled else [] as Array[Villager]


## ไปหาหมอที่เรือนสมุนไพร คืน false ถ้าไม่ป่วย มีคนดูแลแล้ว หรือคิวเต็ม
func seek(who: Villager, hour: float) -> bool:
	var is_hurt: bool = mends and who.health < Battle.HEALED and _mended.get(who.id, -1) != _sim.day() and _sim.fitness.nurses() == 0
	if not enabled or (who.ill <= 0.0 or who.care > 0.0) and not is_hurt or hour < HOURS.x or hour >= HOURS.y:
		return false
	var busy := _sim.villagers.filter(func(other: Villager) -> bool: return other != who and (other.task in TASKS and not _sim.fitness.is_infirmary(other.work_building) or other.care == STAFF_CARE)).size()
	if busy >= staff().size() * STAFF_PATIENTS:
		return false
	return _sim.shops.go_near(who, BuildingTypes.HERBALIST, Villager.Task.GO_TO_CARE, CARE_SECONDS)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(who: Villager, delta: float) -> void:
	if who.cell() != who.work_cell or not _sim.town.buildings.has(who.work_building):
		who.drop_task()
		return
	who.task = Villager.Task.CARE
	who.work_left -= delta
	if who.work_left > 0.0:
		return
	if _sim.fitness.is_infirmary(who.work_building):
		_sim.fitness.treat(who)
	elif who.ill > 0.0 and not staff().is_empty():
		who.care = maxf(who.care, STAFF_CARE)
		_sim.memories.record(who, Memories.Kind.NURSED)
	if mends and who.health < Battle.HEALED and not _sim.fitness.is_infirmary(who.work_building) and not staff().is_empty():
		who.health = minf(who.health + MEND, 1.0)
		_mended[who.id] = _sim.day()
		_sim.memories.record(who, Memories.Kind.NURSED)
	who.drop_task()


func drop_cancelled() -> void:
	for who in _sim.villagers:
		if who.task in TASKS and not _sim.town.buildings.has(who.work_building):
			who.drop_task()


func to_data() -> Dictionary:
	return {"enabled": enabled, "mended": _mended.duplicate()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_mended.assign(data.get("mended", {}))


## ผู้รักษาไปหาคนที่ป่วยนานที่สุดก่อน ไม่ต้องมีเรือนสมุนไพร
func _send_healers(_now: int) -> void:
	var room := _sim.villagers.filter(func(who: Villager) -> bool: return who.hero == Heroes.Kind.HEALER and who.ill <= 0.0 and who.health >= Battle.HEALED).size() * HERO_PATIENTS
	var waiting := patients()
	waiting.sort_custom(func(a: Villager, b: Villager) -> bool: return a.ill > b.ill)
	for who in waiting:
		if room <= 0:
			# ผู้รักษาไม่อยู่แล้ว
			who.care = minf(who.care, STAFF_CARE)
			continue
		room -= 1
		if who.care < HERO_CARE:
			who.care = HERO_CARE
			_sim.memories.record(who, Memories.Kind.NURSED)


func _go_on(who: Villager, part: float, now: int) -> void:
	var before := who.ill
	who.ill += part
	if who.care == STAFF_CARE and staff().is_empty():
		who.care = 0.0
	if who.care > 0.0:
		who.cure += who.care * part
		if who.cure >= 1.0:
			_heal(who, now)
		return
	if before < ALONE_DAYS and who.ill >= ALONE_DAYS:
		if _luck(who, 22) < ALONE_HEALS:
			_heal(who, now)
		else:
			who.health = minf(who.health, WEAK_HEALTH)
			_sim.memories.record(who, Memories.Kind.WORKED_SICK)
			worsened.emit(who)
	elif who.ill > ALONE_DAYS:
		who.health = minf(who.health, WEAK_HEALTH)
		if _luck(who, 23) < LATER_HEALS * part:
			_heal(who, now)
		elif who.ill > DEADLY_DAYS and not _sim.raids.peaceful and _luck(who, 24) < DEATH * part:
			dying[who.id] = true


func _heal(who: Villager, now: int) -> void:
	var by := who.care
	who.ill = 0.0
	who.cure = 0.0
	who.care = 0.0
	who.well_until = now + roundi(IMMUNE_DAYS * Simulation.DAY_SECONDS / Simulation.STEP)
	cured.emit(who)
	if by != STAFF_CARE:
		return
	# หมอที่ดูแลมาน้อยที่สุดได้เคสนี้
	var best: Villager = null
	for nurse in staff():
		if best == null or nurse.helped < best.helped:
			best = nurse
	if best:
		best.helped += 1
		if best.helped >= HERO_CURES and _sim.heroes.count() < _sim.heroes.limit():
			_sim.shops.release(best)
			_sim.heroes.rise(best, Heroes.Kind.HEALER)


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Minds
func _luck(who: Villager, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, who.id, salt)) % 100003) / 100003.0
