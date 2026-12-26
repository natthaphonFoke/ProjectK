class_name Production
extends RefCounted
## ของที่เกิดเองในไร่ คอกแกะ และในป่ารอบกระท่อมพราน ชาวบ้านต้องมาเก็บเองจึงจะเข้าคลัง

## หน่วยต่อวินาทีเมื่อสภาพสมบูรณ์
const RATES: Dictionary[StringName, float] = {
	BuildingTypes.FARM: 0.2,
	BuildingTypes.HUNTER: 0.17,
	BuildingTypes.PASTURE: 0.12,
	BuildingTypes.MINE: 0.12,
}
## สะสมรอเก็บได้สูงสุดต่ออาคาร
const MAX_READY := 30.0
## ระยะล่าสัตว์นับจากขอบกระท่อม
const HUNT_RANGE := 6
## จำนวนช่องป่าในระยะที่ทำให้มีสัตว์เต็มที่ น้อยกว่านี้ได้ตามสัดส่วน
const FULL_FOREST := 40
## เหมืองได้แร่มากเมื่อมีหินรอบ แต่ขุดลึกลงไปได้เสมอแม้หินบนดินหมด
const MINE_RANGE := 5
const FULL_ROCK := 8
const DEEP_MINE := 0.35

## ตั้งโดย Simulation
var season := Seasons.Kind.SPRING
var _town: Town


func _init(town: Town) -> void:
	_town = town
	refresh()


func tick(delta: float) -> void:
	for building: Building in _town.buildings.values():
		if building.connected and RATES.has(building.type):
			building.ready = minf(building.ready + RATES[building.type] * building.efficiency * Seasons.growth(building.type, season) * delta, MAX_READY)


## เรียกเมื่ออาคารหรือป่าเปลี่ยน
func refresh() -> void:
	for building: Building in _town.buildings.values():
		if building.type == BuildingTypes.HUNTER:
			building.efficiency = hunting_efficiency(_town.world, building.footprint())
		elif building.type == BuildingTypes.MINE:
			building.efficiency = mining_efficiency(_town.world, building.footprint())


static func hunting_efficiency(world: WorldMap, footprint: Rect2i) -> float:
	return minf(float(forest_cells(world, footprint).size()) / FULL_FOREST, 1.0)


static func mining_efficiency(world: WorldMap, footprint: Rect2i) -> float:
	var rocks := Town.cells_in(footprint.grow(MINE_RANGE)).filter(func(cell: Vector2i) -> bool:
		return world.terrain_at(cell) == WorldMap.Terrain.ROCK).size()
	return clampf(float(rocks) / FULL_ROCK, DEEP_MINE, 1.0)


static func forest_cells(world: WorldMap, footprint: Rect2i) -> Array[Vector2i]:
	return Town.cells_in(footprint.grow(HUNT_RANGE)).filter(func(cell: Vector2i) -> bool:
		return world.terrain_at(cell) == WorldMap.Terrain.FOREST)
