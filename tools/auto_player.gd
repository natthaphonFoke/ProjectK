class_name AutoPlayer
extends RefCounted
## ผู้เล่นจำลองที่เล่นอย่างมีเหตุผล ใช้วัดสมดุลเกมโดยไม่ต้องนั่งเล่นเอง (tools/balance.gd)
## บ้านอยู่ฝั่งตะวันตก โรงงานอยู่ฝั่งตะวันออก

const THINK_SECONDS := 5.0
## ไร่หรือกระท่อมพรานหนึ่งหลังเลี้ยงได้กี่คนตามที่ผู้เล่นคาด
const FED_BY_ONE := 12
const STREET_GAP := 7
const AVENUES: Array[int] = [2, -9, 13]
const ZONE_CELLS := 14
## เริ่มทำโรงงานเมื่อมีคนเท่านี้
const CRAFT_PEOPLE := 16
## เริ่มส่งคนออกนอกเมืองเมื่อมีคนเท่านี้
const TRAVEL_PEOPLE := 24

var sim: Simulation
## จำนวนที่สร้างแต่ละชนิด
var built: Dictionary[StringName, int] = {}
var _center: Vector2i
var _until_think := 0.0
var _reach := 7
## ถนนที่ต่อถึงศาลากลาง
var _linked: Dictionary[Vector2i, bool] = {}


func _init(simulation: Simulation) -> void:
	sim = simulation
	sim.migration.auto_accept = true
	sim.trade.auto_sell = true
	_center = sim.world.size / 2
	_pave()


func tick() -> void:
	sim.tick()
	_until_think -= Simulation.STEP
	if _until_think <= 0.0:
		_until_think = THINK_SECONDS
		_think()


func _think() -> void:
	if not sim.stories.pending.is_empty() and not sim.stories.choose(0):
		sim.stories.choose(1)
	sim.festival.hold(sim.day(), sim.hour(), sim.raids.is_calm())
	sim.eras.advance()
	for i in range(sim.requests.open.size() - 1, -1, -1):
		if not sim.requests.send(i):
			sim.requests.prepare(i)
	if sim.villagers.size() >= TRAVEL_PEOPLE and sim.raids.is_calm():
		_travel()
	if sim.town.sites().size() >= 2:
		return
	var people := sim.residents().size()
	_mark(Goods.Kind.WOOD, ZONE_CELLS + people / 4)
	_mark(Goods.Kind.STONE, 4)
	var food_places := _count(BuildingTypes.FARM) + _count(BuildingTypes.HUNTER)
	if food_places * FED_BY_ONE < people + 4:
		if _count(BuildingTypes.HUNTER) >= _count(BuildingTypes.FARM) or not _build(BuildingTypes.HUNTER, Vector2i(9, 2)):
			_build(BuildingTypes.FARM, Vector2i(8, 2))
	elif sim.heroes.count() > 0 and _count(BuildingTypes.TRAINING_YARD) == 0 and _build(BuildingTypes.TRAINING_YARD, Vector2i(4, -5)):
		pass
	elif people >= sim.migration.housing() - 1 and people < Eras.CROWD[sim.town.era]:
		_build(BuildingTypes.COTTAGE, Vector2i(-6, 2))
	elif _count(BuildingTypes.STOREHOUSE) < people / 20:
		_build(BuildingTypes.STOREHOUSE, Vector2i(5, 2))
	elif _count(BuildingTypes.WOODCUTTER) < people / 18:
		_build(BuildingTypes.WOODCUTTER, _nearest_zone() - _center)
	elif people >= CRAFT_PEOPLE:
		_craft(people)


## โรงงานตามลำดับที่คุ้ม แล้วเพิ่มตามจำนวนคน จากนั้นยกระดับบ้าน
func _craft(people: int) -> void:
	var wishes: Array[Array] = [[BuildingTypes.BAKERY, Vector2i(3, 3), 45], [BuildingTypes.TAVERN, Vector2i(-3, -5), 70],
		[BuildingTypes.PASTURE, Vector2i(10, -4), 45], [BuildingTypes.WEAVER, Vector2i(9, -2), 60]]
	for wish in wishes:
		if _count(wish[0]) < 1 + (people - CRAFT_PEOPLE) / wish[2]:
			_build(wish[0], wish[1])
			return
	if _saving_for_castle():
		return
	if sim.town.era > 0:
		for wish in [[BuildingTypes.MINE, Vector2i(12, 3)], [BuildingTypes.SMITHY, Vector2i(10, 5)], [BuildingTypes.FOUNTAIN, Vector2i(-6, 6)],
				[BuildingTypes.SCHOOL, Vector2i(-4, 9)], [BuildingTypes.CHAPEL, Vector2i(-9, 4)], [BuildingTypes.WATCHTOWER, Vector2i(6, -7)]]:
			if _count(wish[0]) == 0:
				if _build(wish[0], wish[1]):
					return
				if not sim.town.stock.missing(BuildingTypes.cost_of(wish[0])).is_empty():
					return
	for tier in BuildingTypes.MAX_TIER:
		for home: Building in sim.town.buildings.values():
			if home.type == BuildingTypes.COTTAGE and home.tier == tier and sim.town.upgrade(home.origin):
				return


## ยุคนคร: เก็บของให้ครบแล้วสร้างปราสาทก่อนอย่างอื่น คลังต้องจุพอด้วย
func _saving_for_castle() -> bool:
	if sim.town.era < Eras.LAST or _count(BuildingTypes.CASTLE) > 0:
		return false
	var most: int = BuildingTypes.cost_of(BuildingTypes.CASTLE).values().max()
	if sim.town.stock.capacity < most:
		_build(BuildingTypes.STOREHOUSE, Vector2i(5, 2))
	else:
		_build(BuildingTypes.CASTLE, Vector2i(3, -9))
	return true


## ช่วยคนที่ล้มก่อน แล้วปราบรังที่ได้เปรียบ แล้วส่งคาราวานทีละกลุ่ม
func _travel() -> void:
	var trips := sim.expeditions
	for trip in trips.trips:
		if trip.state == Trip.State.STRANDED:
			trips.send(Trip.Kind.RESCUE, trip.place, trips.candidates(Trip.Kind.RESCUE).slice(0, trip.hands_needed()), sim.ticks)
			return
	if trips.trips.size() >= 1:
		return
	for lair: Region.Place in Region.LAIRS:
		if sim.region.is_quiet(lair, sim.ticks):
			continue
		var fighters := trips.candidates(Trip.Kind.FIGHT)
		for count in range(2, mini(fighters.size(), Expeditions.MAX_PARTY) + 1):
			var party := fighters.slice(0, count)
			if Expeditions.odds_level(trips.odds(lair, party)) >= 3 and trips.send(Trip.Kind.FIGHT, lair, party, sim.ticks):
				return
	var towns := Region.TOWNS.duplicate()
	towns.sort_custom(func(a: Region.Place, b: Region.Place) -> bool: return sim.region.friendship[a] < sim.region.friendship[b])
	for place: Region.Place in towns:
		var cargo: Dictionary[int, int] = {}
		for goods: int in Region.WANTS[place]:
			var spare := sim.town.stock.amount(goods) - int(sim.town.stock.capacity * Trade.KEEP)
			if spare >= Trade.LOT and cargo.is_empty():
				cargo[goods] = mini(spare / Trade.LOT * Trade.LOT, 40)
		if not cargo.is_empty() and trips.send(Trip.Kind.TRADE, place, trips.candidates(Trip.Kind.TRADE).slice(0, 2), sim.ticks, cargo, Region.OFFERS[place][0]):
			return


## ถนนตามแนวนอนหลายสาย เชื่อมด้วยสายแนวตั้ง
func _pave() -> void:
	for y in range(-_reach, _reach + 1):
		for x in AVENUES:
			if absi(x) <= _reach:
				_road(_center + Vector2i(x, y))
	for step in range(-_reach, _reach + 1):
		for y in range(2 - STREET_GAP * 4, _reach + 1, STREET_GAP):
			if absi(y) <= _reach:
				_road(_center + Vector2i(step, y))
	_linked.clear()
	var frontier: Array[Vector2i] = sim.town.hall_cells().filter(sim.town.has_road)
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		_linked[cell] = true
		for step in Town.NEIGHBORS:
			if sim.town.has_road(cell + step) and not _linked.has(cell + step):
				frontier.append(cell + step)


## แนวถนนที่วางแผนไว้ กันที่ไว้แม้ยังมีป่าขวาง
func _is_street(cell: Vector2i) -> bool:
	var at := cell - _center
	return at.x in AVENUES or posmod(at.y - 2, STREET_GAP) == 0


func _blocks_street(plan: Building) -> bool:
	return plan.type != BuildingTypes.CASTLE and Town.cells_in(plan.footprint()).any(_is_street)


func _road(cell: Vector2i) -> void:
	if sim.town.check_cell(cell) == Town.BuildError.OK and not sim.town.quarter.has(cell):
		sim.town.place_road([cell] as Array[Vector2i])


func _count(type: StringName) -> int:
	return built.get(type, 0)


## วางให้ใกล้จุดที่อยากได้ที่สุดและติดถนน คืน false ถ้าของไม่พอหรือไม่มีที่
func _build(type: StringName, wish: Vector2i) -> bool:
	if not sim.gather_for(BuildingTypes.cost_of(type)).is_empty():
		return false
	var best := Town.NOWHERE
	var best_score := INF
	for cell in Town.cells_in(Rect2i(_center, Vector2i.ONE).grow(_reach + 8)):
		var score := Vector2(cell - _center - wish).length()
		if score >= best_score or sim.town.check_building(type, cell, false) != Town.BuildError.OK:
			continue
		var plan := sim.town.plan_building(type, cell)
		if _blocks_street(plan):
			continue
		if not Town.adjacent_cells(plan).any(func(near: Vector2i) -> bool: return _linked.has(near)):
			continue
		if type == BuildingTypes.HUNTER and Production.hunting_efficiency(sim.world, plan.footprint()) < 0.6:
			continue
		score += 3.0 * Surroundings.homes_near(sim.town, type, plan.footprint()).size()
		if type == BuildingTypes.COTTAGE:
			score += 3.0 * Surroundings.noise_near(sim.town, plan.footprint()).size()
		if score < best_score:
			best = cell
			best_score = score
	if best == Town.NOWHERE:
		if type != BuildingTypes.HUNTER:
			_reach = mini(_reach + 4, 23)
			var before := _linked.size()
			_pave()
			if _linked.size() > before:
				return false
		best = _reach_out(type, wish)
		if best == Town.NOWHERE:
			return false
	if type == BuildingTypes.COTTAGE:
		# ระบายทีละแปลงติดกัน บ้านจึงรวมเป็นหลังใหญ่ขึ้นเองเหมือนที่ผู้เล่นทำ
		sim.paint_homes(Town.cells_in(Rect2i(best, Vector2i.ONE * BuildingTypes.SIZES[type])))
		sim.settle_homes()
	else:
		sim.build(type, best)
	built[type] = _count(type) + 1
	return true


## ไม่มีที่ว่างติดถนนแล้ว ต่อถนนอ้อมป่าและน้ำไปหาที่ใหม่ที่ใกล้ที่สุด คืนช่องที่วางได้
func _reach_out(type: StringName, wish: Vector2i) -> Vector2i:
	var from: Dictionary[Vector2i, Vector2i] = {}
	var steps: Dictionary[Vector2i, int] = {}
	var queue: Array[Vector2i] = []
	for cell in _linked:
		steps[cell] = 0
		queue.append(cell)
	var head := 0
	while head < queue.size():
		var cell := queue[head]
		head += 1
		for step in Town.NEIGHBORS:
			var next := cell + step
			if not steps.has(next) and sim.town.check_cell(next) == Town.BuildError.OK:
				steps[next] = steps[cell] + 1
				from[next] = cell
				queue.append(next)
	var best := Town.NOWHERE
	var best_score := INF
	var best_path: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, sim.world.size)):
		var far := Vector2(cell - _center - wish).length() * 0.5
		if far >= best_score or sim.town.check_building(type, cell, false) != Town.BuildError.OK:
			continue
		var plan := sim.town.plan_building(type, cell)
		if _blocks_street(plan) or type == BuildingTypes.HUNTER and Production.hunting_efficiency(sim.world, plan.footprint()) < 0.6:
			continue
		for door in Town.adjacent_cells(plan):
			if not steps.has(door) or far + steps[door] >= best_score:
				continue
			var path: Array[Vector2i] = []
			var at := door
			while from.has(at):
				path.append(at)
				at = from[at]
			if path.any(func(step: Vector2i) -> bool: return plan.footprint().has_point(step)):
				continue
			best = cell
			best_score = far + steps[door]
			best_path = path
	if best != Town.NOWHERE:
		sim.town.place_road(best_path)
		for cell in best_path:
			_linked[cell] = true
	return best


## กำหนดเขตที่ช่องใกล้เมืองที่สุดให้มีครบ wanted ช่อง
func _mark(kind: Goods.Kind, wanted: int) -> void:
	var have: int = sim.zones.cells_by_kind().get(kind, []).size()
	if have >= wanted / 2:
		return
	var home: Vector2i = sim.pathfinder.nearest_walkable(_center, 1)[0]
	var cells := sim.zones.harvestable_in(Rect2i(Vector2i.ZERO, sim.world.size), kind).filter(
		func(cell: Vector2i) -> bool: return not sim.zones.has(cell) and sim.pathfinder.is_reachable(home, cell))
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return _wood_order(a) < _wood_order(b))
	for cell: Vector2i in cells.slice(0, wanted - have):
		sim.mark_zone(Rect2i(cell, Vector2i.ONE), kind)


## ตัดที่ขวางแนวถนนก่อน แล้วค่อยตัดที่ใกล้เมือง
func _wood_order(cell: Vector2i) -> int:
	return cell.distance_squared_to(_center) - (200 if _is_street(cell) else 0)


func _nearest_zone() -> Vector2i:
	var cells: Array = sim.zones.cells_by_kind().get(Goods.Kind.WOOD, [])
	return cells[0] if cells else _center
