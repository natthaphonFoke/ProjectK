class_name WorkQuarter
extends RefCounted
## ย่านงานที่ผู้เล่นระบายไว้: ชาวบ้านที่อยากมีร้านของตัวเองมาเปิดไร่ โรงอบ โรงทอ หรือเหมืองเอง
## เลือกจากสิ่งที่เมืองขาดกับสิ่งที่คนในเมืองถนัด ทีละหลัง เมื่อของในคลังเหลือพอ

signal changed
## มีคนขอเปิดร้าน และเปิดได้แล้ว
signal planned(keeper: Villager, building: Building)
signal opened(keeper: Villager, building: Building)

const CHECK_TICKS := 100
const HOURS := Vector2(7.0, 17.0)
## หนึ่งหลังพอสำหรับคนเท่านี้
const PEOPLE: Dictionary[StringName, float] = {
	BuildingTypes.FARM: 9.0, BuildingTypes.HUNTER: 14.0, BuildingTypes.FISHERY: 14.0, BuildingTypes.ORCHARD: 13.0, BuildingTypes.BAKERY: 16.0, BuildingTypes.PASTURE: 22.0,
	BuildingTypes.WEAVER: 22.0, BuildingTypes.TAVERN: 30.0, BuildingTypes.MINE: 26.0, BuildingTypes.SMITHY: 26.0}
## ต้องมีสิ่งนี้ก่อน ร้านจึงมีของให้ทำ
const AFTER: Dictionary[StringName, StringName] = {
	BuildingTypes.BAKERY: BuildingTypes.FARM, BuildingTypes.TAVERN: BuildingTypes.FARM,
	BuildingTypes.WEAVER: BuildingTypes.PASTURE, BuildingTypes.SMITHY: BuildingTypes.MINE}
const FOOD: Array[StringName] = [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.FISHERY, BuildingTypes.ORCHARD]
## อาหารเหลือไม่ถึงเท่านี้มื้อต่อคน ที่ทำอาหารมาก่อน
const FEW_MEALS := 3
## ป่าหรือหินรอบที่ต้องพอ
const GOOD_PLACE := 0.55
## ของที่ต้องเหลือไว้หลังสร้าง
const LEFT_OVER := 10
const DREAM: Dictionary[int, float] = {Minds.Dream.MASTER: 2.0, Minds.Dream.RICH: 1.7, Minds.Dream.EASY: 0.3}

var _sim: Simulation
var _cells: Dictionary[Vector2i, bool] = {}
## วันที่มีคนเปิดร้านล่าสุด วันละร้านเดียว ผู้เล่นจึงตามทัน
var _last_day := 0


func _init(sim: Simulation) -> void:
	_sim = sim
	sim.construction.finished.connect(_on_finished)
	for gone: Signal in [sim.villager_died, sim.villager_left]:
		gone.connect(func(who: Villager) -> void: _release(who.id))


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


## ทุ่งหญ้าหรือป่าที่ไม่ใช่ย่านบ้าน ระบายทับอาคารเดิมได้
func can_paint(cell: Vector2i) -> bool:
	var town := _sim.town
	if not town.world.in_bounds(cell) or town.is_hidden(cell) or town.has_road(cell) or town.quarter.has(cell) or town.is_water(cell):
		return false
	var building := town.building_at(cell)
	return town.world.terrain_at(cell) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] and (building == null or building.type != BuildingTypes.COTTAGE)


## คืนช่องที่เพิ่งระบาย ต้นไม้ในนั้นถูกสั่งโค่นให้ด้วย
func paint(wanted: Array[Vector2i]) -> Array[Vector2i]:
	var added := wanted.filter(func(cell: Vector2i) -> bool: return not _cells.has(cell) and can_paint(cell))
	for cell: Vector2i in added:
		_cells[cell] = true
	if not added.is_empty():
		if not _sim.clearing.enabled:
			_sim.zones.mark_cells(added.filter(func(cell: Vector2i) -> bool: return _sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST))
		changed.emit()
	return added


func erase(unwanted: Array[Vector2i]) -> bool:
	var before := _cells.size()
	for cell in unwanted:
		_cells.erase(cell)
	if _cells.size() != before:
		changed.emit()
	return _cells.size() != before


## เรียกทุก CHECK_TICKS เปิดร้านใหม่หนึ่งหลังถ้ามีคนอยากเปิดและมีที่ คืนหลังที่เริ่มสร้าง
func grow(hour: float) -> Building:
	if _cells.is_empty() or _last_day == _sim.day() or hour < HOURS.x or hour >= HOURS.y or _sim.town.sites().any(func(site: Building) -> bool: return site.keeper != 0):
		return null
	var ideas := ideas()
	for idea in ideas:
		var spot := _place_for(idea.type)
		if spot == Town.NOWHERE:
			continue
		var site := _sim.build(idea.type, spot)
		if site == null:
			continue
		site.keeper = idea.who.id
		_last_day = _sim.day()
		planned.emit(idea.who, site)
		return site
	return null


## ร้านที่มีคนอยากเปิดและเมืองจ่ายไหว น่าทำที่สุดก่อน แต่ละข้อมี type who score
func ideas() -> Array[Dictionary]:
	var town := _sim.town
	var people := _sim.residents().size()
	var is_short := town.stock.food() < people * Needs.MEAL * FEW_MEALS
	var found: Array[Dictionary] = []
	for type in PEOPLE:
		if BuildingTypes.ERAS.get(type, 0) > town.era or (AFTER.has(type) and not town.has_any(AFTER[type])):
			continue
		var want := ceili(people / PEOPLE[type])
		var have := town.count_of(type)
		if have >= want:
			continue
		var cost := BuildingTypes.cost_of(type)
		if cost.keys().any(func(kind: int) -> bool: return town.stock.amount(kind) < cost[kind] + LEFT_OVER):
			continue
		var who := _founder_for(type)
		if who == null:
			continue
		var score := float(want - have) / want * _wish(who, type) * (4.0 if is_short and type in FOOD else 1.0)
		found.append({"type": type, "who": who, "score": score})
	found.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score)
	return found


func keeper_of(building: Building) -> Villager:
	if building.keeper == 0:
		return null
	for villager in _sim.residents():
		if villager.id == building.keeper:
			return villager
	return null


## ร้านของคนนี้ null ถ้าไม่มี
func shop_of(villager: Villager) -> Building:
	for building: Building in _sim.town.buildings.values():
		if building.keeper == villager.id:
			return building
	return null


static func makes(type: StringName) -> Goods.Kind:
	return Crafts.RECIPES[type].makes if Crafts.RECIPES.has(type) else BuildingTypes.PRODUCES[type]


func to_data() -> Dictionary:
	return {"cells": cells(), "last_day": _last_day}


func load_data(data: Dictionary) -> void:
	_cells.clear()
	for cell: Vector2i in data.get("cells", []):
		_cells[cell] = true
	_last_day = data.get("last_day", 0)


func _founder_for(type: StringName) -> Villager:
	var best: Villager = null
	var best_wish := 0.0
	for villager in _sim.villagers:
		if Heroes.is_hero(villager) or villager.health < 0.5 or shop_of(villager):
			continue
		var wish := _wish(villager, type)
		if wish > best_wish:
			best = villager
			best_wish = wish
	return best


## อยากเปิดร้านแบบนี้แค่ไหน
func _wish(villager: Villager, type: StringName) -> float:
	var skill := Skills.FOR_GOODS[makes(type)]
	return (1.0 + 0.4 * villager.skill_level(skill)) * (Jobs.GIFT if villager.gift == skill else 1.0) \
		* DREAM.get(villager.dream, 1.0) * (0.5 + villager.ambition) * (1.4 if villager.trade == -1 else 1.0)


## ที่ในย่านที่ติดถนน ใกล้ป่าหรือหินถ้าต้องใช้ นอกนั้นใกล้ศาลากลาง
func _place_for(type: StringName) -> Vector2i:
	var town := _sim.town
	var size := BuildingTypes.SIZES[type]
	var middle := Vector2(town.world.heart)
	var best := Town.NOWHERE
	var best_score := -INF
	for origin in _cells:
		var rect := Rect2i(origin, Vector2i(size, size))
		if not Town.cells_in(rect).all(has) or town.check_building(type, origin, false) != Town.BuildError.OK \
				or not town.is_by_road(town.plan_building(type, origin)):
			continue
		var score := -middle.distance_to(origin) * 0.01
		if type == BuildingTypes.HUNTER or type == BuildingTypes.MINE or type == BuildingTypes.FISHERY:
			var good := Production.hunting_efficiency(town.world, rect) if type == BuildingTypes.HUNTER else Production.fishing_efficiency(town.world, rect) if type == BuildingTypes.FISHERY else Production.mining_efficiency(town.world, rect)
			if good < GOOD_PLACE:
				continue
			score += good
		if score > best_score:
			best_score = score
			best = origin
	return best


## สร้างเสร็จแล้ว เจ้าของร้านเริ่มอาชีพนี้
func _on_finished(building: Building) -> void:
	var who := keeper_of(building)
	if who == null or Heroes.is_hero(who):
		return
	# ครัวกับร้านปลายน้ำขายของในร้านเอง ไม่มีสินค้าเข้าคลัง อาชีพเดิมจึงไม่เปลี่ยน
	if Crafts.RECIPES.has(building.type) or BuildingTypes.PRODUCES.has(building.type):
		who.trade = makes(building.type)
		who.trade_days = 0
	_sim.memories.record(who, Memories.Kind.OWN_SHOP, BuildingTypes.NAMES[building.type])
	_sim.chronicle.add(Chronicle.Kind.SHOP, "%s เปิด%sในย่านงาน" % [who.name, BuildingTypes.NAMES[building.type]])
	opened.emit(who, building)


func _release(id: int) -> void:
	for building: Building in _sim.town.buildings.values():
		if building.keeper == id:
			building.keeper = 0
