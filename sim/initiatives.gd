class_name Initiatives
extends RefCounted
## ความคิดริเริ่มของชาวบ้าน: ชาวบ้านสังเกตสิ่งที่ละแวกบ้านหรือเมืองยังขาด แล้วเสนอลงมือสร้างเองพร้อมบอกเหตุผล
## ผู้เล่นกด "ฟังขึ้น ทำเลย" หรือ "ฟังไม่ขึ้น ห้ามก่อน" ได้ หรือเปิดโหมดอัตโนมัติให้ชาวบ้านลงมือเองเมื่อครบเวลา

signal changed
signal proposed(item: Dictionary)
signal acted(item: Dictionary, by_self: bool)
signal vetoed(item: Dictionary)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
enum Kind { ROAD, WELL, DECOR, BUILDING, FESTIVAL, COOP_HOME }

## เวลาที่รอให้เจ้าเมืองพิจารณา ก่อนชาวบ้านลงมือเองเมื่อเปิดโหมดอัตโนมัติ (วินาที)
const PATIENCE := 45.0
## ระยะห่างขั้นต่ำระหว่างข้อเสนอแต่ละครั้ง (วินาทีในเกม)
const GAP_SECONDS := 130.0
## ระยะห่างเมื่อเจ้าเมืองห้ามข้อเสนอชนิดนั้น (วัน)
const VETO_DAYS := 1
## เริ่มเสนอตั้งแต่ชั่วโมงนี้ถึงชั่วโมงนี้ (ไม่กวนตอนดึก)
const HOURS := Vector2(8.5, 19.5)
## ความยาวถนนเชื่อมบ้านสูงสุดที่ชาวบ้านจะช่วยปูเอง (ช่อง)
const MAX_ROAD_STEPS := 14
## ของที่ต้องเหลือสำรองในคลังหลังสร้างอาคารหรือของตกแต่ง
const RESERVE := 12
## เหรียญรวมที่เพื่อนบ้านต้องลงขันกันจากกระเป๋าส่วนตัว (purse) เพื่อยุบแปลงสร้างบ้านเวล 2 / เวล 3 ร่วมกัน
const COOP_COINS: Array[int] = [0, 30, 90]
## ขนาดแปลงใหญ่ที่ชาวบ้านร่วมเงินสร้างในแต่ละเวล (เวล 2 -> 2x2 หิน+ไม้ 2 ชั้น, เวล 3 -> คฤหาสน์ 4x4 หรือ 3x3)
const COOP_SIZES: Dictionary[int, Array] = {
	1: [Vector2i(2, 2)],
	2: [Vector2i(4, 4), Vector2i(3, 3)],
}
## อาคารที่ชาวบ้านเสนอสร้างเองได้ และอัตราส่วนคนต่อหนึ่งหลัง
const BUILDING_PEOPLE: Dictionary[StringName, float] = {
	BuildingTypes.FARM: 10.0,
	BuildingTypes.HUNTER: 14.0,
	BuildingTypes.FISHERY: 14.0,
	BuildingTypes.ORCHARD: 14.0,
	BuildingTypes.BAKERY: 16.0,
	BuildingTypes.TAVERN: 24.0,
	BuildingTypes.THEATER: 28.0,
	BuildingTypes.STOREHOUSE: 22.0,
}
const BUILDING_NEEDS: Dictionary[StringName, StringName] = {
	BuildingTypes.BAKERY: BuildingTypes.FARM,
	BuildingTypes.TAVERN: BuildingTypes.FARM,
}
## ถ้าหลังเดิมอยู่ใกล้กว่านี้ ชาวบ้านจะอธิบายเหตุผลชัดๆ ว่าทำไมยังอยากสร้างเพิ่ม
const NEAR_DUPLICATE := 12.0

## เปิดระบบในเกมจริง (Main เปิดให้อัตโนมัติ ส่วนการทดสอบแยกเปิดเองเพื่อไม่กวนชุดเทสต์เดิม)
var enabled := false
## เมื่อครบเวลาโดยผู้เล่นไม่ห้าม ชาวบ้านลงมือทำเองทันที
var auto_act := true
## ข้อเสนอที่รออยู่ ว่างถ้าไม่มี
var pending: Dictionary = {}
var next_tick := 0
## คูลดาวน์แยกตามคีย์ (เช่น "0" หรือ "3:bakery") -> วันที่จะกลับมาเสนอได้
var _cooldowns: Dictionary = {}
var _sim: Simulation
var _rng: RandomNumberGenerator


func _init(sim: Simulation, rng: RandomNumberGenerator) -> void:
	_sim = sim
	_rng = rng
	next_tick = Raids.tick_of(1, 10.5)


func set_auto_act(on: bool) -> void:
	if auto_act == on:
		return
	auto_act = on
	changed.emit()


func tick(now: int, delta: float) -> void:
	if not enabled:
		return
	if not pending.is_empty():
		pending.time_left = maxf(float(pending.time_left) - delta, 0.0)
		if float(pending.time_left) <= 0.0:
			if auto_act:
				_execute(true)
			else:
				_clear_pending(now)
		return
	if now < next_tick or not _sim.raids.is_calm():
		return
	var hour := _sim.hour()
	if hour < HOURS.x or hour >= HOURS.y:
		return
	if not _sim.stories.pending.is_empty():
		next_tick = now + roundi(30.0 / Simulation.STEP)
		return
	if not propose_now():
		next_tick = now + roundi(45.0 / Simulation.STEP)


## สำรวจความต้องการจริงของเมืองแล้วสร้างข้อเสนอ 1 ข้อ คืน true ถ้ามีเรื่องน่าเสนอ
func propose_now() -> bool:
	if not pending.is_empty() or _sim.villagers.is_empty():
		return false
	var builders: Array[Callable] = [_propose_road, _propose_well, _propose_coop_home, _propose_building, _propose_decor, _propose_festival]
	for builder in builders:
		var item: Dictionary = builder.call()
		if not item.is_empty():
			item["time_left"] = PATIENCE
			pending = item
			proposed.emit(pending)
			changed.emit()
			return true
	return false


## เจ้าเมืองเห็นด้วย ให้ลงมือทันที
func approve() -> bool:
	if pending.is_empty():
		return false
	return _execute(false)


## เจ้าเมืองห้าม ข้อเสนอนี้จะถูกยกเลิกและไม่เสนอซ้ำในวันเดียวกัน
func veto() -> void:
	if pending.is_empty():
		return
	var item := pending
	_cooldowns[_key_of(item)] = _sim.day() + VETO_DAYS
	_clear_pending(_sim.ticks)
	vetoed.emit(item)


func _clear_pending(now: int) -> void:
	pending = {}
	next_tick = now + roundi(GAP_SECONDS / Simulation.STEP)
	changed.emit()


func _key_of(item: Dictionary) -> String:
	var target: String = str(item.get("target", ""))
	return "%d:%s" % [int(item.kind), target]


func _is_cooling(kind: Kind, target: StringName = &"") -> bool:
	var key := "%d:%s" % [int(kind), str(target)]
	return int(_cooldowns.get(key, 0)) > _sim.day()


func _execute(by_self: bool) -> bool:
	var item := pending
	var ok := false
	match int(item.kind):
		Kind.ROAD:
			var path: Array[Vector2i] = []
			path.assign(item.path)
			ok = _sim.town.place_road(path, int(item.way))
		Kind.WELL:
			ok = _sim.place_decor(Decor.WELL, item.cell as Vector2i)
		Kind.DECOR:
			ok = _sim.place_decor(StringName(item.target), item.cell as Vector2i)
		Kind.BUILDING:
			var site := _sim.build(StringName(item.target), item.cell as Vector2i)
			ok = site != null
			if site:
				site.keeper = int(item.who)
		Kind.FESTIVAL:
			ok = _sim.festival.hold(_sim.day(), _sim.hour(), _sim.raids.is_calm())
		Kind.COOP_HOME:
			ok = _execute_coop_home(item)
	var proposer := _villager_by_id(int(item.who))
	if ok and proposer:
		_sim.memories.record(proposer, Memories.Kind.TALKED)
	if not ok:
		_cooldowns[_key_of(item)] = _sim.day() + 1
	_clear_pending(_sim.ticks)
	if ok:
		acted.emit(item, by_self)
	return ok


func _villager_by_id(id: int) -> Villager:
	for v in _sim.villagers:
		if v.id == id:
			return v
	return null


func _speaker(near_home: int = 0) -> Villager:
	if near_home != 0:
		for v in _sim.villagers:
			if v.home == near_home:
				return v
	if _sim.villagers.is_empty():
		return null
	return _sim.villagers[_rng.randi_range(0, _sim.villagers.size() - 1)]


## 1) บ้านหรืออาคารที่ยังไม่ติดถนน: ชาวบ้านหาแนวทางเชื่อมสั้นที่สุดไปหาถนนใกล้สุด
func _propose_road() -> Dictionary:
	if _is_cooling(Kind.ROAD):
		return {}
	var town := _sim.town
	var roads := town.road_cells()
	if roads.is_empty():
		return {}
	for building: Building in town.buildings.values():
		if not building.is_done() or building.on_road or building.type == BuildingTypes.TOWN_HALL:
			continue
		var path := _shortest_road_to_network(building)
		if path.is_empty():
			continue
		var cost := town.path_cost(path)
		if not town.stock.missing(cost).is_empty():
			continue
		var who := _speaker(building.id)
		if who == null:
			continue
		var way: Streets.Way = Streets.Way.COBBLE if town.era > 0 else Streets.Way.GRAVEL
		var bname: String = BuildingTypes.NAMES.get(building.type, "อาคาร")
		var reason := "%sยังไม่ติดถนน เดินเข้าออกและขนของลำบาก ขอช่วยกันปู%sเชื่อมไปถนนใหญ่ %d ช่องนะ" % [bname, Streets.WAY_NAMES[way], path.size()]
		return {
			"kind": Kind.ROAD, "who": who.id, "who_name": who.name,
			"title": "ชาวบ้านขอปูถนนเชื่อม%s" % bname,
			"reason": reason, "cell": path[0], "path": path, "way": int(way),
			"target": &"", "cost": cost, "is_near_existing": false,
		}
	return {}


## หาเส้นทางปูถนนสั้นที่สุดจากขอบอาคารที่ยังไม่ติดถนน ไปยังถนนเดิมที่มีอยู่แล้ว
func _shortest_road_to_network(building: Building) -> Array[Vector2i]:
	var town := _sim.town
	var starts: Array[Vector2i] = []
	var came: Dictionary[Vector2i, Vector2i] = {}
	var dist: Dictionary[Vector2i, int] = {}
	var fp := building.footprint()
	for cell in Town.cells_in(fp.grow(1)):
		if fp.has_point(cell) or not _is_cardinal_adjacent(fp, cell):
			continue
		if town.has_road(cell):
			return []
		if town.check_road(cell) == Town.BuildError.OK and not town.is_water(cell):
			starts.append(cell)
			came[cell] = cell
			dist[cell] = 1
	var head := 0
	var goal := Town.NOWHERE
	while head < starts.size():
		var cur := starts[head]
		head += 1
		var d := dist[cur]
		for step in Town.NEIGHBORS:
			var nxt := cur + step
			if town.has_road(nxt):
				goal = cur
				break
			if d < MAX_ROAD_STEPS and not came.has(nxt) and town.check_road(nxt) == Town.BuildError.OK and not town.is_water(nxt):
				came[nxt] = cur
				dist[nxt] = d + 1
				starts.append(nxt)
		if goal != Town.NOWHERE:
			break
	if goal == Town.NOWHERE:
		return []
	var path: Array[Vector2i] = [goal]
	while came[path[-1]] != path[-1]:
		path.append(came[path[-1]])
	path.reverse()
	return path if town.check_path(path) == Town.BuildError.OK else []


static func _is_cardinal_adjacent(fp: Rect2i, cell: Vector2i) -> bool:
	var on_x := cell.x >= fp.position.x and cell.x < fp.end.x
	var on_y := cell.y >= fp.position.y and cell.y < fp.end.y
	return (on_x and (cell.y == fp.position.y - 1 or cell.y == fp.end.y)) \
		or (on_y and (cell.x == fp.position.x - 1 or cell.x == fp.end.x))


## 2) ย่านบ้านขาดน้ำ: ชาวบ้านขอขุดบ่อน้ำใกล้บ้าน
func _propose_well() -> Dictionary:
	if _is_cooling(Kind.WELL, Decor.WELL):
		return {}
	var town := _sim.town
	var cost := Decor.cost_of(Decor.WELL)
	if not _can_spare(cost):
		return {}
	var dry: Array[Building] = []
	for b: Building in town.buildings.values():
		if b.is_done() and b.type == BuildingTypes.COTTAGE and _sim.water.is_short(b.id):
			dry.append(b)
	if dry.is_empty():
		return {}
	var target_home := dry[0]
	var spot := _free_decor_near(target_home.origin, 4)
	if spot == Town.NOWHERE:
		return {}
	var who := _speaker(target_home.id)
	if who == null:
		return {}
	var served := dry.filter(func(b: Building) -> bool: return b.middle().distance_to(Vector2(spot)) <= Water.WELL_REACH).size()
	var reason := "บ้านแถวนี้ต้องเดินไกลไปตักน้ำที่ศาลากลางทุกวัน ถ้าขุดบ่อน้ำตรงนี้เพื่อนบ้านละแวกนี้ %d หลังจะได้มีน้ำใช้ใกล้บ้าน" % maxi(served, 1)
	return {
		"kind": Kind.WELL, "who": who.id, "who_name": who.name,
		"title": "ชาวบ้านขอขุดบ่อน้ำประจำย่าน",
		"reason": reason, "cell": spot, "path": [], "way": 0,
		"target": Decor.WELL, "cost": cost, "is_near_existing": false,
	}


## 3) เมืองขาดอาหาร / คลังใกล้เต็ม / คนแน่นเกินกำลังอาคารเดิม: เสนอสร้างอาคารพร้อมเหตุผล (แม้มีของเดิมใกล้ๆ)
func _propose_building() -> Dictionary:
	var town := _sim.town
	if town.sites().size() >= 2:
		return {}
	var people := maxi(_sim.residents().size(), 1)
	var food_short := town.stock.food() < people * Needs.MEAL * 3
	var peak_stock := _peak_stock()
	var stock_full := peak_stock >= int(town.stock.capacity * 0.85)
	var choices: Array[StringName] = [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD, BuildingTypes.BAKERY, BuildingTypes.STOREHOUSE, BuildingTypes.TAVERN, BuildingTypes.THEATER]
	for type in choices:
		if _is_cooling(Kind.BUILDING, type):
			continue
		if BuildingTypes.ERAS.get(type, 0) > town.era:
			continue
		if BUILDING_NEEDS.has(type) and not town.has_any(BUILDING_NEEDS[type]):
			continue
		var have := town.count_of(type)
		var want := ceili(float(people) / BUILDING_PEOPLE[type])
		if type == BuildingTypes.STOREHOUSE:
			want = maxi(want, have + 1) if stock_full else have
		elif type in [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD] and food_short:
			want = maxi(want, have + 1)
		if have >= want:
			continue
		var cost := BuildingTypes.cost_of(type)
		if not _can_spare(cost):
			continue
		var spot := _find_building_spot(type)
		if spot == Town.NOWHERE:
			continue
		var who := _speaker()
		if who == null:
			continue
		var nearest_dist := _nearest_of_type(type, spot)
		var bname: String = BuildingTypes.NAMES[type]
		var is_near := nearest_dist < NEAR_DUPLICATE
		var reason := ""
		if have == 0:
			if type in [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD]:
				reason = "เมืองเรายังไม่มี%sเลย ตอนนี้เสบียงเริ่มร่อยหรอ ขอสร้างตรงนี้ไว้หาอาหารให้ทุกคน" % bname
			elif type == BuildingTypes.STOREHOUSE:
				reason = "คลังที่ศาลากลางเริ่มแน่นแล้ว (%d/%d) ขอสร้าง%sเพิ่มเพื่อเก็บของไม่ให้ล้น" % [peak_stock, town.stock.capacity, bname]
			else:
				reason = "เมืองเรามีคน %d คนแล้วแต่ยังไม่มี%sเลย ถ้าเปิดตรงนี้ชาวบ้านจะได้ใช้กันทั่วถึง" % [people, bname]
		elif is_near:
			# ตอบโจทย์เจ้าของตรงๆ: อธิบายชัดๆ ว่าทำไมอยากสร้างเพิ่มทั้งๆ ที่มีของเดิมอยู่ใกล้ๆ
			if type == BuildingTypes.STOREHOUSE:
				reason = "แม้จะมี%sอยู่ห่างออกไปแค่ %d ช่อง แต่คลังตอนนี้แน่นถึง %d/%d แล้ว ของใหม่เก็บไม่ทัน ขอสร้างเสริมอีกหลังนะ" % [bname, roundi(nearest_dist), peak_stock, town.stock.capacity]
			elif food_short and type in [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD]:
				reason = "แม้จะมี%sอยู่ห่างแค่ %d ช่อง แต่อาหารในคลังเหลือน้อยสำหรับคน %d คน หลังเดิมผลิตไม่ทัน ขอเปิดอีกหลังช่วยกันทำ" % [bname, roundi(nearest_dist), people]
			else:
				reason = "แม้จะมี%sอยู่ห่างออกไปแค่ %d ช่อง แต่ตอนนี้เมืองโตเป็น %d คนแล้ว หลังเดิมคนแน่นคิวยาว ขอเปิดเพิ่มตรงนี้ช่วยแบ่งเบา" % [bname, roundi(nearest_dist), people]
		else:
			reason = "%sเดิมอยู่ไกลจากย่านนี้ถึง %d ช่อง ชาวบ้านฝั่งนี้เดินไปกลับเสียเวลา ขอตั้งเพิ่มฝั่งนี้สักหลังนะ" % [bname, roundi(nearest_dist)]
		return {
			"kind": Kind.BUILDING, "who": who.id, "who_name": who.name,
			"title": "ชาวบ้านขอสร้าง%s%s" % [bname, "เพิ่ม" if have > 0 else ""],
			"reason": reason, "cell": spot, "path": [], "way": 0,
			"target": type, "cost": cost, "is_near_existing": is_near,
		}
	return {}


## 4) แต่งละแวกบ้านให้น่าอยู่: โคมไฟ ม้านั่ง หรือกระบะดอกไม้
func _propose_decor() -> Dictionary:
	var town := _sim.town
	var homes: Array[Building] = []
	for b: Building in town.buildings.values():
		if b.is_done() and b.type == BuildingTypes.COTTAGE and b.on_road:
			homes.append(b)
	if homes.size() < 2:
		return {}
	var picks: Array[Array] = [
		[Decor.SEAT, "แถวนี้ยังไม่มีที่นั่งพักตอนเย็นเลย ขอวางม้านั่งไว้ให้เพื่อนบ้านมานั่งคุยกันหลังเลิกงาน"],
		[Decor.LAMP, "ซอยแถวนี้ตอนค่ำค่อนข้างมืด เดินกลับบ้านลำบาก ขอตั้งโคมไฟไว้ตรงมุมนี้สักต้นนะ"],
		[Decor.PLANTER, "มุมบ้านแถวนี้ยังดูโล่งๆ ถ้าทำสวนดอกไม้ขอบหินไว้ตรงนี้ย่านบ้านจะสดชื่นน่าอยู่ขึ้นเยอะ"],
	]
	for entry: Array in picks:
		var kind_name: StringName = entry[0]
		if _is_cooling(Kind.DECOR, kind_name):
			continue
		var cost := Decor.cost_of(kind_name)
		if not _can_spare(cost):
			continue
		for home in homes:
			if _has_decor_near(home.origin, kind_name, Decor.RANGE):
				continue
			var spot := _free_decor_near(home.origin, 3)
			if spot == Town.NOWHERE:
				continue
			var who := _speaker(home.id)
			if who == null:
				continue
			return {
				"kind": Kind.DECOR, "who": who.id, "who_name": who.name,
				"title": "ชาวบ้านขอวาง%sแต่งย่านบ้าน" % Decor.NAMES[kind_name],
				"reason": entry[1], "cell": spot, "path": [], "way": 0,
				"target": kind_name, "cost": cost, "is_near_existing": false,
			}
	return {}


## 5) ชวนจัดงานเทศกาลเมื่อทุกคนทำงานหนักมาหลายวันและของพร้อม
func _propose_festival() -> Dictionary:
	if _is_cooling(Kind.FESTIVAL) or _sim.hour() >= Festival.OPEN - 1.5:
		return {}
	if _sim.festival.check_hold(_sim.day(), _sim.raids.is_calm()) != Festival.HoldError.OK:
		return {}
	var avg_mood := 0.0
	for v in _sim.villagers:
		avg_mood += v.mood
	avg_mood /= maxi(_sim.villagers.size(), 1)
	if avg_mood > 0.74 and _sim.day() - _sim.festival.last_day < 5:
		return {}
	var who := _speaker()
	if who == null:
		return {}
	var hall_pos := _sim.world.size / 2
	var cost := _sim.festival.cost()
	var reason := "ทุกคนทำงานหนักกันมาหลายวันแล้ว แถมในคลังมีเอลกับอาหารเหลือเฟือ ขอจัดงานเทศกาลเย็นนี้ที่ลานกลางเมืองให้ทุกคนได้มารวมตัวเฮฮากันนะ!"
	return {
		"kind": Kind.FESTIVAL, "who": who.id, "who_name": who.name,
		"title": "ชาวบ้านชวนจัดงานเทศกาลเย็นนี้",
		"reason": reason, "cell": hall_pos, "path": [], "way": 0,
		"target": &"festival", "cost": cost, "is_near_existing": false,
	}


func _peak_stock() -> int:
	var best := 0
	for kind: int in Goods.Kind.values():
		best = maxi(best, _sim.town.stock.amount(kind as Goods.Kind))
	return best


func _can_spare(cost: Dictionary[int, int]) -> bool:
	for kind in cost:
		if _sim.town.stock.amount(kind) < cost[kind] + RESERVE:
			return false
	return true


func _has_decor_near(center: Vector2i, type: StringName, radius: int) -> bool:
	for cell in _sim.town.decor_cells():
		if _sim.town.decor_at(cell) == type and Vector2(cell - center).length() <= radius:
			return true
	return false


func _free_decor_near(center: Vector2i, radius: int) -> Vector2i:
	var best := Town.NOWHERE
	var best_score := INF
	for cell in Town.cells_in(Rect2i(center - Vector2i(radius, radius), Vector2i(radius * 2 + 1, radius * 2 + 1))):
		if _sim.check_decor(Decor.WELL, cell) != Town.BuildError.OK:
			continue
		if _sim.town.quarter.has(cell):
			continue
		var near_road := Town.NEIGHBORS.any(func(s: Vector2i) -> bool: return _sim.town.has_road(cell + s))
		var score := Vector2(cell - center).length() - (1.5 if near_road else 0.0)
		if score < best_score:
			best_score = score
			best = cell
	return best


func _nearest_of_type(type: StringName, origin: Vector2i) -> float:
	var best := INF
	var at := Vector2(origin)
	for b: Building in _sim.town.buildings.values():
		if b.type == type:
			best = minf(best, b.middle().distance_to(at))
	return best


func _find_building_spot(type: StringName) -> Vector2i:
	var town := _sim.town
	var size: int = BuildingTypes.SIZES[type]
	var best := Town.NOWHERE
	var best_score := -INF
	var seen: Dictionary[Vector2i, bool] = {}
	for road in town.road_cells():
		for cell in Town.cells_in(Rect2i(road - Vector2i(size, size), Vector2i(size * 2 + 1, size * 2 + 1))):
			if seen.has(cell):
				continue
			seen[cell] = true
			if town.check_building(type, cell) != Town.BuildError.OK:
				continue
			var fp := Rect2i(cell, Vector2i(size, size))
			if Town.cells_in(fp).any(func(c: Vector2i) -> bool: return town.quarter.has(c)):
				continue
			var touches_road := Town.cells_in(fp.grow(1)).any(func(c: Vector2i) -> bool: return not fp.has_point(c) and town.has_road(c))
			if not touches_road:
				continue
			var score := -Vector2(cell - _sim.world.size / 2).length() * 0.15
			var far_same := _nearest_of_type(type, cell)
			if far_same < INF:
				score += minf(far_same, 16.0) * 0.25
			if type == BuildingTypes.HUNTER:
				score += Production.hunting_efficiency(town.world, fp) * 5.0
			elif type == BuildingTypes.FISHERY:
				score += Production.fishing_efficiency(town.world, fp) * 5.0
			if score > best_score:
				best_score = score
				best = cell
	return best


## เพื่อนบ้านที่อยู่บ้านติดกัน สนิทกัน และช่วยกันเก็บเงินในกระเป๋าส่วนตัวครบ เสนอยุบแปลงรวมพื้นที่สร้างบ้านเวล 2 / เวล 3 อยู่ด้วยกัน
func _propose_coop_home() -> Dictionary:
	var town := _sim.town
	if town.count_of(BuildingTypes.TAVERN) <= 0:
		return {}
	for target_tier: int in [2, 1]:
		var key := StringName("coop_%d" % target_tier)
		if _is_cooling(Kind.COOP_HOME, key):
			continue
		if BuildingTypes.TIER_ERAS[target_tier] > town.era:
			continue
		var plan := _find_coop_home_plan(target_tier)
		if plan.is_empty():
			continue
		var rect: Rect2i = plan.rect
		var homes: Array[Building] = plan.homes
		var residents: Array[Villager] = plan.residents
		var leader: Villager = residents[0]
		for v in residents:
			if v.purse > leader.purse:
				leader = v
		var names_list: Array[String] = []
		for i in mini(residents.size(), 3):
			names_list.append(residents[i].name)
		var people_text := ", ".join(PackedStringArray(names_list))
		if residents.size() > 3:
			people_text += " และพวกอีก %d คน" % (residents.size() - 3)
		var tier_label := "บ้านหิน-ไม้ 2 ชั้น" if target_tier == 1 else "คฤหาสน์ใหญ่"
		var title := "เพื่อนบ้านรวมเงินสร้างบ้านหิน-ไม้ 2 ชั้น" if target_tier == 1 else "ชาวบ้านรวมทุนสร้างคฤหาสน์ใหญ่ร่วมกัน"
		var reason := "%s (%d หลังติดกัน) สนิทกันและช่วยกันลงขันเก็บเงินได้ %d เหรียญแล้ว อยากยุบแปลงรวมพื้นที่สร้าง%s (%d×%d) อยู่ด้วยกันนะ" % [
			people_text, homes.size(), int(plan.pooled), tier_label, rect.size.x, rect.size.y]
		var home_ids: Array[int] = []
		for h in homes:
			home_ids.append(h.id)
		var resident_ids: Array[int] = []
		for v in residents:
			resident_ids.append(v.id)
		return {
			"kind": Kind.COOP_HOME, "who": leader.id, "who_name": leader.name,
			"title": title, "reason": reason, "cell": rect.position,
			"rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
			"home_ids": home_ids, "resident_ids": resident_ids,
			"target_tier": target_tier, "coin_price": COOP_COINS[target_tier],
			"cost": plan.cost, "target": key, "is_near_existing": false,
		}
	return {}


func _find_coop_home_plan(target_tier: int) -> Dictionary:
	var town := _sim.town
	var coin_goal := COOP_COINS[target_tier]
	var residents_by_home: Dictionary[int, Array] = {}
	for v in _sim.villagers:
		residents_by_home.get_or_add(v.home, []).append(v)
	var seeds: Array[Building] = []
	for b: Building in town.buildings.values():
		if b.type == BuildingTypes.COTTAGE and b.is_done() and b.connected and b.tier < target_tier and b.tier >= target_tier - 1:
			seeds.append(b)
	if seeds.size() < 2:
		return {}
	var best: Dictionary = {}
	var best_score := -INF
	var tested: Dictionary[Rect2i, bool] = {}
	for seed_home in seeds:
		for sz: Vector2i in COOP_SIZES[target_tier]:
			var mat_cost := BuildingTypes.home_upgrade_cost(sz.x * sz.y, target_tier)
			if not _has_stock_with_reserve(mat_cost):
				continue
			for dx in range(-sz.x + 1, 1):
				for dy in range(-sz.y + 1, 1):
					var rect := Rect2i(seed_home.origin + Vector2i(dx, dy), sz)
					if tested.has(rect):
						continue
					tested[rect] = true
					var group_homes := _collect_mergeable_homes(rect, target_tier)
					if group_homes.size() < 2:
						continue
					if not _rect_touches_road(rect):
						continue
					var residents: Array[Villager] = []
					var pooled := 0
					for h in group_homes:
						for v: Villager in residents_by_home.get(h.id, []):
							residents.append(v)
							pooled += v.purse
					if residents.size() < 2 or pooled < coin_goal:
						continue
					var bond_sum := 0.0
					var pairs := 0
					var has_rival := false
					for i in residents.size():
						for j in range(i + 1, residents.size()):
							var b_val := _sim.bonds.between(residents[i], residents[j])
							if b_val <= Bonds.RIVAL:
								has_rival = true
								break
							bond_sum += b_val
							pairs += 1
						if has_rival:
							break
					if has_rival:
						continue
					var avg_bond := bond_sum / float(maxi(pairs, 1))
					var score := group_homes.size() * 2.5 + avg_bond * 3.0 + float(rect.get_area()) * 0.25 + float(pooled) * 0.01
					if score > best_score:
						best_score = score
						best = {"rect": rect, "homes": group_homes, "residents": residents, "pooled": pooled, "cost": mat_cost}
	return best


func _collect_mergeable_homes(rect: Rect2i, target_tier: int) -> Array[Building]:
	var town := _sim.town
	var found: Dictionary[int, Building] = {}
	for cell in Town.cells_in(rect):
		if not town.world.in_bounds(cell) or town.world.is_barrier(cell) or town.world.is_fall(cell) \
				or town.has_road(cell) or town.decor_at(cell) != &"":
			return []
		var other := town.building_at(cell)
		if other == null:
			continue
		if other.type != BuildingTypes.COTTAGE or not other.is_done() or other.tier >= target_tier or other.is_merged():
			return []
		found[other.id] = other
	var result: Array[Building] = []
	for h: Building in found.values():
		# ห้ามตัดครึ่งบ้านข้างๆ ที่ยื่นออกนอกกรอบแปลงใหม่
		for cell in h.cells():
			if not rect.has_point(cell):
				return []
		result.append(h)
	return result


func _rect_touches_road(rect: Rect2i) -> bool:
	var town := _sim.town
	for cell in Town.cells_in(rect.grow(1)):
		if not rect.has_point(cell) and _is_cardinal_adjacent(rect, cell) and town.has_road(cell):
			return true
	return false


func _has_stock_with_reserve(cost: Dictionary[int, int]) -> bool:
	for kind in cost:
		if _sim.town.stock.amount(kind) < cost[kind] + RESERVE:
			return false
	return true


func _execute_coop_home(item: Dictionary) -> bool:
	var town := _sim.town
	var raw_rect: Array = item.get("rect", [])
	if raw_rect.size() != 4:
		return false
	var rect := Rect2i(int(raw_rect[0]), int(raw_rect[1]), int(raw_rect[2]), int(raw_rect[3]))
	var target_tier := int(item.get("target_tier", 1))
	var coin_price := int(item.get("coin_price", COOP_COINS[clampi(target_tier, 0, BuildingTypes.MAX_TIER)]))
	var homes: Array[Building] = []
	for hid in item.get("home_ids", []):
		var h: Building = town.buildings.get(int(hid))
		if h == null or not h.is_done() or h.tier >= target_tier:
			return false
		homes.append(h)
	if homes.size() < 2:
		return false
	var residents: Array[Villager] = []
	var savings := 0
	for vid in item.get("resident_ids", []):
		var v := _villager_by_id(int(vid))
		if v != null:
			residents.append(v)
			savings += v.purse
	if residents.is_empty() or savings < coin_price:
		return false
	var cost: Dictionary[int, int] = {}
	cost.assign(item.get("cost", {}))
	if not town.stock.missing(cost).is_empty():
		return false
	var merged := town.merge_homes_to_tier(homes, rect, target_tier)
	if merged == null:
		return false
	town.stock.spend(cost)
	# หักเงินลงขันจากกระเป๋าส่วนตัวตามสัดส่วนแล้วส่งเข้าคลังเหรียญเมือง
	var left := coin_price
	for v in residents:
		var part := mini(ceili(coin_price * v.purse / float(savings)), mini(v.purse, left))
		v.purse -= part
		left -= part
		v.home = merged.id
		_sim.memories.record(v, Memories.Kind.SAVED_UP)
	_sim.trade.earn(coin_price - left)
	# เพื่อนบ้านที่ลงขันย้ายมาอยู่บ้านใหญ่ด้วยกันสนิทกันมากขึ้น
	for i in residents.size():
		for j in range(i + 1, residents.size()):
			_sim.bonds.bring_closer(residents[i], residents[j], 0.12)
	return true


func to_data() -> Dictionary:
	return {
		"enabled": enabled,
		"auto_act": auto_act,
		"next_tick": next_tick,
		"cooldowns": _cooldowns.duplicate(),
		"pending": pending.duplicate(true),
	}


func load_data(data: Dictionary, now: int) -> void:
	enabled = bool(data.get("enabled", enabled))
	auto_act = bool(data.get("auto_act", true))
	next_tick = int(data.get("next_tick", now + roundi(GAP_SECONDS / Simulation.STEP)))
	_cooldowns = data.get("cooldowns", {}).duplicate()
	pending = data.get("pending", {}).duplicate(true)
	changed.emit()
