class_name Initiatives
extends RefCounted
## ความคิดริเริ่มของชาวบ้าน: ชาวบ้านสังเกตสิ่งที่ละแวกบ้านหรือเมืองยังขาด แล้วเสนอลงมือสร้างเองพร้อมบอกเหตุผล
## ผู้เล่นกด "ฟังขึ้น ทำเลย" หรือ "ฟังไม่ขึ้น ห้ามก่อน" ได้ หรือเปิดโหมดอัตโนมัติให้ชาวบ้านลงมือเองเมื่อครบเวลา

signal changed
signal proposed(item: Dictionary)
signal acted(item: Dictionary, by_self: bool)
signal vetoed(item: Dictionary)

## ต่อท้ายเท่านั้น เพราะอยู่ในไฟล์บันทึก
## 6 จองไว้ให้บ้านที่เพื่อนบ้านลงขันกัน
enum Kind { ROAD, WELL, DECOR, BUILDING, FESTIVAL, TREES, BRIDGE = 7 }

## เวลาที่รอให้เจ้าเมืองพิจารณา ก่อนชาวบ้านลงมือเองเมื่อเปิดโหมดอัตโนมัติ (วินาที)
const PATIENCE := 45.0
## ข้อเสนอที่เจ้าเมืองย้ายจุดให้ได้
const MOVABLE: Array[Kind] = [Kind.WELL, Kind.DECOR, Kind.BUILDING]
## ระยะห่างขั้นต่ำระหว่างข้อเสนอแต่ละครั้ง (วินาทีในเกม)
const GAP_SECONDS := 130.0
## ระยะห่างเมื่อเจ้าเมืองห้ามข้อเสนอชนิดนั้น (วัน)
const VETO_DAYS := 1
## ห้ามเรื่องที่ชาวบ้านเจอกับตัว ที่เดิมเงียบไปนานกว่า
const VETO_NOTICE_DAYS := 3
## เริ่มเสนอตั้งแต่ชั่วโมงนี้ถึงชั่วโมงนี้ (ไม่กวนตอนดึก)
const HOURS := Vector2(8.5, 19.5)
## ความยาวถนนเชื่อมบ้านสูงสุดที่ชาวบ้านจะช่วยปูเอง (ช่อง)
const MAX_ROAD_STEPS := 14
## ของที่ต้องเหลือสำรองในคลังหลังสร้างอาคารหรือของตกแต่ง
const RESERVE := 12
const MOST_TREES := 8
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
	BuildingTypes.KITCHEN: 22.0,
	BuildingTypes.CARVER: 30.0,
	BuildingTypes.TAILOR: 30.0,
	BuildingTypes.ARMORY: 40.0,
	BuildingTypes.HERBALIST: 30.0,
	BuildingTypes.BELL_HALL: 32.0,
	BuildingTypes.GUARD_HALL: 45.0,
	BuildingTypes.INFIRMARY: 40.0,
	BuildingTypes.GUILD_HALL: 150.0,
}
## มีฮีโร่เท่านี้แล้วจึงมีคนเสนอสร้างหอกิลด์
const GUILD_HEROES := 2
## คนกี่คนต่อที่ทำอาหารหนึ่งหลังเป็นอย่างมาก แม้อาหารขาดก็ไม่ขอเกินนี้ ไร่หนึ่งหลังเลี้ยงคนได้ราว 16 คน
const FOOD_MAKERS: Dictionary[StringName, float] = {
	BuildingTypes.FARM: 9.0, BuildingTypes.HUNTER: 12.0, BuildingTypes.FISHERY: 12.0, BuildingTypes.ORCHARD: 12.0}
## อาหารในคลังพอคนละกี่มื้อจึงยังไม่ขอที่ทำอาหารเพิ่ม
const WELL_FED_MEALS := 4
## อาหารเหลือไม่ถึงคนละกี่มื้อจึงยอมใช้ที่ธรรมดา
const DESPERATE_MEALS := 1.5
const BUILDING_NEEDS: Dictionary[StringName, StringName] = {
	BuildingTypes.BAKERY: BuildingTypes.FARM,
	BuildingTypes.TAVERN: BuildingTypes.FARM,
	BuildingTypes.KITCHEN: BuildingTypes.FARM,
	BuildingTypes.TAILOR: BuildingTypes.WEAVER,
	BuildingTypes.ARMORY: BuildingTypes.SMITHY,
}
## ถ้าหลังเดิมอยู่ใกล้กว่านี้ ชาวบ้านจะอธิบายเหตุผลชัดๆ ว่าทำไมยังอยากสร้างเพิ่ม
const NEAR_DUPLICATE := 12.0
## สิ่งที่เสนอในโซนเดียวกันกว้างกี่ช่องนับคูลดาวน์ด้วยกัน โซนอื่นยังเสนอได้
const ZONE := 8
## ข้อเสนอที่มีที่ตั้ง ห้ามที่หนึ่งแล้วที่อื่นยังเสนอได้
const PLACED: Array[Kind] = [Kind.ROAD, Kind.WELL, Kind.DECOR, Kind.TREES, Kind.BRIDGE]
## โคมและม้านั่งอยู่ห่างจุดที่คนเจอไม่เกินกี่ช่อง และห่างของชนิดเดียวกันอย่างน้อยกี่ช่อง
const NOTICE_REACH := 3
const LAMPS_APART := 7
const SEATS_APART := 7
## สะพานที่ชาวบ้านขอยาวไม่เกินกี่ช่อง ห่างสะพานเดิมกี่ช่อง และต้องย่นทางได้เท่าใด
const MOST_SPAN := 7
const BRIDGES_APART := 10.0
const BRIDGE_SAVES := 10
const BRIDGE_SHARE := 0.65
## คิดเส้นทางจริงของสะพานกี่แบบ และดูกี่เรื่องต่อครั้ง
const BRIDGE_TRIES := 6
const NOTICE_TRIES := 4
## คนที่ฝันหรือนิสัยแบบนี้อยากได้อาคารนี้กว่าคนอื่น
const DREAMERS: Dictionary[StringName, Minds.Dream] = {
	BuildingTypes.TAVERN: Minds.Dream.FRIENDS, BuildingTypes.THEATER: Minds.Dream.FRIENDS, BuildingTypes.KITCHEN: Minds.Dream.EASY,
	BuildingTypes.BAKERY: Minds.Dream.EASY, BuildingTypes.CARVER: Minds.Dream.MASTER, BuildingTypes.TAILOR: Minds.Dream.RICH,
	BuildingTypes.ARMORY: Minds.Dream.HERO, BuildingTypes.GUARD_HALL: Minds.Dream.HERO, BuildingTypes.STOREHOUSE: Minds.Dream.RICH,
	BuildingTypes.INFIRMARY: Minds.Dream.HERO, BuildingTypes.GUILD_HALL: Minds.Dream.HERO,
}

## รอยเท้าที่ขอปูยาวกี่ช่องถึงกี่ช่อง และขอปูรอยได้กี่วันครั้ง
const TRAIL_STEPS := Vector2i(6, 26)
const TRAIL_DAYS := 2
const TRAIL_TARGET := &"trail"
## ค่ายที่ยังไม่มีทาง หาที่สร้างห่างศาลากลางไม่เกินกี่ช่อง
const HALL_REACH := 10
## ใกล้น้ำไม่เกินกี่ช่องคือที่แฉะ และไกลศาลากลางไม่เกินกี่ช่องคือกลางเมือง
const DAMP_REACH := 2
const IN_TOWN := 14.0

## ขอปูรอยเท้าที่คนเดินบ่อยเป็นทางจริง เปิดใน Simulation.go_live
var paves_trails := false
## เปิดระบบในเกมจริง (Main เปิดให้อัตโนมัติ ส่วนการทดสอบแยกเปิดเองเพื่อไม่กวนชุดเทสต์เดิม)
var enabled := false
## หยุดนับเวลาระหว่างที่เจ้าเมืองกำลังดูจุดหรือย้ายจุด
var is_held := false
## เมื่อครบเวลาโดยผู้เล่นไม่ห้าม ชาวบ้านลงมือทำเองทันที
var auto_act := true
## ข้อเสนอที่รออยู่ ว่างถ้าไม่มี
var pending: Dictionary = {}
var next_tick := 0
## ครั้งก่อนเสนอจากเรื่องที่เจอกับตัว ครั้งนี้ให้เรื่องอื่นก่อน
var _noticed_last := false
## คูลดาวน์แยกตามคีย์ (เช่น "3:bakery" หรือ "2:lamp@4,5" ที่มีโซนต่อท้าย) -> วันที่จะกลับมาเสนอได้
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
	if pending.is_empty():
		is_held = false
	# เรื่องของหัวหน้าหมู่บ้านมาก่อน ระหว่างนั้นไม่นับเวลา
	if not enabled or not _sim.counsel.top().is_empty():
		return
	if not pending.is_empty():
		if is_held:
			return
		pending.time_left = maxf(float(pending.time_left) - delta * _sim.attention.pace(Attention.Topic.PROPOSAL, PATIENCE), 0.0)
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
	var builders: Array[Callable] = [_propose_road, _propose_well, _propose_trees, _propose_building, _propose_decor, _propose_festival]
	if _sim.notices.enabled:
		builders.insert(4 if _noticed_last else 2, _propose_noticed)
	if paves_trails:
		builders.insert(builders.find(_propose_decor), _propose_paving)
	for builder in builders:
		var item: Dictionary = builder.call()
		if not item.is_empty():
			item["time_left"] = PATIENCE
			_noticed_last = item.has("notice")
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
	_cooldowns[_key_of(item)] = _sim.day() + (VETO_NOTICE_DAYS if item.has("notice") else VETO_DAYS)
	_clear_pending(_sim.ticks)
	vetoed.emit(item)


func _clear_pending(now: int) -> void:
	pending = {}
	is_held = false
	next_tick = now + roundi(GAP_SECONDS / Simulation.STEP)
	changed.emit()


func _key_of(item: Dictionary) -> String:
	return _key(int(item.kind), str(item.get("target", "")), item.get("cell", Town.NOWHERE))


static func _key(kind: int, target: String, cell: Vector2i) -> String:
	if kind not in PLACED:
		return "%d:%s" % [kind, target]
	var zone := Vector2i((Vector2(cell) / ZONE).floor())
	return "%d:%s@%d,%d" % [kind, target, zone.x, zone.y]


## cell ใช้กับข้อเสนอที่มีที่ตั้งเท่านั้น
func _is_cooling(kind: Kind, target: StringName = &"", cell := Town.NOWHERE) -> bool:
	return int(_cooldowns.get(_key(kind, str(target), cell), 0)) > _sim.day()


func _execute(by_self: bool) -> bool:
	var item := pending
	var ok := false
	match int(item.kind):
		Kind.ROAD:
			var path: Array[Vector2i] = []
			path.assign(item.path)
			ok = _sim.town.place_road(path, int(item.way))
			if item.target == TRAIL_TARGET:
				_cooldowns[_key(Kind.ROAD, "every" + TRAIL_TARGET, Vector2i.ZERO)] = _sim.day() + TRAIL_DAYS
		Kind.WELL:
			ok = _put_decor(item, Decor.WELL)
		Kind.DECOR:
			ok = _put_decor(item, StringName(item.target))
		Kind.BUILDING:
			var site := build(item)
			ok = site != null
			if site:
				site.keeper = int(item.who)
		Kind.BRIDGE:
			var span: Array[Vector2i] = []
			span.assign(item.path)
			ok = _sim.town.place_road(span, int(item.way))
		Kind.TREES:
			var cells: Array[Vector2i] = []
			cells.assign(item.path)
			ok = _sim.groves.plant(cells) > 0
		Kind.FESTIVAL:
			ok = _sim.festival.hold(_sim.day(), _sim.hour(), _sim.raids.is_calm())
	var proposer := _villager_by_id(int(item.who))
	if ok and proposer:
		_sim.memories.record(proposer, Memories.Kind.TALKED)
	if ok and item.has("notice"):
		var solved := int(item.notice) as Notices.Kind
		var made: String = "สะพาน" if solved == Notices.Kind.DETOUR else Decor.NAMES[StringName(item.target)]
		for who in _sim.notices.settle(solved, item.cell as Vector2i, BRIDGES_APART if solved == Notices.Kind.DETOUR else float(ZONE)):
			_sim.memories.record(who, Memories.Kind.HEARD, made)
	if not ok or item.has("notice"):
		_cooldowns[_key_of(item)] = _sim.day() + 1
	_clear_pending(_sim.ticks)
	if ok:
		acted.emit(item, by_self)
	return ok


func _put_decor(item: Dictionary, type: StringName) -> bool:
	return _sim.place_decor_free(type, item.at, item.yaw) if item.has("at") else _sim.place_decor(type, item.cell as Vector2i)


## วางไซต์ของข้อเสนอตรงจุดที่เลือกไว้ คืน null ถ้าวางไม่ได้
func build(item: Dictionary) -> Building:
	var type := StringName(item.target)
	return _sim.build_free(type, item.at, item.yaw) if item.has("at") else _sim.build(type, item.cell as Vector2i)


## อาคารที่จะได้ตามข้อเสนอ null ถ้าไม่ใช่อาคารหรือยังไม่มีจุด
func plan_of(item: Dictionary) -> Building:
	if item.is_empty() or not BuildingTypes.SIZES.has(StringName(item.get("target", &""))) or item.get("cell", Town.NOWHERE) == Town.NOWHERE:
		return null
	var type := StringName(item.target)
	return _sim.town.plan_free(type, item.at, item.yaw) if item.has("at") else _sim.town.plan_building(type, item.cell as Vector2i)


## ตรงที่เลือกไว้ยังวางได้ไหม
func problem_of(item: Dictionary) -> Town.BuildError:
	var plan := plan_of(item)
	if plan:
		return _sim.town.check_free(plan)
	if int(item.get("kind", -1)) in [Kind.WELL, Kind.DECOR]:
		return _sim.check_decor(Decor.WELL if int(item.kind) == Kind.WELL else StringName(item.target), item.cell as Vector2i)
	return Town.BuildError.OK


## เจ้าเมืองย้ายจุดของข้อเสนอ จำจุดแรกไว้ให้กดคืนได้
func move_to(item: Dictionary, at: Vector2, yaw: float) -> void:
	if not item.has("first"):
		item["first"] = item.cell
	item["at"] = at
	item["yaw"] = yaw
	item["cell"] = Vector2i(at.round())
	changed.emit()


## กลับไปจุดที่ชาวบ้านเลือก
func put_back(item: Dictionary) -> void:
	if not item.has("first"):
		return
	item["cell"] = item.first
	for key: String in ["first", "at", "yaw"]:
		item.erase(key)
	changed.emit()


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
	var town := _sim.town
	var is_first := town.main_roads().is_empty()
	for building: Building in town.buildings.values():
		if not building.is_done() or building.on_road or building.type == BuildingTypes.TOWN_HALL:
			continue
		var path := _shortest_road_to_network(building)
		if path.is_empty() or _is_cooling(Kind.ROAD, &"", path[0]):
			continue
		var cost := town.path_cost(path)
		if not town.stock.missing(cost).is_empty():
			continue
		var who := _speaker(building.id)
		if who == null:
			continue
		var way: Streets.Way = Streets.Way.COBBLE if town.era > 0 else Streets.Way.GRAVEL
		var bname: String = BuildingTypes.NAMES.get(building.type, "อาคาร")
		var reason := "ค่ายยังไม่มีทางเดินสักเส้น เดินย่ำโคลนกันทุกวัน ขอช่วยกันปู%sจาก%sไปศาลากลาง %d ช่องนะ" % [Streets.WAY_NAMES[way], bname, path.size()] if is_first \
			else "%sยังไม่ติดถนน เดินเข้าออกและขนของลำบาก ขอช่วยกันปู%sเชื่อมไปถนนใหญ่ %d ช่องนะ" % [bname, Streets.WAY_NAMES[way], path.size()]
		return {
			"kind": Kind.ROAD, "who": who.id, "who_name": who.name,
			"title": "ชาวบ้านขอปูถนนเชื่อม%s" % bname,
			"reason": reason, "cell": path[0], "path": path, "way": int(way),
			"target": &"", "cost": cost, "is_near_existing": false,
		}
	return {}


## รอยเท้าที่คนเดินจนเป็นดินยาวต่อกันเป็นเส้น: ขอปูเป็นทางไม้ตรงที่แฉะหรือชานเมือง ทางหินกลางเมือง
func _propose_paving() -> Dictionary:
	if _is_cooling(Kind.ROAD, "every" + TRAIL_TARGET, Vector2i.ZERO):
		return {}
	var town := _sim.town
	for path: Array[Vector2i] in worn_ways():
		if _is_cooling(Kind.ROAD, TRAIL_TARGET, path[path.size() / 2]):
			continue
		var cost := town.path_cost(path)
		if not _can_spare(cost):
			continue
		var damp := path.filter(func(cell: Vector2i) -> bool:
			return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(DAMP_REACH)).any(town.is_open_water)).size()
		var middle := path[path.size() / 2]
		var way := Streets.Way.LOGS
		var why := "ขอวางขอบไม้กันดินพัง"
		if damp * 2 >= path.size():
			way = Streets.Way.PLANKS
			why = "ริมน้ำดินแฉะ ขอปูไม้ให้เดินไม่เปื้อนโคลน"
		elif Vector2(middle - _sim.world.heart).length() <= IN_TOWN:
			way = Streets.Way.COBBLE if town.era > 0 else Streets.Way.STEPS
			why = "อยู่กลางเมืองคนผ่านทั้งวัน ขอปูหินให้ทนๆ"
		var who := _walker_near(middle)
		if who == null:
			continue
		var ends := [_place_name(path[0]), _place_name(path[-1])]
		var where := "จาก%sไป%s" % ends if ends[0] and ends[1] and ends[0] != ends[1] else "แถว%s" % (ends[0] + ends[1] if ends[0] != ends[1] else ends[0]) if ends[0] or ends[1] else "เส้นนี้"
		return {
			"kind": Kind.ROAD, "who": who.id, "who_name": who.name,
			"title": "ชาวบ้านขอปู%sบนรอยเดิน" % Streets.WAY_NAMES[way],
			"reason": "ทาง%s คนเดินกันทุกวันจนหญ้าไม่ขึ้นแล้ว %s %d ช่องนะ" % [where, why, path.size()],
			"cell": middle, "path": path, "way": int(way),
			"target": TRAIL_TARGET, "cost": cost, "is_near_existing": false,
		}
	return {}


## รอยที่ยาวพอจะปู ยาวสุดก่อน ปลายข้างหนึ่งต้องต่อกับถนนเดิม ไม่ปูขนานชิดถนนและไม่ทับที่ที่ระบายไว้
func worn_ways() -> Array[Array]:
	var town := _sim.town
	var open: Dictionary[Vector2i, bool] = {}
	for cell in town.trails.trodden():
		if not town.has_road(cell) and town.check_road(cell) == Town.BuildError.OK and not town.is_hidden(cell) \
				and not town.quarter.has(cell) and not _sim.works.has(cell) and not town.courts().is_set_aside(town, cell):
			open[cell] = true
	# เดินทแยงได้แต่ทางต้องต่อกันทางด้าน เติมช่องมุมที่ว่างให้
	for cell: Vector2i in open.keys():
		for step: Vector2i in [Vector2i(1, 1), Vector2i(1, -1)]:
			var corners := [cell + Vector2i(step.x, 0), cell + Vector2i(0, step.y)]
			if open.has(cell + step) and not corners.any(func(corner: Vector2i) -> bool: return open.has(corner)):
				for corner: Vector2i in corners:
					if not town.has_road(corner) and town.check_road(corner) == Town.BuildError.OK and not town.quarter.has(corner) and not _sim.works.has(corner):
						open[corner] = true
						break
	var by_road := func(cell: Vector2i) -> bool: return Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return town.has_road(cell + step))
	var found: Array[Array] = []
	var used: Dictionary[Vector2i, bool] = {}
	for start: Vector2i in open:
		if used.has(start) or not by_road.call(start):
			continue
		var came: Dictionary[Vector2i, Vector2i] = {start: start}
		var line: Array[Vector2i] = [start]
		var at := 0
		while at < line.size():
			var cell := line[at]
			at += 1
			# ถึงถนนแล้วหยุด ไม่เลาะไปตามข้างถนน
			if cell != start and by_road.call(cell):
				continue
			for step in Town.NEIGHBORS:
				if open.has(cell + step) and not came.has(cell + step):
					came[cell + step] = cell
					line.append(cell + step)
		var path: Array[Vector2i] = [line[-1]]
		while path[-1] != start:
			path.append(came[path[-1]])
		path.reverse()
		path = path.slice(0, TRAIL_STEPS.y)
		if path.size() < TRAIL_STEPS.x or path.any(func(cell: Vector2i) -> bool: return used.has(cell)) or town.check_path(path) != Town.BuildError.OK:
			continue
		for cell in path:
			used[cell] = true
		found.append(path)
	found.sort_custom(func(a: Array, b: Array) -> bool: return a.size() > b.size())
	return found


## คนที่บ้านอยู่ใกล้ทางเส้นนี้ที่สุด
func _walker_near(cell: Vector2i) -> Villager:
	var best: Villager = null
	var least := INF
	for villager in _sim.residents():
		var home := _sim.town.buildings.get(villager.home) as Building
		var far := (home.middle() if home else villager.position).distance_to(cell) + (0.0 if home else 20.0)
		if far < least:
			least = far
			best = villager
	return best


## ชื่ออาคารที่อยู่ติดปลายทาง ว่างถ้าไม่มี
func _place_name(cell: Vector2i) -> String:
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)):
		var building := _sim.town.building_at(near)
		if building and building.is_done():
			return "บ้าน" if building.type == BuildingTypes.COTTAGE else BuildingTypes.NAMES[building.type]
	return ""


## ถนนเดิม หรือหน้าศาลากลางถ้าเมืองยังไม่มีถนนสักช่อง
func _is_way_goal(cell: Vector2i, is_first: bool) -> bool:
	if not is_first:
		return _sim.town.has_road(cell)
	var building := _sim.town.building_at(cell)
	return building != null and building.type == BuildingTypes.TOWN_HALL


## หาเส้นทางปูถนนสั้นที่สุดจากขอบอาคารที่ยังไม่ติดถนน ไปยังถนนเดิมที่มีอยู่แล้ว
func _shortest_road_to_network(building: Building) -> Array[Vector2i]:
	var town := _sim.town
	var is_first := town.main_roads().is_empty()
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
			if _is_way_goal(nxt, is_first):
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
	return path if town.check_path(path) == Town.BuildError.OK else [] as Array[Vector2i]


static func _is_cardinal_adjacent(fp: Rect2i, cell: Vector2i) -> bool:
	var on_x := cell.x >= fp.position.x and cell.x < fp.end.x
	var on_y := cell.y >= fp.position.y and cell.y < fp.end.y
	return (on_x and (cell.y == fp.position.y - 1 or cell.y == fp.end.y)) \
		or (on_y and (cell.x == fp.position.x - 1 or cell.x == fp.end.x))


## 2) ย่านบ้านขาดน้ำ: ชาวบ้านขอขุดบ่อน้ำใกล้บ้าน
func _propose_well() -> Dictionary:
	var town := _sim.town
	var cost := Decor.cost_of(Decor.WELL)
	if not _can_spare(cost):
		return {}
	var dry: Array[Building] = []
	for b: Building in town.buildings.values():
		if b.is_done() and b.type == BuildingTypes.COTTAGE and _sim.water.is_short(b.id):
			dry.append(b)
	var target_home: Building = null
	var spot := Town.NOWHERE
	for home in dry:
		spot = _free_decor_near(home.origin, 4, true)
		if spot != Town.NOWHERE and not _is_cooling(Kind.WELL, Decor.WELL, spot):
			target_home = home
			break
	if target_home == null:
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


## บ้านที่โดนควันหนัก: เพื่อนบ้านรวมตัวขอปลูกแนวต้นไม้คั่นโรงงาน
func _propose_trees() -> Dictionary:
	var pair := _sim.pollution.worst()
	if pair.is_empty():
		return {}
	var cells := _sim.pollution.screen_cells(pair[0], pair[1]).slice(0, MOST_TREES)
	var who := _speaker(pair[0].id)
	if cells.is_empty() or who == null or _is_cooling(Kind.TREES, &"", cells[0]):
		return {}
	var factory: String = BuildingTypes.NAMES[pair[1].type]
	return {
		"kind": Kind.TREES, "who": who.id, "who_name": who.name,
		"title": "ชาวบ้านขอปลูกต้นไม้กันควัน%s" % factory,
		"reason": "ควันจาก%sลอยเข้าบ้านทุกวัน ไอกันทั้งบ้าน ขอปลูกแนวต้นไม้คั่นไว้ %d ต้นนะ" % [factory, cells.size()],
		"cell": cells[0], "path": cells, "way": 0, "target": &"", "cost": {}, "is_near_existing": false,
	}


## 3) เมืองขาดอาหาร / คลังใกล้เต็ม / คนแน่นเกินกำลังอาคารเดิม: เสนอสร้างอาคารพร้อมเหตุผล (แม้มีของเดิมใกล้ๆ)
func _propose_building() -> Dictionary:
	var town := _sim.town
	if town.sites().size() >= 2:
		return {}
	var people := maxi(_sim.residents().size(), 1)
	var food_short := town.stock.food() < people * Needs.MEAL * 3
	# มีที่ดีให้เลือกแล้ว ชาวบ้านดูของในคลังก่อนขอ และไม่ขอไร่เกินจำนวนที่คนทั้งเมืองกิน
	var is_choosy := _sim.virtues.enabled
	var is_well_fed := is_choosy and town.stock.food() >= people * Needs.MEAL * WELL_FED_MEALS
	var peak_stock := _peak_stock()
	var stock_full := peak_stock >= int(town.stock.capacity * 0.85)
	var choices: Array[StringName] = [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD, BuildingTypes.BAKERY, BuildingTypes.STOREHOUSE, BuildingTypes.TAVERN, BuildingTypes.THEATER]
	if _sim.shops.enabled:
		choices.append_array([BuildingTypes.KITCHEN, BuildingTypes.CARVER, BuildingTypes.TAILOR, BuildingTypes.ARMORY])
	if _sim.sickness.enabled:
		choices.append_array([BuildingTypes.HERBALIST, BuildingTypes.BELL_HALL, BuildingTypes.GUARD_HALL])
	if _sim.fitness.enabled:
		choices.append(BuildingTypes.INFIRMARY)
	if _sim.guild.enabled and _sim.heroes.count() >= GUILD_HEROES:
		choices.append(BuildingTypes.GUILD_HALL)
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
		if is_choosy and FOOD_MAKERS.has(type):
			want = mini(want, ceili(float(people) / FOOD_MAKERS[type]))
			if is_well_fed and have > 0:
				continue
		if have >= want or type == BuildingTypes.BAKERY and is_well_fed and have > 0:
			continue
		var cost := BuildingTypes.cost_of(type)
		if not _can_spare(cost):
			continue
		var spot := _find_building_spot(type)
		if spot == Town.NOWHERE:
			continue
		var who := _speaker()
		if _sim.notices.enabled:
			who = _dreamer(type, who)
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
		if is_choosy and Virtues.SUITS.has(type):
			var land := _sim.virtues.main_kind(Town.cells_in(Rect2i(spot, Vector2i.ONE * BuildingTypes.SIZES[type])))
			if land in Virtues.SUITS[type]:
				reason += " ตรงนี้%s %s" % [Virtues.NAMES[land], Virtues.WHY[land]]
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
		# โคมกับม้านั่งมาจากที่ที่คนเจอมืดหรือเหนื่อยจริง (_propose_noticed)
		if _sim.notices.enabled and kind_name != Decor.PLANTER:
			continue
		var cost := Decor.cost_of(kind_name)
		if not _can_spare(cost):
			continue
		for home in homes:
			if _has_decor_near(home.origin, kind_name, Decor.RANGE):
				continue
			var spot := _free_decor_near(home.origin, 3)
			if spot == Town.NOWHERE or _is_cooling(Kind.DECOR, kind_name, spot):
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


## เรื่องที่ชาวบ้านเจอกับตัวบ่อยๆ (Notices): ทางมืด ไม่มีที่นั่งพัก หรือต้องเดินอ้อมน้ำ
func _propose_noticed() -> Dictionary:
	for entry in _sim.notices.pressing().slice(0, NOTICE_TRIES):
		var who := _sim.notices.most_bothered(entry)
		var item := _bridge_for(entry, who) if entry.kind == Notices.Kind.DETOUR else _decor_for(entry, who)
		if not item.is_empty():
			item["notice"] = entry.kind
			return item
	return {}


func _decor_for(entry: Dictionary, who: Villager) -> Dictionary:
	var is_dark: bool = entry.kind == Notices.Kind.DARK
	var type := Decor.LAMP if is_dark else Decor.SEAT
	var cost := Decor.cost_of(type)
	# มีคนทำให้แล้วระหว่างนี้
	if _sim.notices.is_lit(entry.at) if is_dark else _sim.notices.has_seat_near(entry.at):
		_sim.notices.drop(entry)
		return {}
	if not _can_spare(cost):
		return {}
	var spot := _roadside(entry.at, type)
	if spot == Town.NOWHERE:
		_sim.notices.drop(entry)
		return {}
	if _is_cooling(Kind.DECOR, type, spot):
		return {}
	var many := _sim.notices.people(entry).size()
	var others := " เพื่อนบ้านอีก %d คนก็ว่าเหมือนกัน" % (many - 1) if many > 1 else ""
	var times: int = entry.who[who.id]
	var nights := "มาแล้ว %d คืน" % times if times > 1 else "เมื่อคืน"
	var days := "มา %d วันแล้ว" % times if times > 1 else "เมื่อวันก่อน"
	var said := ""
	if is_dark:
		said = "ฉันกลัวความมืดอยู่แล้ว ตรงนี้ไม่มีแสงสักดวง %s" % ("ต้องเดินผ่าน" + nights if times > 1 else "เมื่อคืนต้องเดินผ่านคนเดียว") if Traits.Kind.TIMID in who.traits else "เดินผ่านตรงนี้%s มืดจนมองไม่เห็นทางเลย" % nights
	else:
		said = "เดินผ่านตรงนี้เหนื่อยๆ %s ถ้ามีที่นั่งพักคุยกันคงดี" % days if who.dream == Minds.Dream.FRIENDS else "เดินถึงตรงนี้แล้วหมดแรง%s ไม่มีที่ให้นั่งพักเลย" % days
	return {
		"kind": Kind.DECOR, "who": who.id, "who_name": who.name,
		"title": "ชาวบ้านขอตั้งโคมไฟตรงทางมืด" if is_dark else "ชาวบ้านขอวางม้านั่งพักเหนื่อย",
		"reason": said + others, "cell": spot, "path": [], "way": 0,
		"target": type, "cost": cost, "is_near_existing": false,
	}


## ที่ว่างริมทางใกล้จุดที่คนเจอ ไม่ขวางทางและไม่บังหน้าบ้านใคร
func _roadside(at: Vector2i, type: StringName) -> Vector2i:
	var town := _sim.town
	if _has_decor_near(at, type, LAMPS_APART if type == Decor.LAMP else SEATS_APART):
		return Town.NOWHERE
	var best := Town.NOWHERE
	var best_score := INF
	for cell in Town.cells_in(Rect2i(at, Vector2i.ONE).grow(NOTICE_REACH)):
		var is_beside := Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return town.has_road(cell + step) or town.trails.is_trodden(cell + step))
		var score := Vector2(cell - at).length() - (2.0 if is_beside else 0.0)
		if type == Decor.SEAT and Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)).any(func(near: Vector2i) -> bool:
				return town.is_open_water(near) or town.decor_at(near) == Decor.TREE or (town.world.in_bounds(near) and town.world.terrain_at(near) == WorldMap.Terrain.FOREST)):
			# ใต้ร่มไม้หรือริมน้ำน่านั่งกว่า
			score -= 0.8
		if score < best_score and not town.quarter.has(cell) and not _sim.notices.is_thick(cell) and not _is_in_the_way(cell) and _sim.check_decor(type, cell) in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]:
			best_score = score
			best = cell
	return best


## ทางที่คนเดินจนเป็นรอย หน้าประตูอาคาร ช่องแคบที่คนต้องผ่าน หรือที่ที่กันไว้ให้ร้าน
func _is_in_the_way(cell: Vector2i) -> bool:
	var town := _sim.town
	if town.trails.is_trodden(cell) or _sim.works.has(cell) or town.courts().is_set_aside(town, cell):
		return true
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
		var building := town.building_at(near)
		if building:
			var lot := HomePlan.Lot.of(building)
			if cell in lot.edges()[0 if lot.is_free else building.facing]:
				return true
	return _is_narrow(cell)


## เดินผ่านช่องนี้ไม่ได้แล้วช่องรอบๆ ขาดจากกัน
func _is_narrow(cell: Vector2i) -> bool:
	var ring: Dictionary[Vector2i, bool] = {}
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
		if near != cell and _sim.pathfinder.is_walkable(near):
			ring[near] = true
	var sides := Town.NEIGHBORS.map(func(step: Vector2i) -> Vector2i: return cell + step).filter(func(side: Vector2i) -> bool: return ring.has(side))
	if sides.is_empty():
		return false
	var queue: Array[Vector2i] = [sides[0]]
	ring.erase(sides[0])
	while not queue.is_empty():
		var from: Vector2i = queue.pop_back()
		for step in Town.NEIGHBORS:
			if ring.erase(from + step):
				queue.append(from + step)
	return sides.any(func(side: Vector2i) -> bool: return ring.has(side))


func _bridge_for(entry: Dictionary, who: Villager) -> Dictionary:
	var from: Vector2i = entry.at
	var to: Vector2i = entry.to
	var now := _sim.pathfinder.find_path(from, to).size()
	if now == 0 or not _sim.notices.is_detour(from, to, now):
		_sim.notices.drop(entry)
		return {}
	var spans := _spans(from, to)
	var best: Array[Vector2i] = []
	var best_steps := mini(now - BRIDGE_SAVES, floori(now * BRIDGE_SHARE)) + 1
	for span in spans.slice(0, BRIDGE_TRIES):
		var there := _sim.pathfinder.find_path(from, span[0])
		var on := _sim.pathfinder.find_path(span[-1], to)
		var steps: int = there.size() + span.size() - 2 + on.size()
		if not there.is_empty() and not on.is_empty() and steps < best_steps:
			best_steps = steps
			best = span
	if best.is_empty():
		_sim.notices.drop(entry)
		return {}
	var cost := _sim.town.path_cost(best)
	if not _can_spare(cost) or _is_cooling(Kind.BRIDGE, &"", best[best.size() / 2]):
		return {}
	var many := _sim.notices.people(entry).size()
	return {
		"kind": Kind.BRIDGE, "who": who.id, "who_name": who.name,
		"title": "ชาวบ้านขอสร้างสะพานข้ามน้ำ",
		"reason": "ไปอีกฝั่งต้องเดินอ้อมน้ำตั้ง %d ก้าว ถ้ามีสะพานตรงนี้เหลือแค่ %d ก้าว%s" % [now, best_steps, " มีคนเดินทางนี้ %d คน" % many if many > 1 else ""],
		"cell": best[best.size() / 2], "path": best, "way": int(Streets.Way.PATH),
		"target": &"", "cost": cost, "is_near_existing": false,
	}


## แนวสะพานตรงๆ ที่ข้ามน้ำระหว่างสองที่ รวมช่องฝั่งหัวท้าย ช่องแรกอยู่ฝั่ง from เรียงจากที่น่าจะใกล้สุด
func _spans(from: Vector2i, to: Vector2i) -> Array[Array]:
	var town := _sim.town
	var area := Rect2i(from, Vector2i.ONE).expand(to).grow(MOST_SPAN).intersection(Rect2i(Vector2i.ZERO, town.world.size))
	var old := town.road_cells().filter(town.is_water)
	var found: Array[Array] = []
	var rough: Dictionary[Array, float] = {}
	for bank in Town.cells_in(area):
		if not _is_bank(bank):
			continue
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var span: Array[Vector2i] = [bank]
			while span.size() <= MOST_SPAN and town.is_open_water(span[-1] + step):
				span.append(span[-1] + step)
			var end := span[-1] + step
			if span.size() < 2 or not _is_bank(end):
				continue
			span.append(end)
			if old.any(func(cell: Vector2i) -> bool: return Vector2(cell - bank).length() < BRIDGES_APART) or town.check_path(span) not in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]:
				continue
			if Vector2(end - from).length() + Vector2(bank - to).length() < Vector2(bank - from).length() + Vector2(end - to).length():
				span.reverse()
			rough[span] = Vector2(span[0] - from).length() + span.size() + Vector2(span[-1] - to).length()
			found.append(span)
	found.sort_custom(func(a: Array, b: Array) -> bool: return rough[a] < rough[b] if rough[a] != rough[b] else a < b)
	return found


func _is_bank(cell: Vector2i) -> bool:
	var town := _sim.town
	return town.world.in_bounds(cell) and town.world.is_plain(cell) and town.building_at(cell) == null and not town.quarter.has(cell) and _sim.pathfinder.is_walkable(cell)


## คนที่อยากได้อาคารนี้ที่สุดตามความฝัน usual คือคนที่พูดถ้าไม่มีใครอยากเป็นพิเศษ
func _dreamer(type: StringName, usual: Villager) -> Villager:
	if not DREAMERS.has(type) or (usual and usual.dream == DREAMERS[type]):
		return usual
	var keen: Villager = null
	for villager in _sim.villagers:
		if villager.dream == DREAMERS[type] and (keen == null or villager.ambition > keen.ambition):
			keen = villager
	return keen if keen else usual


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
	var hall_pos := _sim.world.heart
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


## is_roomy คือเลือกที่ไม่เบียดผนังและของรอบๆ ด้วย ใช้กับบ่อน้ำ
func _free_decor_near(center: Vector2i, radius: int, is_roomy := false) -> Vector2i:
	var best := Town.NOWHERE
	var best_score := INF
	for cell in Town.cells_in(Rect2i(center - Vector2i(radius, radius), Vector2i(radius * 2 + 1, radius * 2 + 1))):
		var near_road := Town.NEIGHBORS.any(func(s: Vector2i) -> bool: return _sim.town.has_road(cell + s))
		var score := Vector2(cell - center).length() - (1.5 if near_road else 0.0) + (Water.crowding(_sim.town, cell) if is_roomy else 0.0)
		# check_decor แพงที่สุด ตรวจเฉพาะช่องที่จะชนะจริง
		if score >= best_score or _sim.town.quarter.has(cell) or (_sim.notices.enabled and _is_in_the_way(cell)):
			continue
		if _sim.check_decor(Decor.WELL, cell) == Town.BuildError.OK:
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


## ที่ที่ชาวบ้านจะเลือกสร้างอาคารนี้
func spot_for(type: StringName) -> Vector2i:
	# ค่ายที่ยังไม่มีทางสักเส้น ใช้ที่ว่างใกล้ศาลากลาง
	return _spot_by_hall(type) if _sim.town.main_roads().is_empty() else _find_building_spot(type)


func _spot_by_hall(type: StringName) -> Vector2i:
	var town := _sim.town
	var heart := _sim.world.heart
	var size := Vector2i.ONE * BuildingTypes.SIZES[type]
	var near := Town.cells_in(Rect2i(heart, Vector2i.ONE).grow(HALL_REACH))
	near.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return Vector2(a - heart).length_squared() < Vector2(b - heart).length_squared())
	for cell in near:
		# เว้นหนึ่งช่องรอบตัวให้เดินและวางทางได้
		if Town.cells_in(Rect2i(cell, size).grow(1)).all(func(c: Vector2i) -> bool: return town.check_cell(c) == Town.BuildError.OK and not town.quarter.has(c)) \
				and town.check_building(type, cell) in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]:
			return cell
	return Town.NOWHERE


## มีจุดเด่นที่เหมาะกับอาคารนี้แล้วเลือกเฉพาะตรงนั้น หลังแรกหรือตอนอดอยากใช้ที่ธรรมดาได้
func _find_building_spot(type: StringName) -> Vector2i:
	var best := _best_spot(type)
	if best == Town.NOWHERE or not _sim.virtues.enabled or not Virtues.SUITS.has(type) or _suits(type, best):
		return best
	var is_desperate := _sim.town.stock.food() < _sim.residents().size() * Needs.MEAL * DESPERATE_MEALS
	return best if not _sim.town.has_any(type) or is_desperate else Town.NOWHERE


func _suits(type: StringName, cell: Vector2i) -> bool:
	return _land_share(type, Rect2i(cell, Vector2i.ONE * BuildingTypes.SIZES[type])) >= Virtues.GOOD


## ส่วนที่อยู่บนจุดเด่นที่เห็นแล้ว ในหมอกชาวบ้านยังไม่รู้
func _land_share(type: StringName, rect: Rect2i) -> float:
	var cells := Town.cells_in(rect)
	return 0.0 if cells.any(_sim.fog.is_hidden) else _sim.virtues.share(type, cells)


func _best_spot(type: StringName) -> Vector2i:
	var town := _sim.town
	var is_landed := _sim.virtues.enabled and Virtues.SUITS.has(type)
	var size: int = BuildingTypes.SIZES[type]
	var best := Town.NOWHERE
	var best_score := -INF
	var seen: Dictionary[Vector2i, bool] = {}
	# ถนนที่ขาดจากเมืองไม่นับ อาคารข้างถนนแบบนั้นเปิดใช้ไม่ได้
	var roads := town.main_roads()
	for road in roads:
		for cell in Town.cells_in(Rect2i(road - Vector2i(size, size), Vector2i(size * 2 + 1, size * 2 + 1))):
			if seen.has(cell):
				continue
			seen[cell] = true
			if town.world.terrain_at(cell) != WorldMap.Terrain.GRASS:
				continue
			var fp := Rect2i(cell, Vector2i(size, size))
			if Town.cells_in(fp).any(func(c: Vector2i) -> bool: return town.quarter.has(c) or town.world.terrain_at(c) == WorldMap.Terrain.FOREST):
				continue
			var touches_road := Town.cells_in(fp.grow(1)).any(func(c: Vector2i) -> bool: return not fp.has_point(c) and roads.has(c))
			# ดูของที่เช็คง่ายให้หมดก่อน check_building คิดเรื่องขยับบ้านด้วยจึงช้า
			if not touches_road or town.check_building(type, cell) != Town.BuildError.OK:
				continue
			var score := -Vector2(cell - _sim.world.heart).length() * 0.15
			var far_same := _nearest_of_type(type, cell)
			if far_same < INF:
				# ของที่ปลูกหรือเลี้ยงเกาะกลุ่มกันบนที่ดี อย่างอื่นกระจายไปหาคน
				score += minf(far_same, 16.0) * (-0.20 if is_landed else 0.25)
			if is_landed:
				var land := _land_share(type, fp)
				score += land * 6.0 + (10.0 if land >= Virtues.GOOD else 0.0)
			if type == BuildingTypes.HUNTER:
				score += _sim.hunting.efficiency(fp) * 5.0
			elif type == BuildingTypes.FISHERY:
				score += Production.fishing_efficiency(town.world, fp) * 5.0
			if score > best_score:
				best_score = score
				best = cell
	return best


func to_data() -> Dictionary:
	return {
		"enabled": enabled,
		"auto_act": auto_act,
		"noticed_last": _noticed_last,
		"next_tick": next_tick,
		"cooldowns": _cooldowns.duplicate(),
		"pending": pending.duplicate(true),
	}


func load_data(data: Dictionary, now: int) -> void:
	enabled = bool(data.get("enabled", enabled))
	auto_act = bool(data.get("auto_act", true))
	_noticed_last = data.get("noticed_last", false)
	next_tick = int(data.get("next_tick", now + roundi(GAP_SECONDS / Simulation.STEP)))
	_cooldowns = data.get("cooldowns", {}).duplicate()
	pending = data.get("pending", {}).duplicate(true)
	changed.emit()
