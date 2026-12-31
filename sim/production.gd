class_name Production
extends RefCounted
## ของที่เกิดเองในไร่ คอกแกะ และในป่ารอบกระท่อมพราน ชาวบ้านต้องมาเก็บเองจึงจะเข้าคลัง

## หน่วยต่อวินาทีเมื่อสภาพสมบูรณ์
const RATES: Dictionary[StringName, float] = {
	BuildingTypes.FARM: 0.2,
	BuildingTypes.HUNTER: 0.17,
	BuildingTypes.FISHERY: 0.18,
	BuildingTypes.ORCHARD: 0.22,
	BuildingTypes.PASTURE: 0.12,
	BuildingTypes.MINE: 0.12,
}
## สะสมรอเก็บได้สูงสุดต่ออาคาร
const MAX_READY := 30.0
## ระยะล่าสัตว์นับจากขอบกระท่อม
const HUNT_RANGE := 6
## จำนวนช่องป่าในระยะที่ทำให้มีสัตว์เต็มที่ น้อยกว่านี้ได้ตามสัดส่วน
const FULL_FOREST := 40
## ระยะจับปลาและระยะวางกระท่อมประมงใกล้น้ำ
const FISH_RANGE := 5
const FISH_PLACE_RANGE := 2
const FULL_WATER := 18
## เหมืองได้แร่มากเมื่อมีหินรอบ แต่ขุดลึกลงไปได้เสมอแม้หินบนดินหมด
const MINE_RANGE := 5
const FULL_ROCK := 8
const DEEP_MINE := 0.35

## ตั้งโดย Simulation
var season := Seasons.Kind.SPRING
var _town: Town
var _virtues: Virtues
var _hunting: HuntingGrounds


func _init(town: Town, virtues: Virtues = null, hunting: HuntingGrounds = null) -> void:
	_town = town
	_hunting = hunting
	_virtues = virtues
	refresh()


func tick(delta: float) -> void:
	for building: Building in _town.buildings.values():
		if building.connected and RATES.has(building.type):
			building.ready = minf(building.ready + RATES[building.type] * building.efficiency * BuildingLevels.OUTPUT[building.level] * Seasons.growth(building.type, season) * delta, MAX_READY)


## เรียกเมื่ออาคารหรือป่าเปลี่ยน
func refresh() -> void:
	for building: Building in _town.buildings.values():
		if building.type == BuildingTypes.HUNTER:
			building.efficiency = _hunting.efficiency(building.footprint()) if _hunting else hunting_efficiency(_town.world, building.footprint())
		elif building.type == BuildingTypes.FISHERY:
			building.efficiency = fishing_efficiency(_town.world, building.footprint())
		elif building.type == BuildingTypes.MINE:
			building.efficiency = mining_efficiency(_town.world, building.footprint())
		elif RATES.has(building.type):
			building.efficiency = 1.0
		if _virtues and _virtues.enabled and RATES.has(building.type) and Virtues.SUITS.has(building.type):
			building.efficiency *= _virtues.factor(building.type, building.cells())
			building.land = _virtues.main_kind(building.cells())


static func hunting_efficiency(world: WorldMap, footprint: Rect2i) -> float:
	return minf(float(forest_cells(world, footprint).size()) / FULL_FOREST, 1.0)


static func fishing_efficiency(world: WorldMap, footprint: Rect2i) -> float:
	var waters := Town.cells_in(footprint.grow(FISH_RANGE)).filter(func(cell: Vector2i) -> bool:
		return world.in_bounds(cell) and world.terrain_at(cell) == WorldMap.Terrain.WATER).size()
	if waters == 0:
		return 0.0
	return clampf(float(waters) / FULL_WATER, 0.35, 1.0)


## มีน้ำอยู่ใกล้ฐานอาคารพอจะสร้างกระท่อมประมงไหม
static func has_water_near(world: WorldMap, footprint: Rect2i) -> bool:
	for cell in Town.cells_in(footprint.grow(FISH_PLACE_RANGE)):
		if world.in_bounds(cell) and world.terrain_at(cell) == WorldMap.Terrain.WATER:
			return true
	return false


## ช่องริมน้ำรอบกระท่อมประมงที่ยืนตกปลาได้จริง ใช้ Leisure.water_beside เช็คน้ำเสมอ
static func fishing_spots(town: Town, footprint: Rect2i) -> Array[Vector2i]:
	var spots: Array[Vector2i] = []
	for cell in Town.cells_in(footprint.grow(FISH_RANGE)):
		if not town.world.in_bounds(cell) or footprint.has_point(cell):
			continue
		if town.building_at(cell) != null or town.decor_at(cell) != &"":
			continue
		if not (town.world.is_plain(cell) or town.is_crossed(cell)):
			continue
		if Leisure.water_beside(town, cell) != Vector2i.ZERO:
			spots.append(cell)
	return spots


static func mining_efficiency(world: WorldMap, footprint: Rect2i) -> float:
	var rocks := Town.cells_in(footprint.grow(MINE_RANGE)).filter(func(cell: Vector2i) -> bool:
		return world.terrain_at(cell) == WorldMap.Terrain.ROCK).size()
	return clampf(float(rocks) / FULL_ROCK, DEEP_MINE, 1.0)


static func forest_cells(world: WorldMap, footprint: Rect2i) -> Array[Vector2i]:
	return Town.cells_in(footprint.grow(HUNT_RANGE)).filter(func(cell: Vector2i) -> bool:
		return world.terrain_at(cell) == WorldMap.Terrain.FOREST)
