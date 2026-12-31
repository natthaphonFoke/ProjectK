class_name Notices
extends RefCounted
## สิ่งที่ชาวบ้านเจอกับตัวระหว่างเดิน: ทางมืด เหนื่อยแล้วไม่มีที่นั่ง ต้องเดินอ้อมน้ำ และทางไปทำงานเดินช้า
## คนหนึ่งนับที่เดิมได้วันละครั้ง เจอกันบ่อยพอแล้วกลายเป็นข้อเสนอของชาวบ้าน (Initiatives)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { DARK, TIRED, DETOUR, SLOW }

## ดูคนละครั้งทุกกี่ tick ไม่พร้อมกัน
const CHECK_TICKS := 20
## ที่ในตารางเดียวกันกว้างเท่านี้ช่องถือเป็นที่เดียวกัน
const PATCH: Array[int] = [4, 4, 6, 6]
## รวมทุกคนแล้วเจอกี่ครั้งจึงเอามาเสนอ
const NEED: Array[float] = [8.0, 20.0, 4.0, 8.0]
## ไม่มีใครเจอซ้ำกี่วันแล้วลืม
const KEEP_DAYS := 4
const DARK_HOURS := Vector2(19.5, 5.0)
const TIRED_HOURS := Vector2(6.0, 21.0)
const TIRED := 0.65
## แสงโคมและกองไฟไปถึงกี่ช่อง หน้าต่างบ้านส่องได้ใกล้กว่า
const LAMP_REACH := 4
const WINDOW_REACH := 1
const SEAT_REACH := 7
## ช่องรอบตัวเป็นป่าตั้งแต่เท่านี้คือดงไม้ โคมในดงไม้ไม่มีใครเห็นแสง
const THICK := 3
## ทางอ้อมคือยาวกว่าระยะตรงกี่เท่า และเดินเกินกี่ช่อง
const DETOUR := 2.2
const DETOUR_MORE := 10
## ทางไปทำงานยาวเกินกี่ช่อง และเสียเวลาเพราะพื้นช้าเกินกี่ส่วน จึงกวนใจ
const SLOW_STEPS := 9
const SLOW_SHARE := 0.2
const COMMUTES: Array[Villager.Task] = [Villager.Task.GO_TO_WORK, Villager.Task.HAUL, Villager.Task.FETCH_INPUT, Villager.Task.CARRY_INPUT]
## นิสัยที่ทำให้เรื่องนั้นกวนใจกว่าคนอื่น
const BOTHERED := 1.5
const TROUBLES: Array[Traits.Kind] = [Traits.Kind.TIMID, Traits.Kind.LAZY, Traits.Kind.DILIGENT, Traits.Kind.DILIGENT]
## คนที่กำลังทำเรื่องพวกนี้ไม่ได้มองทาง
const BUSY: Array[Villager.Task] = [Villager.Task.WATCH, Villager.Task.PATROL, Villager.Task.LEAVE, Villager.Task.SET_OUT,
	Villager.Task.FIGHT, Villager.Task.MUSTER, Villager.Task.FLEE, Villager.Task.HIDE, Villager.Task.GO_TO_RESCUE, Villager.Task.CARRY, Villager.Task.GO_TO_FIRE]

var enabled := false
var _sim: Simulation
## คีย์คือ [Kind, ตาราง, ตารางปลายทาง] แต่ละเรื่องมี kind at to who{เลขคน: กี่ครั้ง} seen{เลขคน: วัน} day
var _found: Dictionary[Array, Dictionary] = {}
## ปลายทางล่าสุดที่คิดเรื่องทางอ้อมไปแล้วของแต่ละคน
var _trips: Dictionary[int, Vector2i] = {}
var _day := 0
var _lit: Dictionary[Vector2i, bool] = {}
var _seated: Dictionary[Vector2i, bool] = {}
var _version := -1


func _init(sim: Simulation) -> void:
	_sim = sim


func tick(now: int) -> void:
	if not enabled:
		return
	if _today() != _day:
		_day = _today()
		_forget_old()
	for villager in _sim.villagers:
		if (now + villager.id) % CHECK_TICKS == 0 and villager.is_walking() and villager.task not in BUSY:
			observe(villager)


## คนนี้กำลังเดินผ่านตรงนี้ จำสิ่งที่กวนใจ
func observe(villager: Villager) -> void:
	var hour := _sim.hour()
	var cell := villager.cell()
	if Shifts.is_within(hour, DARK_HOURS) and not is_lit(cell) and not is_thick(cell):
		note(Kind.DARK, villager, cell)
	if villager.tiredness >= TIRED and hour >= TIRED_HOURS.x and hour < TIRED_HOURS.y and not has_seat_near(cell):
		note(Kind.TIRED, villager, cell)
	var goal := villager.path[-1]
	if _trips.get(villager.id, Town.NOWHERE) != goal:
		_trips[villager.id] = goal
		# ระหว่างเดินลัดจุดที่ผ่านได้ถูกตัดทิ้งไปแล้ว จึงคิดทางเต็มใหม่
		var way := _sim.pathfinder.find_path(cell, goal) if _sim.pathfinder.walks_free else villager.path
		if is_detour(cell, goal, way.size()):
			note(Kind.DETOUR, villager, cell, goal)
		elif villager.task in COMMUTES and is_slow(way):
			note(Kind.SLOW, villager, cell, goal)


func note(kind: Kind, villager: Villager, at: Vector2i, to := Town.NOWHERE) -> void:
	var a := _patch(at, kind)
	var b := Vector2i.ZERO if to == Town.NOWHERE else _patch(to, kind)
	# ไปหรือกลับก็ทางเดียวกัน
	var key := [kind, a, b] if to == Town.NOWHERE or a < b else [kind, b, a]
	if not _found.has(key):
		_found[key] = {"kind": kind, "at": at, "to": to, "who": {}, "seen": {}, "day": _day}
	var entry := _found[key]
	if entry.seen.get(villager.id, -1) == _day:
		return
	entry.seen[villager.id] = _day
	entry.who[villager.id] = entry.who.get(villager.id, 0) + 1
	entry.at = at
	entry.to = to
	entry.day = _day


## เดินไปทำงานไกลและเสียเวลากับพื้นที่เดินช้า เทียบกับปูทางที่ดีที่สุดที่เมืองทำได้ตลอดสาย
func is_slow(way: Array[Vector2i]) -> bool:
	if way.size() < SLOW_STEPS:
		return false
	var fast := _sim.pathfinder.way_cost(_sim.petitions.best_way()) * way.size()
	var now := 0.0
	for cell in way:
		now += _sim.pathfinder.cost_at(cell)
	return now - fast > now * SLOW_SHARE


## เดินอ้อมไกลกว่าทางตรงมากเพราะมีน้ำขวาง
func is_detour(from: Vector2i, to: Vector2i, steps: int) -> bool:
	var straight := maxi(absi(to.x - from.x), absi(to.y - from.y))
	if steps < straight * DETOUR or steps < straight + DETOUR_MORE:
		return false
	for i in range(1, straight):
		if _sim.town.is_open_water(Vector2i(Vector2(from).lerp(Vector2(to), float(i) / straight).round())):
			return true
	return false


func is_lit(cell: Vector2i) -> bool:
	_look_around()
	return _lit.has(cell)


## อยู่ในดงไม้
func is_thick(cell: Vector2i) -> bool:
	var trees := 0
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
		if _sim.world.in_bounds(near) and _sim.world.terrain_at(near) == WorldMap.Terrain.FOREST:
			trees += 1 if near != cell else THICK
	return trees >= THICK


func has_seat_near(cell: Vector2i) -> bool:
	_look_around()
	return _seated.has(cell)


## เรื่องที่เจอบ่อยพอ เรียงจากที่กวนใจที่สุด
func pressing() -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for entry: Dictionary in _found.values():
		if strength(entry) >= NEED[entry.kind]:
			found.append(entry)
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var much := strength(a) / NEED[a.kind]
		var other := strength(b) / NEED[b.kind]
		return much > other if much != other else [a.kind, a.at] < [b.kind, b.at])
	return found


func strength(entry: Dictionary) -> float:
	var sum := 0.0
	for villager in _sim.villagers:
		if entry.who.has(villager.id):
			sum += _bother(entry, villager)
	return sum


## คนที่เจอเรื่องนี้หนักที่สุด null ถ้าไม่อยู่แล้ว
func most_bothered(entry: Dictionary) -> Villager:
	var best: Villager = null
	for villager in _sim.villagers:
		if entry.who.has(villager.id) and (best == null or _bother(entry, villager) > _bother(entry, best)):
			best = villager
	return best


func people(entry: Dictionary) -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return entry.who.has(who.id))


## เรื่องที่กวนใจคนนี้ที่สุด ว่างถ้าไม่มี
func trouble_of(villager: Villager) -> String:
	var worst := {}
	for entry: Dictionary in _found.values():
		if entry.who.get(villager.id, 0) >= 2 and (worst.is_empty() or _bother(entry, villager) > _bother(worst, villager)):
			worst = entry
	if worst.is_empty():
		return ""
	match int(worst.kind):
		Kind.DARK:
			return "เดินกลับตอนค่ำแล้วทางมืดมาก น่าจะมีโคมไฟ"
		Kind.TIRED:
			return "เดินมาเหนื่อยๆ แล้วไม่มีที่ให้นั่งพักเลย"
		Kind.SLOW:
			return "ทางไปทำงานเดินช้าทุกวัน เสียเวลาหาเงิน อยากให้ปูทางดีๆ"
	return "ต้องเดินอ้อมน้ำไกลมาก น่าจะมีสะพาน"


## แก้เรื่องนี้แล้ว ลืมเรื่องเดียวกันรอบๆ คืนคนที่เคยเจอ
func settle(kind: Kind, near: Vector2i, reach: float) -> Array[Villager]:
	var glad: Dictionary[int, bool] = {}
	for key in _found.keys():
		var entry := _found[key]
		if entry.kind == kind and (Vector2(entry.at - near).length() <= reach or (entry.to != Town.NOWHERE and Vector2(entry.to - near).length() <= reach)):
			for id: int in entry.who:
				glad[id] = true
			_found.erase(key)
	return _sim.villagers.filter(func(who: Villager) -> bool: return glad.has(who.id))


## หาทางแก้ไม่ได้ เลิกคิดเรื่องนี้จนกว่าจะเจอใหม่
func drop(entry: Dictionary) -> void:
	for key in _found.keys():
		if _found[key] == entry:
			_found.erase(key)


func to_data() -> Dictionary:
	return {"enabled": enabled, "found": _found.values().duplicate(true), "keys": _found.keys().duplicate(true), "trips": _trips.duplicate(), "day": _day}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	_found.clear()
	var keys: Array = data.get("keys", [])
	for i in keys.size():
		_found[keys[i]] = data.found[i].duplicate(true)
	_trips.assign(data.get("trips", {}))
	_day = data.get("day", 0)
	_version = -1


func _bother(entry: Dictionary, villager: Villager) -> float:
	return entry.who[villager.id] * (BOTHERED if TROUBLES[entry.kind] in villager.traits else 1.0)


static func _patch(cell: Vector2i, kind: Kind) -> Vector2i:
	return Vector2i((Vector2(cell) / PATCH[kind]).floor())


## วันใหม่เริ่มตอนเที่ยง คืนเดียวกันจึงไม่นับเป็นสองวัน
func _today() -> int:
	return Simulation.day_at(_sim.ticks + roundi(Simulation.DAY_SECONDS / Simulation.STEP / 2.0))


func _forget_old() -> void:
	for key in _found.keys():
		if _day - _found[key].day > KEEP_DAYS:
			_found.erase(key)
	var here: Dictionary[int, bool] = {}
	for villager in _sim.villagers:
		here[villager.id] = true
	for id in _trips.keys():
		if not here.has(id):
			_trips.erase(id)


## ที่สว่างและที่มีม้านั่งใกล้ๆ คิดใหม่เมื่อเมืองเปลี่ยนเท่านั้น
func _look_around() -> void:
	var town := _sim.town
	if _version == town.version:
		return
	_version = town.version
	_lit.clear()
	_seated.clear()
	for cell in Streets.lamp_cells(town):
		_spread(_lit, Rect2i(cell, Vector2i.ONE), LAMP_REACH)
	for cell in town.decor_cells():
		if town.decor_at(cell) in [Decor.LAMP, Decor.CAMPFIRE, Decor.STATUE]:
			_spread(_lit, Rect2i(cell, Vector2i.ONE), LAMP_REACH)
	for yard in town.yards:
		_spread(_lit, Rect2i(yard.cell, Vector2i.ONE), LAMP_REACH)
	for court in town.courts().courts:
		_spread(_lit, Rect2i(court.heart, Vector2i.ONE), LAMP_REACH)
	for building: Building in town.buildings.values():
		if building.is_open():
			_spread(_lit, building.footprint(), WINDOW_REACH)
	for seat in town.seats():
		_spread(_seated, Rect2i(seat, Vector2i.ONE), SEAT_REACH)


static func _spread(over: Dictionary[Vector2i, bool], from: Rect2i, reach: int) -> void:
	for cell in Town.cells_in(from.grow(reach)):
		over[cell] = true
