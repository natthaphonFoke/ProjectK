class_name Petitions
extends RefCounted
## คำร้องที่ชาวบ้านฝากหัวหน้าหมู่บ้านมาบอกเจ้าเมือง: อาคารให้สายงานที่ถนัด ทางไปบ้านที่ยังไม่ติดถนน
## ปูทางที่เดินไปทำงานแล้วเสียเวลา และคลังเพิ่มก่อนของล้น ตัวใบเรื่องอยู่ใน Counsel ที่นี่คิดว่าจะขออะไรและลงมือเมื่อได้รับอนุญาต

const HOURS := Vector2(8.5, 18.0)
## ขอได้วันละเรื่อง และเรื่องเดิมที่ไม่ได้ให้ เงียบไปกี่วัน
const REST_DAYS := 3
const PAVE_REST := 2
const JOB_REST := 2
const SECONDS := 100.0
const MOST_SITES := 2
## ของเต็มเท่านี้ของความจุ หัวหน้าขอคลังเพิ่ม หลังแรกขอได้เสมอ หลังต่อไปต้องมีคนเพิ่มเท่านี้ต่อหลัง
const NEARLY_FULL := 0.85
const PEOPLE_A_STORE := 15
## อาคารของแต่ละสายงาน เรียงตามที่เมืองควรมีก่อน
const PLACES: Dictionary[int, Array] = {
	Skills.Kind.AXE: [BuildingTypes.WOODCUTTER],
	Skills.Kind.PICK: [BuildingTypes.QUARRY, BuildingTypes.MINE],
	Skills.Kind.SICKLE: [BuildingTypes.FARM, BuildingTypes.ORCHARD, BuildingTypes.FISHERY, BuildingTypes.PASTURE],
	Skills.Kind.BOW: [BuildingTypes.HUNTER],
	Skills.Kind.CRAFT: [BuildingTypes.BAKERY, BuildingTypes.SMITHY, BuildingTypes.WEAVER, BuildingTypes.TAVERN, BuildingTypes.HERBALIST],
}
## ทำงานไม่ได้ถ้ายังไม่มีอาคารนี้
const NEEDS: Dictionary[StringName, StringName] = {
	BuildingTypes.BAKERY: BuildingTypes.FARM, BuildingTypes.TAVERN: BuildingTypes.FARM, BuildingTypes.SMITHY: BuildingTypes.MINE, BuildingTypes.WEAVER: BuildingTypes.PASTURE}
const ALONE_SEATS := 3
## คนกี่คนต่อโรงหนึ่งหลัง ที่ไม่มีในนี้ใช้เกณฑ์เดียวกับที่ชาวบ้านเสนอเอง (Initiatives)
const PEOPLE_EACH: Dictionary[StringName, float] = {BuildingTypes.WOODCUTTER: 40.0, BuildingTypes.QUARRY: 40.0, BuildingTypes.MINE: 50.0, BuildingTypes.SMITHY: 50.0, BuildingTypes.WEAVER: 45.0, BuildingTypes.PASTURE: 35.0}
const WORK_NAMES: Dictionary[StringName, String] = {
	BuildingTypes.WOODCUTTER: "คนตัดไม้", BuildingTypes.QUARRY: "ช่างหิน", BuildingTypes.MINE: "คนขุดแร่", BuildingTypes.FARM: "ชาวไร่",
	BuildingTypes.ORCHARD: "ชาวสวนผลไม้", BuildingTypes.FISHERY: "ชาวประมง", BuildingTypes.PASTURE: "คนเลี้ยงแกะ", BuildingTypes.HUNTER: "นายพราน",
	BuildingTypes.BAKERY: "คนทำขนมปัง", BuildingTypes.SMITHY: "ช่างตีเหล็ก", BuildingTypes.WEAVER: "ช่างทอผ้า", BuildingTypes.TAVERN: "คนหมักเอล",
	BuildingTypes.HERBALIST: "หมอยา",
}
## ค่าของทางหนึ่งช่องตอนหาแนวถนน: ทางเดิม ที่โล่ง ต้นไม้ที่ต้องโค่น และสะพาน
const OLD_ROAD := 0.2
const TREE := 3.0
const BRIDGE := 6.0
const FARTHEST := 60.0
## ช่วงที่ขอปูยาวกี่ช่อง และต้องถึงไวขึ้นอย่างน้อยเท่านี้
const SHORTEST := 6
const LONGEST := 26
const WORTH := 0.1

## แนวถนนที่สั่งแล้วแต่รอโค่นต้นไม้ แต่ละแนวมี path way
var enabled := false
var orders: Array[Dictionary] = []
var _next_day := 0
var _next_pave := 0
var _next_job := 0
var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## ใบใหม่หนึ่งใบ ว่างถ้าไม่มีใครมีเรื่อง is_resting(หัวข้อ) คือเพิ่งถามไป
func hear(is_resting: Callable) -> Dictionary:
	var hour := _sim.hour()
	if not enabled or _sim.day() < _next_day or hour < HOURS.x or hour >= HOURS.y or not _sim.raids.is_calm():
		return {}
	var card := road_card(is_resting)
	if card.is_empty() and _sim.town.is_roomy:
		card = store_card(is_resting)
	if card.is_empty():
		card = _sim.medicine.card(is_resting)
	if card.is_empty() and _sim.day() >= _next_job:
		card = job_card(is_resting)
	if card.is_empty() and _sim.day() >= _next_pave:
		card = pave_card(is_resting)
	if not card.is_empty():
		_next_day = _sim.day() + 1
		if card.kind == Counsel.Kind.PAVE:
			_next_pave = _sim.day() + PAVE_REST
		elif card.kind == Counsel.Kind.JOB:
			_next_job = _sim.day() + JOB_REST
	return card


# ===== คลังใกล้เต็ม

## ของที่ใกล้เต็มคลังที่สุด นับของก่อสร้างกับอาหาร
func fullest() -> Goods.Kind:
	var stock := _sim.town.stock
	var best := Goods.Kind.WOOD
	for kind: Goods.Kind in [Goods.Kind.STONE] + Goods.FOODS:
		if stock.amount(kind) > stock.amount(best):
			best = kind
	return best


## ขอคลังเพิ่มก่อนของล้นและราคาตก
func store_card(is_resting: Callable) -> Dictionary:
	var town := _sim.town
	var stock := town.stock
	var kind := fullest()
	var stores := town.buildings.values().filter(func(building: Building) -> bool: return building.type == BuildingTypes.STOREHOUSE)
	if stock.amount(kind) < stock.capacity * NEARLY_FULL or stores.size() >= 1 + _sim.residents().size() / PEOPLE_A_STORE or stores.any(func(store: Building) -> bool: return not store.is_done()):
		return {}
	var head := _sim.elder.head()
	if head == null or is_resting.call("store") or not town.is_known(BuildingTypes.STOREHOUSE):
		return {}
	return {"kind": Counsel.Kind.STORE, "topic": "store", "target": BuildingTypes.STOREHOUSE, "cell": _sim.initiatives.spot_for(BuildingTypes.STOREHOUSE), "goods": kind, "people": [head.id],
		"more": town.room_of_new_store(), "time_left": SECONDS}


# ===== ขออาชีพ

## ที่ทำงานของสายนี้ รวมที่กำลังสร้าง
func seats(skill: int) -> int:
	var found := 0
	for building: Building in _sim.town.buildings.values():
		if building.type in PLACES[skill]:
			found += Crafts.MAX_WORKERS if Crafts.RECIPES.has(building.type) else Jobs.POSTS.get(building.type, ALONE_SEATS)
	return found


## คนที่ถนัดสายนี้และยังไม่มีหน้าที่อื่นผูกอยู่ คนว่างงานมาก่อน แล้วคนที่ขยันกว่า
func applicants(skill: int) -> Array[Villager]:
	var found: Array[Villager] = _sim.residents().filter(func(who: Villager) -> bool:
		return who.gift == skill and who.post == &"" and not Heroes.is_hero(who) and who.health >= 0.5 and _sim.works.shop_of(who) == null)
	found.sort_custom(func(a: Villager, b: Villager) -> bool:
		return a.trade == -1 if (a.trade == -1) != (b.trade == -1) else a.ambition > b.ambition if a.ambition != b.ambition else a.id < b.id)
	return found


## สายที่มีคนถนัดมากกว่าที่ทำงานที่สุด หัวหน้าขออาคารให้
func job_card(is_resting: Callable) -> Dictionary:
	var town := _sim.town
	if town.sites().size() >= MOST_SITES:
		return {}
	var skills: Array = PLACES.keys()
	var left: Dictionary[int, int] = {}
	for skill: int in skills:
		left[skill] = applicants(skill).size() - seats(skill)
	skills.sort_custom(func(a: int, b: int) -> bool: return left[a] > left[b] if left[a] != left[b] else a < b)
	for skill: int in skills:
		if left[skill] <= 0:
			break
		var people := applicants(skill)
		var types := (PLACES[skill] as Array).filter(func(type: StringName) -> bool:
			return not is_resting.call("job:" + type) and _sim.initiatives.pending.get("target", &"") != type and _is_wanted(type))
		if types.is_empty():
			continue
		# อาคารที่มีที่ให้สร้างแล้วมาก่อน ไม่มีเลยก็ขออยู่ดี แล้วให้เจ้าเมืองเลือกที่
		var type: StringName = types[0]
		var spot := Town.NOWHERE
		for other: StringName in types:
			spot = _sim.initiatives.spot_for(other)
			if spot != Town.NOWHERE:
				type = other
				break
		return {"kind": Counsel.Kind.JOB, "topic": "job:" + type, "target": type, "cell": spot, "skill": skill, "people": people.map(func(who: Villager) -> int: return who.id),
			"idle": people.filter(func(who: Villager) -> bool: return who.trade == -1).size(), "have": town.count_of(type), "time_left": SECONDS}
	return {}


func _is_wanted(type: StringName) -> bool:
	var town := _sim.town
	if not town.is_known(type) or NEEDS.has(type) and not town.has_any(NEEDS[type]):
		return false
	var share: float = PEOPLE_EACH[type] if PEOPLE_EACH.has(type) else Initiatives.FOOD_MAKERS.get(type, Initiatives.BUILDING_PEOPLE.get(type, 20.0))
	# นับที่กำลังสร้างด้วย
	var have := town.buildings.values().filter(func(building: Building) -> bool: return building.type == type).size()
	return have < maxi(ceili(_sim.residents().size() / share), 1)


func do_job(card: Dictionary) -> bool:
	if _sim.initiatives.problem_of(card) not in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]:
		card.erase("at")
		card.cell = _sim.initiatives.spot_for(card.target)
	var site: Building = _sim.initiatives.build(card) if card.cell != Town.NOWHERE else null
	if site == null:
		return false
	if card.kind in [Counsel.Kind.STORE, Counsel.Kind.CARE]:
		return true
	site.keeper = card.people[0]
	for who in _people(card):
		_sim.memories.record(who, Memories.Kind.HEARD, BuildingTypes.NAMES[card.target])
	return true


func _people(card: Dictionary) -> Array[Villager]:
	return _sim.villagers.filter(func(who: Villager) -> bool: return who.id in card.people)


# ===== ขอทาง

## ทางที่ดีที่สุดที่เมืองปูได้ตอนนี้
func best_way() -> Streets.Way:
	return Streets.Way.COBBLE if _sim.town.is_way_known(Streets.Way.COBBLE) else Streets.Way.STEPS


## ทางไปบ้านที่ยังไม่ติดถนน เมืองเล็กถางเป็นทางดิน
func first_way() -> Streets.Way:
	return Streets.Way.COBBLE if _sim.town.is_way_known(Streets.Way.COBBLE) else Streets.Way.PATH


## บ้านหรืออาคารที่ชาวบ้านเดินจนเป็นทางดินเองไม่ได้ เพราะไกล มีต้นไม้ ต่างระดับ หรือทางหน้าบ้านขาดจากถนนหลัก
func road_card(is_resting: Callable) -> Dictionary:
	var town := _sim.town
	for building: Building in town.buildings.values():
		if not building.is_done() or building.on_road or is_resting.call("road:%d" % building.id) or orders.any(func(order: Dictionary) -> bool: return order.home == building.id):
			continue
		var path := route_to_town(building)
		if path.is_empty():
			continue
		var living := _sim.residents().filter(func(who: Villager) -> bool: return who.home == building.id)
		var who: Villager = living[0] if living else _sim.elder.head()
		if who == null:
			continue
		var trees := path.filter(func(cell: Vector2i) -> bool: return _sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST).size()
		return {"kind": Counsel.Kind.ROAD, "topic": "road:%d" % building.id, "home": building.id, "cell": path[path.size() / 2], "path": path, "steps": path.filter(is_new.bind(int(first_way()))).size(), "way": int(first_way()),
			"people": [who.id], "place": building.type, "trees": trees, "cost": town.path_cost(path), "time_left": SECONDS}
	return {}


## แนวที่สั้นและง่ายที่สุดจากหน้าอาคารไปถนนที่ต่อกับศาลากลาง คืนเฉพาะช่องที่ยังไม่เป็นทาง ว่างถ้าไปไม่ถึง
func route_to_town(building: Building) -> Array[Vector2i]:
	var town := _sim.town
	var goals := town.main_roads()
	if goals.is_empty():
		for hall: Building in town.buildings.values():
			if hall.type == BuildingTypes.TOWN_HALL:
				for cell in Town.adjacent_cells(hall):
					goals[cell] = true
	var far: Dictionary[Vector2i, float] = {}
	var came: Dictionary[Vector2i, Vector2i] = {}
	# ช่องที่รอดู แบ่งตามระยะทีละช่วง จึงไม่ต้องเรียงใหม่ทุกครั้ง
	var rings: Dictionary[int, Array] = {}
	for cell in Town.adjacent_cells(building):
		var price := _price_of(cell)
		if price < INF:
			far[cell] = price
			came[cell] = cell
			rings.get_or_add(int(price * 5.0), []).append(cell)
	for ring in int(FARTHEST * 5.0):
		var waiting: Array = rings.get(ring, [])
		var head := 0
		while head < waiting.size():
			var cell: Vector2i = waiting[head]
			head += 1
			if int(far[cell] * 5.0) != ring:
				continue
			if goals.has(cell):
				var path: Array[Vector2i] = [cell]
				while came[path[-1]] != path[-1]:
					path.append(came[path[-1]])
				path.reverse()
				return path if path.any(func(step: Vector2i) -> bool: return not town.has_road(step)) else [] as Array[Vector2i]
			for step in Town.NEIGHBORS:
				var next := cell + step
				var price := far[cell] + _price_of(next)
				if price < FARTHEST and price < far.get(next, INF):
					far[next] = price
					came[next] = cell
					rings.get_or_add(int(price * 5.0), []).append(next)
	return []


func _price_of(cell: Vector2i) -> float:
	var town := _sim.town
	if not town.world.in_bounds(cell) or town.is_hidden(cell):
		return INF
	if town.has_road(cell):
		return OLD_ROAD
	if town.building_at(cell) or town.decor_at(cell) or town.world.is_fall(cell):
		return INF
	if town.is_open_water(cell):
		return BRIDGE
	if town.world.terrain_at(cell) == WorldMap.Terrain.FOREST:
		return TREE
	return 1.0 if town.check_road(cell) == Town.BuildError.OK else INF


# ===== ขอปูทางที่เดินช้า

## ทางไปทำงานที่คนเดินช้าซ้ำๆ (Notices.Kind.SLOW) และปูแล้วถึงไวขึ้นจริง
func pave_card(is_resting: Callable) -> Dictionary:
	var finder := _sim.pathfinder
	var way := best_way()
	for entry in _sim.notices.pressing():
		if entry.kind != Notices.Kind.SLOW:
			continue
		var trip := finder.find_path(entry.at, entry.to)
		var run := _slow_run(trip, way)
		var saved := 0.0
		var whole := 0.0
		for cell in trip:
			whole += finder.cost_at(cell)
			if cell in run:
				saved += maxf(finder.cost_at(cell) - finder.way_cost(way), 0.0)
		if run.size() < SHORTEST or saved < whole * WORTH:
			_sim.notices.drop(entry)
			continue
		var people := _sim.notices.people(entry)
		var first := _sim.notices.most_bothered(entry)
		var topic := "pave:%d,%d" % [run[0].x / Initiatives.ZONE, run[0].y / Initiatives.ZONE]
		if first == null or is_resting.call(topic):
			continue
		var ids: Array = people.map(func(who: Villager) -> int: return who.id)
		ids.erase(first.id)
		ids.push_front(first.id)
		var path := _squared(run)
		return {"kind": Counsel.Kind.PAVE, "topic": topic, "cell": path[path.size() / 2], "path": path, "steps": path.size(), "way": int(way), "people": ids, "trees": 0,
			"cost": {} as Dictionary[int, int], "faster": roundi(saved / whole * 100.0), "at": Vector2(entry.at), "goal": entry.to, "time_left": SECONDS}
	return {}


## ช่วงยาวที่สุดของทางที่ปูแล้วเร็วขึ้น ช่องที่ดีอยู่แล้วคั่นได้ช่องเดียว
func _slow_run(trip: Array[Vector2i], way: Streets.Way) -> Array[Vector2i]:
	var best: Array[Vector2i] = []
	var run: Array[Vector2i] = []
	var gap := 0
	for cell in trip:
		var is_slow := not _sim.town.is_hidden(cell) and _sim.town.check_road(cell) == Town.BuildError.OK and not _sim.town.is_water(cell) and _sim.pathfinder.cost_at(cell) > _sim.pathfinder.way_cost(way)
		gap = 0 if is_slow else gap + 1
		if is_slow or gap == 1 and _sim.town.has_road(cell) and not run.is_empty():
			run.append(cell)
		else:
			run = []
		if run.size() > best.size() and run.size() <= LONGEST:
			best = run.duplicate()
	return best


## เติมมุมให้ก้าวทแยงเป็นทางที่ต่อกันทุกช่อง
func _squared(run: Array[Vector2i]) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	for cell in run:
		if path and cell.x != path[-1].x and cell.y != path[-1].y:
			var corner := Vector2i(cell.x, path[-1].y)
			path.append(corner if _sim.town.check_road(corner) == Town.BuildError.OK else Vector2i(path[-1].x, cell.y))
		path.append(cell)
	return path


# ===== ลงมือ

## สั่งปูตามใบ มีต้นไม้ขวางก็รอคนโค่นก่อน คืน false ถ้าแนวนี้ใช้ไม่ได้แล้ว
func order(card: Dictionary) -> bool:
	var plan := {"path": card.path, "way": card.way, "home": card.get("home", 0)}
	for who in _people(card):
		_sim.memories.record(who, Memories.Kind.HEARD, Streets.WAY_NAMES[card.way])
	if card.kind == Counsel.Kind.PAVE:
		for who in _sim.notices.settle(Notices.Kind.SLOW, card.goal, Initiatives.ZONE):
			who.mood = minf(who.mood + 0.02, 1.0)
	if _trees_on(plan).is_empty():
		return _lay(plan)
	orders.append(plan)
	_sim.clearing.forget()
	return true


## ต้นไม้ที่ขวางแนวที่สั่งไว้ Clearing ส่งคนมาโค่นให้
func trees() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for plan in orders:
		found.append_array(_trees_on(plan))
	return found


func _trees_on(plan: Dictionary) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell: Vector2i in plan.path:
		if _sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST and not _sim.town.has_road(cell):
			found.append(cell)
	return found


## แนวที่โล่งแล้วปูได้เลย ที่โดนของอื่นขวางไปแล้วยกเลิก
func tick() -> void:
	for plan: Dictionary in orders.duplicate():
		if _trees_on(plan).is_empty():
			orders.erase(plan)
			_lay(plan)


func _lay(plan: Dictionary) -> bool:
	var town := _sim.town
	var path: Array[Vector2i] = []
	path.assign(plan.path)
	if town.check_path(path) != Town.BuildError.OK:
		return false
	if town.keeps_to_grid:
		return town.place_road(path.filter(is_new.bind(plan.way)), plan.way)
	var home: Building = town.buildings.get(plan.home)
	# เส้นโค้งแบบเดียวกับที่ลากเอง ทางเดิมที่ผ่านไม่ถูกแตะ ถ้าโค้งแล้วหลุดหน้าบ้านก็ปูตามช่อง
	var is_laid := true
	for part in _new_parts(path, plan.way):
		var points := PackedVector2Array()
		if home and _sim.pathfinder.walks_free and not part.any(town.is_water):
			points = town.natural_line(part)
		else:
			for cell in part:
				points.append(Vector2(cell))
		is_laid = town.lay_open(town.fit_line(points, plan.way, 1.0)) and is_laid
	if is_laid and (home == null or home.on_road):
		return true
	return town.place_road(path.filter(is_new.bind(plan.way)), plan.way)


## ช่องนี้ยังไม่มีทาง หรือมีแต่ช้ากว่าแบบที่จะปู
func is_new(cell: Vector2i, way: int) -> bool:
	return not _sim.town.has_road(cell) or _sim.pathfinder.way_cost(_sim.town.way_of(cell)) > _sim.pathfinder.way_cost(way as Streets.Way)


## แบ่งแนวเป็นท่อนที่ต้องปูใหม่ หัวท้ายแตะทางเดิมช่องหนึ่งเพื่อให้ต่อกันสนิท
func _new_parts(path: Array[Vector2i], way: int) -> Array[Array]:
	var parts: Array[Array] = []
	var part: Array[Vector2i] = []
	for i in path.size():
		if is_new(path[i], way):
			if part.is_empty() and i > 0:
				part.append(path[i - 1])
			part.append(path[i])
		elif part:
			part.append(path[i])
			parts.append(part)
			part = []
	if part:
		parts.append(part)
	return parts


func to_data() -> Dictionary:
	return {"enabled": enabled, "orders": orders.duplicate(true), "next_day": _next_day, "next_pave": _next_pave, "next_job": _next_job}


func load_data(data: Dictionary) -> void:
	enabled = data.get("enabled", false)
	orders.assign(data.get("orders", []).duplicate(true))
	_next_day = data.get("next_day", 0)
	_next_pave = data.get("next_pave", 0)
	_next_job = data.get("next_job", 0)
