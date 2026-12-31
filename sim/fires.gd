class_name Fires
extends RefCounted
## ไฟไหม้: เริ่มจากเตาและปล่องไฟ ลามไปหลังที่ติดกัน คนใกล้ๆ วิ่งมาช่วยส่งถังน้ำ
## หอระฆังไฟเรียกคนได้ไกลและเร็วกว่า จอมเวทเรียกน้ำดับได้คนเดียว ไหม้หมดแล้วเหลือซากให้ซ่อมครึ่งแรง

signal started(building: Building)
signal put_out(building: Building, helpers: Array[Villager])
signal burnt(building: Building)

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_FIRE, Villager.Task.DOUSE]
const PEOPLE := 20
const CHECK_TICKS := 100
const FIGHT_TICKS := 10
## โอกาสเกิดไฟต่อวันทั้งเมือง
const CHANCE := 0.10
const SUMMER := 0.20
const GAP_DAYS := 3.0
## น้ำหนักของที่เริ่มไหม้ บ้านแต่ละหลังเท่ากับ HOME
const RISKY: Dictionary[StringName, float] = {BuildingTypes.SMITHY: 6.0, BuildingTypes.BAKERY: 5.0, BuildingTypes.KITCHEN: 4.0, BuildingTypes.TAVERN: 2.0}
const HOME := 1.0
const START := 0.22
## ต่อวินาที
const GROWS := 0.008
const PEACEFUL_MOST := 0.45
const PEACEFUL_FADES := 0.004
const BUCKET := 0.0024
const STAFF_BUCKET := 0.0050
const MAGE_WATER := 0.09
const MAGE_REACH := 7.0
## น้ำไกลเท่านี้ช่อง ส่งถังได้ช้าลงครึ่งหนึ่ง
const FAR_WATER := 12.0
const SPREADS_AT := 0.6
const SPREAD_CHANCE := 0.012
const SPREAD_GAP := 1
const MOST := 4
const NEIGHBORS := 6
const HALL_NEIGHBORS := 10
const HEARD := 14.0
const HALL_HEARD := 40.0
## ซากเหลือแรงที่ต้องซ่อมเท่านี้
const RUIN := 0.5
const HERO_FIRES := 3

var enabled := false
## อาคารที่ไหม้อยู่ -> ความแรง 0 ถึง 1
var burning: Dictionary[int, float] = {}
var next_tick := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## เรียกทุก tick
func tick(now: int) -> void:
	if not enabled:
		return
	if not burning.is_empty():
		if now % FIGHT_TICKS == 0:
			_burn(FIGHT_TICKS * Simulation.STEP)
	elif now % CHECK_TICKS == 0 and now >= next_tick and _sim.villagers.size() >= PEOPLE and _sim.raids.is_calm():
		var chance := SUMMER if _sim.season() == Seasons.Kind.SUMMER else CHANCE
		if _luck(0, 31) < chance * CHECK_TICKS * Simulation.STEP / Simulation.DAY_SECONDS:
			_start_somewhere()


func can_burn(building: Building) -> bool:
	return building.is_done() and not building.is_tent and (building.type == BuildingTypes.COTTAGE or RISKY.has(building.type)) and not burning.has(building.id)


func ignite(building: Building) -> void:
	burning[building.id] = START
	building.is_burning = true
	next_tick = _sim.ticks + roundi(GAP_DAYS * Simulation.DAY_SECONDS / Simulation.STEP)
	for who in _sim.villagers:
		if who.indoors and who.home == building.id:
			who.drop_task()
	started.emit(building)
	_call_help()


func staff() -> Array[Villager]:
	return _sim.shops.staff_of(BuildingTypes.BELL_HALL) if _sim.shops.enabled else [] as Array[Villager]


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(who: Villager, _delta: float) -> void:
	if not burning.has(who.work_building):
		who.drop_task()
	elif who.cell() != who.work_cell:
		if not who.walk_to(who.work_cell, _sim.pathfinder):
			who.drop_task()
	else:
		who.task = Villager.Task.DOUSE


func drop_cancelled() -> void:
	for id: int in burning.keys():
		if not _sim.town.buildings.has(id):
			burning.erase(id)
	for who in _sim.villagers:
		if who.task in TASKS and not burning.has(who.work_building):
			who.drop_task()


func to_data() -> Dictionary:
	return {"enabled": enabled, "burning": burning.duplicate(), "next_tick": next_tick}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	burning.assign(data.get("burning", {}))
	for id in burning:
		if _sim.town.buildings.has(id):
			_sim.town.buildings[id].is_burning = true
	next_tick = data.get("next_tick", 0)


func _start_somewhere() -> void:
	var total := 0.0
	var all: Array[Building] = []
	for building: Building in _sim.town.buildings.values():
		if can_burn(building):
			all.append(building)
			total += RISKY.get(building.type, HOME)
	var left := _luck(1, 32) * total
	for building in all:
		left -= RISKY.get(building.type, HOME)
		if left <= 0.0:
			ignite(building)
			return


func _burn(delta: float) -> void:
	_call_help()
	for id: int in burning.keys():
		var building := _sim.town.buildings[id]
		var heat := burning[id]
		heat += (GROWS if not _sim.raids.peaceful or heat < PEACEFUL_MOST else -PEACEFUL_FADES) * delta
		heat -= _water_on(building) * delta
		burning[id] = heat
		if heat <= 0.0:
			_finish(building)
		elif heat >= 1.0:
			_collapse(building)
		elif heat >= SPREADS_AT and burning.size() < MOST and _luck(id, 33) < SPREAD_CHANCE * delta:
			_spread(building)


## น้ำที่ทุกคนช่วยกันสาดต่อวินาที
func _water_on(building: Building) -> float:
	var total := 0.0
	var well := _sim.water.source_for(building.id) if building.type == BuildingTypes.COTTAGE else Vector2(_sim.water.hall_well) if _sim.town.arranges_itself else _sim.water.nearest_to(building.middle())
	var far := well.distance_to(building.middle()) if well != Vector2(Town.NOWHERE) else FAR_WATER * 2.0
	for who in _sim.villagers:
		if who.hero == Heroes.Kind.MAGE and who.task in TASKS and who.work_building == building.id and who.position.distance_to(building.middle()) <= MAGE_REACH:
			total += MAGE_WATER
		elif who.task == Villager.Task.DOUSE and who.work_building == building.id:
			total += (STAFF_BUCKET if who.post == BuildingTypes.BELL_HALL else BUCKET) / (1.0 + far / FAR_WATER)
	return total


## เรียกคนมาให้พอ คนของหอระฆังและจอมเวทมาก่อน แล้วเพื่อนบ้านที่ใกล้ที่สุด
func _call_help() -> void:
	var has_hall := not staff().is_empty()
	var heard := HALL_HEARD if has_hall else HEARD
	for id in burning:
		var building := _sim.town.buildings[id]
		var here := _sim.villagers.filter(func(who: Villager) -> bool: return who.task in TASKS and who.work_building == id)
		var short: int = (HALL_NEIGHBORS if has_hall else NEIGHBORS) - here.size()
		if short <= 0:
			continue
		var taken: Dictionary[Vector2i, bool] = {}
		for who: Villager in here:
			taken[who.work_cell] = true
		var able := _sim.villagers.filter(func(who: Villager) -> bool:
			return _can_come(who) and (_is_expert(who) or who.position.distance_to(building.middle()) <= heard))
		able.sort_custom(func(a: Villager, b: Villager) -> bool:
			return _rank(a, building) < _rank(b, building))
		for who: Villager in able.slice(0, short):
			var spot := _spot_by(building, who, taken)
			if spot == Town.NOWHERE:
				continue
			taken[spot] = true
			who.drop_task()
			who.task = Villager.Task.GO_TO_FIRE
			who.work_building = id
			who.work_cell = spot
			who.walk_to(spot, _sim.pathfinder)


static func _is_expert(who: Villager) -> bool:
	return who.post == BuildingTypes.BELL_HALL or who.hero == Heroes.Kind.MAGE


static func _rank(who: Villager, building: Building) -> float:
	return who.position.distance_to(building.middle()) - (1000.0 if _is_expert(who) else 0.0)


static func _can_come(who: Villager) -> bool:
	return who.ill <= 0.0 and who.health >= Battle.FIT and who.task not in TASKS and who.task not in Battle.TASKS \
		and who.task not in [Villager.Task.LEAVE, Villager.Task.SET_OUT] and (Traits.Kind.TIMID not in who.traits or _is_expert(who))


func _spot_by(building: Building, who: Villager, taken: Dictionary[Vector2i, bool]) -> Vector2i:
	var best := Town.NOWHERE
	for cell in Town.adjacent_cells(building):
		if not taken.has(cell) and _sim.pathfinder.is_reachable(who.cell(), cell) \
				and (best == Town.NOWHERE or who.position.distance_squared_to(cell) < who.position.distance_squared_to(best)):
			best = cell
	return best


func _finish(building: Building) -> void:
	burning.erase(building.id)
	building.is_burning = false
	var helpers: Array[Villager] = []
	for who in _sim.villagers:
		if who.task in TASKS and who.work_building == building.id:
			if who.task == Villager.Task.DOUSE or who.hero == Heroes.Kind.MAGE:
				helpers.append(who)
			who.drop_task()
	for who in helpers:
		_sim.memories.record(who, Memories.Kind.FOUGHT_FIRE)
	put_out.emit(building, helpers)
	for who in helpers:
		if who.post != BuildingTypes.BELL_HALL:
			continue
		who.helped += 1
		if who.helped >= HERO_FIRES and _sim.heroes.count() < _sim.heroes.limit():
			_sim.shops.release(who)
			_sim.heroes.rise(who, Heroes.Kind.MAGE)


func _collapse(building: Building) -> void:
	burning.erase(building.id)
	building.is_burning = false
	for who in _sim.villagers:
		if who.task in TASKS and who.work_building == building.id:
			who.drop_task()
	burnt.emit(building)
	_sim.town.burn_down(building, RUIN)


func _spread(from: Building) -> void:
	for other: Building in _sim.town.buildings.values():
		if can_burn(other) and Neighborhoods.gap_between(from.footprint(), other.footprint()) < SPREAD_GAP:
			ignite(other)
			return


## ไม่ใช้ตัวสุ่มของเกม แบบเดียวกับ Minds
func _luck(id: int, salt: int) -> float:
	return float(hash(Vector3i(_sim.ticks, id, salt)) % 100003) / 100003.0
