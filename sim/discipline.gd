class_name Discipline
extends RefCounted
## วินัยงาน: จ่ายค่าข้าวทุกมื้อ คนเงินหมดได้ข้าวต้มหม้อรวมที่กินไม่อิ่ม ไม่มีใครอดตายเพราะจน
## และเพื่อนร่วมงานที่เห็นคนนั่งอู้อยู่ใกล้ๆ เรียกให้ลุกทันที ไม่ต้องรอถึงเย็น

## gets_up คือยอมลุกไปทำงานไหม
signal nagged(idler: Villager, by: Villager, gets_up: bool)

const CHECK_TICKS := 40
const WORK: Array[Villager.Task] = [Villager.Task.GATHER, Villager.Task.HAUL, Villager.Task.BUILD, Villager.Task.CRAFT,
	Villager.Task.FETCH_INPUT, Villager.Task.CARRY_INPUT, Villager.Task.GO_TO_WORK, Villager.Task.GO_TO_BUILD, Villager.Task.GO_TO_DIG, Villager.Task.DIG]
## กินข้าวต้มแล้วยังหิวเท่านี้ และใช้อาหารเท่านี้
const SOUP_HUNGER := 0.35
const SOUP := 1
## คนเจ็บหนักกว่านี้กินฟรีเหมือนคนป่วย
const HURT := 0.7
## ติดค่าข้าวไว้ก่อนได้ไม่เกินกี่เหรียญ
const CREDIT := 1.0
## นั่งอู้มาแล้วกี่วินาทีของวันนี้จึงมีคนทัก และทักได้จากไกลแค่ไหน
const NOTICED := 12.0
const SIGHT := 9.0
const CHANCE := 0.12
## ถูกเรียกแล้วไม่มีใครเรียกซ้ำและไม่กลับไปนั่งอีกนานเท่านี้ คนเรียกก็พักเท่านี้
const NAG_REST := 1500
const BY_REST := 800
const GETS_UP := 0.8
const LAZY_STAYS := 0.35
const SHAME_UP := 0.2
const SHAME_STAYS := 0.5
const MOST_SHAME := 3.0
const STRAIN := 0.04

var enabled := false
## เรียกคนอู้ครั้งล่าสุดเมื่อไร และเรียกคนอื่นครั้งล่าสุดเมื่อไร: หมายเลขคน -> tick
var _nagged: Dictionary[int, int] = {}
var _spoke: Dictionary[int, int] = {}
var _income := 0
## คนที่กินข้าวต้มหม้อรวมตั้งแต่เย็นที่แล้ว
var _soup_eaters: Dictionary[int, bool] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


# ===== ค่าข้าว

## จ่ายค่าข้าวหนึ่งมื้อ คืน false ถ้าเงินหมดจนได้แค่ข้าวต้มหม้อรวม
func pay_meal(villager: Villager) -> bool:
	if not enabled or villager.ill > 0.0 or villager.health < HURT:
		return true
	var owed := villager.owed + _sim.wages.meal_price
	if villager.purse <= 0 and owed > CREDIT:
		return false
	var coins := mini(int(owed), villager.purse)
	villager.owed = owed - coins
	villager.purse -= coins
	_income += coins
	_sim.trade.earn(coins)
	return true


## กินข้าวต้ม คนที่วันนี้นั่งอู้อายเพื่อน คนที่ทำงานแล้วแต่เงินไม่พอไม่มีใครว่า
func eat_soup(villager: Villager) -> void:
	villager.hunger = minf(villager.hunger, SOUP_HUNGER)
	_soup_eaters[villager.id] = true
	_sim.memories.record(villager, Memories.Kind.ATE_SOUP)
	if villager.idle >= NOTICED and villager.unpaid == 0:
		villager.shame = clampf(villager.shame + SHAME_UP, villager.shame, MOST_SHAME)


func is_on_soup(villager: Villager) -> bool:
	return _soup_eaters.has(villager.id) and villager.purse <= 0


## ปิดบัญชีของวัน คืน coins ที่เก็บค่าข้าวได้ และ eaters จำนวนคนที่กินข้าวต้ม
func end_day() -> Dictionary:
	var day := {"coins": _income, "eaters": _soup_eaters.size()}
	_income = 0
	_soup_eaters.clear()
	return day


# ===== เรียกคนอู้

func tick(now: int) -> void:
	if not enabled or now % CHECK_TICKS != 0:
		return
	for idler in _sim.villagers:
		if idler.task == Villager.Task.LOAF and not idler.is_walking() and idler.idle >= NOTICED and not is_warned(idler):
			var by := _who_speaks(idler)
			if by:
				nag(idler, by)


## เพิ่งถูกเรียกมา ยังไม่กล้ากลับไปนั่ง
func is_warned(villager: Villager) -> bool:
	return enabled and _sim.ticks - _nagged.get(villager.id, -NAG_REST) < NAG_REST


func nag(idler: Villager, by: Villager) -> void:
	_nagged[idler.id] = _sim.ticks
	_spoke[by.id] = _sim.ticks
	var chance := GETS_UP + 0.1 * idler.shame - (LAZY_STAYS if Traits.Kind.LAZY in idler.traits else 0.0)
	var gets_up := _luck(idler, 42) < chance
	idler.shame = clampf(idler.shame + (SHAME_UP if gets_up else SHAME_STAYS), idler.shame, MOST_SHAME)
	_sim.memories.record(by, Memories.Kind.FED_IDLER, idler.name)
	_sim.memories.record(idler, Memories.Kind.NUDGED, by.name)
	# เพื่อนเตือนกันไม่โกรธ
	if by not in _sim.bonds.friends_of(idler):
		_sim.bonds.strain(by, idler, STRAIN * (0.5 if gets_up else 1.0))
	if gets_up:
		idler.drop_task()
	nagged.emit(idler, by, gets_up)


## คนทำงานที่อยู่ใกล้ ทำอาชีพเดียวกันพูดก่อน แล้วจึงคนที่ใกล้กว่า
func _who_speaks(idler: Villager) -> Villager:
	var best: Villager = null
	var best_score := INF
	for who in _sim.villagers:
		var far := who.position.distance_to(idler.position)
		if who == idler or who.task not in WORK or far > SIGHT or Traits.Kind.TIMID in who.traits or _sim.ticks - _spoke.get(who.id, -BY_REST) < BY_REST:
			continue
		var chance := CHANCE * (2.0 if Traits.Kind.DILIGENT in who.traits else 0.4 if Traits.Kind.KIND in who.traits else 1.0)
		var score := far - (SIGHT if who.trade != -1 and who.trade == idler.trade else 0.0)
		if score < best_score and _luck(who, 41) < chance:
			best = who
			best_score = score
	return best


## ไม่ใช้ตัวสุ่มของเกม เลขสุ่มของระบบอื่นจึงไม่เปลี่ยน
func _luck(villager: Villager, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, villager.id, salt)) % 10007) / 10007.0


func to_data() -> Dictionary:
	return {"enabled": enabled, "nagged": _nagged.duplicate(), "spoke": _spoke.duplicate(), "income": _income, "soup": _soup_eaters.keys()}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_nagged.assign(data.get("nagged", {}))
	_spoke.assign(data.get("spoke", {}))
	_income = data.get("income", 0)
	_soup_eaters.clear()
	for id: int in data.get("soup", []):
		_soup_eaters[id] = true
