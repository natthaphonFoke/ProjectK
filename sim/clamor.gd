class_name Clamor
extends RefCounted
## เสียงการต่อสู้: สู้กันนานหรือสู้กับตัวใหญ่ยิ่งดัง ดังเต็มที่แล้วพวกที่อยู่แถวนั้นตามเสียงมาอีกกลุ่ม
## มีเสียงเตือนก่อนเสมอ จบเร็วก็ไม่มีใครมา มาครั้งเดียวต่อศึก มาน้อยกว่ากลุ่มแรก และไม่ซ้ำเติมตอนเรากำลังแพ้
## ล้มกลุ่มที่ตามมาได้ก็ได้ของดรอปเพิ่มตามตัว

## เริ่มมีเสียงตอบ trip เป็น null ถ้าสู้กันในเมือง
signal stirred(kind: Foe.Kind, trip: Trip)
signal drawn(kind: Foe.Kind, count: int, trip: Trip)

const FULL := 100.0
## ดังถึงนี้แล้วได้ยินเสียงตอบ และตามมาหลังดังเต็มที่อีกกี่วินาที
const WARN := 60.0
const LEAD := 8.0
## ความดังต่อการลงมือหนึ่งครั้งของแต่ละฝ่าย ยักษ์ดังกว่าใคร
const HIT := 0.9
const LOUD: Array[float] = [0.9, 1.0, 0.4, 0.7, 5.0]
## การสู้นอกเมืองคิดเป็นยก ดังต่อคนและต่อตัวในหนึ่งยก
const ROUND := 0.55
## สู้กันกี่ตัวขึ้นไปจึงเรียกพวกอื่น วันแรกๆ ยังไม่มี และเว้นห่างกันกี่วัน
const LEAST := 3
const FIRST_DAY := 4
const REST_DAYS := 2
## กลุ่มที่ตามมาเป็นสัดส่วนเท่านี้ของกลุ่มแรก
const SHARE := 0.4
const MOST := 5
## มาเมื่อเรายังได้เปรียบเท่านี้หลังรวมพวกใหม่แล้ว
const FAIR := 1.0
const FIT := 0.5
const NEARBY: Array[Foe.Kind] = [Foe.Kind.WOLF, Foe.Kind.GOBLIN, Foe.Kind.BANDIT]

var enabled := false
var next_day := FIRST_DAY
## หมายเลขศึก (0 คือในเมือง ที่เหลือคือคณะ) -> {noise, wait, kind, is_done}
var _fights: Dictionary[int, Dictionary] = {}
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.raids.struck.connect(func(enemy: Foe, _victim: Villager) -> void: _hear(0, HIT + LOUD[enemy.kind]))
	sim.battle.struck.connect(func(_who: Villager, enemy: Foe, _is_hit: bool) -> void: _hear(0, HIT + LOUD[enemy.kind] * 0.5))
	sim.raids.ended.connect(func(_kind: Foe.Kind, _beaten: int, _lost: Dictionary) -> void: _fights.erase(0))
	sim.expeditions.fought.connect(func(trip: Trip) -> void: _fights.erase(trip.id))


## 0 ถึง 1 ของศึกนี้
func level_of(id: int) -> float:
	return clampf(_fights[id].noise / FULL, 0.0, 1.0) if _fights.has(id) else 0.0


## ได้ยินเสียงตอบแล้วแต่ยังไม่มา
func is_stirred(id: int) -> bool:
	return _fights.has(id) and _fights[id].kind != -1 and not _fights[id].is_done


func tick(delta: float) -> void:
	if not enabled:
		return
	for id: int in _fights.keys():
		var fight := _fights[id]
		if fight.is_done or fight.kind == -1 or fight.noise < FULL:
			continue
		fight.wait -= delta
		if fight.wait <= 0.0:
			fight.is_done = true
			_come(id, fight.kind)


## สู้ไปอีกหนึ่งยก เรียกจาก Expeditions
func hear_round(trip: Trip) -> void:
	_hear(trip.id, (Skirmish.standing(trip).size() * HIT + trip.foes.size() * LOUD[trip.foe_kind]) * ROUND)


func _hear(id: int, much: float) -> void:
	if not enabled or _sim.day() < next_day:
		return
	var fight: Dictionary = _fights.get_or_add(id, {"noise": 0.0, "wait": LEAD, "kind": -1, "is_done": false})
	fight.noise = minf(fight.noise + much, FULL)
	if fight.noise >= WARN and fight.kind == -1 and not fight.is_done:
		fight.kind = _who_hears(id)
		if fight.kind == -1:
			fight.is_done = true
		else:
			stirred.emit(fight.kind, _sim.expeditions.find(id) if id else null)


## ใครอยู่แถวนั้น -1 ถ้าไม่มีหรือศึกเล็กเกินไป นอกเมืองเป็นพวกเดียวกันจากรังใกล้ๆ
func _who_hears(id: int) -> int:
	if _size_of(id) == 0:
		return -1
	if id:
		return _sim.expeditions.find(id).foe_kind
	var near := NEARBY.filter(func(kind: Foe.Kind) -> bool: return kind != _sim.raids.party_kind() and _sim.raids.will_come(kind, _sim.ticks))
	return near[absi(hash([_sim.day(), _sim.world.size, _sim.raids.party()])) % near.size()] if near else -1


func _size_of(id: int) -> int:
	var trip := _sim.expeditions.find(id) if id else null
	var first := trip.foe_count if trip else _sim.raids.party()
	return clampi(roundi(first * SHARE), 1, MOST) if first >= LEAST and (id == 0 or trip) else 0


func _come(id: int, kind: Foe.Kind) -> void:
	var count := _size_of(id)
	if id:
		var trip := _sim.expeditions.find(id)
		if trip == null or trip.state != Trip.State.FIGHTING or Skirmish.odds(Skirmish.standing(trip), kind, trip.foes.size() + count) < FAIR:
			return
		_sim.expeditions.skirmish.join(trip, count)
		drawn.emit(kind, count, trip)
	else:
		var fit := _sim.villagers.filter(func(who: Villager) -> bool: return who.health >= Battle.HEALED).size()
		if _sim.raids.is_calm() or fit < _sim.villagers.size() * FIT or not _sim.raids.send(kind, count):
			return
		drawn.emit(kind, count, null)
	next_day = _sim.day() + REST_DAYS


func to_data() -> Dictionary:
	return {"enabled": enabled, "next_day": next_day, "fights": _fights.duplicate(true)}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	next_day = data.get("next_day", FIRST_DAY)
	_fights.assign(data.get("fights", {}).duplicate(true))
