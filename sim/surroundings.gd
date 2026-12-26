class_name Surroundings
extends RefCounted
## รอบอาคารเป็นอย่างไร: เสียงและฝุ่นจากโรงงานที่รบกวนบ้าน และช่องว่างรอบอาคารเป็นฝั่งไหน
## คิดใหม่ทุกครั้งที่เมืองหรือป่าเปลี่ยน จึงไม่ต้องบันทึก

enum Ground { HOME, WORK, FARM }

## รบกวนไกลกี่ช่องและแรงแค่ไหนเมื่ออยู่ติดกัน อาคารที่ไม่มีในนี้ไม่รบกวนใคร
const RANGES: Dictionary[StringName, int] = {BuildingTypes.QUARRY: 5, BuildingTypes.WOODCUTTER: 5, BuildingTypes.HUNTER: 3}
const POWER: Dictionary[StringName, float] = {BuildingTypes.QUARRY: 1.0, BuildingTypes.WOODCUTTER: 0.8, BuildingTypes.HUNTER: 0.35}
const NOISE_NAMES: Dictionary[StringName, String] = {
	BuildingTypes.QUARRY: "เสียงและฝุ่นจากโรงหินใกล้บ้าน",
	BuildingTypes.WOODCUTTER: "เสียงจากโรงตัดไม้ใกล้บ้าน",
	BuildingTypes.HUNTER: "กลิ่นจากกระท่อมพรานใกล้บ้าน",
}
## ต้นไม้หนึ่งช่องที่คั่นอยู่ลดเสียงลงเท่าใด และลดได้มากสุดเท่าใด
const TREE_SOFTENS := 0.2
const MAX_SOFTENED := 0.7
## หลายโรงงานรวมกันไม่เกินนี้
const MAX_LEVEL := 1.4
## ต่ำกว่านี้ไม่รู้สึก
const FELT := 0.08
## ผลต่ออารมณ์เมื่อระดับเป็น 1
const MOOD_EFFECT := -0.18
const SIDES: Dictionary[StringName, Ground] = {
	BuildingTypes.COTTAGE: Ground.HOME, BuildingTypes.TOWN_HALL: Ground.HOME,
	BuildingTypes.WOODCUTTER: Ground.WORK, BuildingTypes.QUARRY: Ground.WORK, BuildingTypes.STOREHOUSE: Ground.WORK,
	BuildingTypes.HUNTER: Ground.WORK, BuildingTypes.FARM: Ground.FARM, BuildingTypes.TRAINING_YARD: Ground.HOME,
	BuildingTypes.BAKERY: Ground.HOME, BuildingTypes.TAVERN: Ground.HOME, BuildingTypes.PASTURE: Ground.FARM, BuildingTypes.WEAVER: Ground.WORK,
}
## สวนกว้างกว่าลานโรงงาน
const REACH: Dictionary[Ground, int] = {Ground.HOME: 2, Ground.WORK: 1, Ground.FARM: 1}

var _town: Town
## บ้านที่ถูกรบกวน: ระดับรวม และชนิดที่รบกวนมากที่สุด
var _levels: Dictionary[int, float] = {}
var _worst: Dictionary[int, StringName] = {}


func _init(town: Town) -> void:
	_town = town


func refresh() -> void:
	_levels.clear()
	_worst.clear()
	for house: Building in _town.buildings.values():
		if house.type != BuildingTypes.COTTAGE:
			continue
		var total := 0.0
		var most := 0.0
		for other: Building in _town.buildings.values():
			if not other.connected or not RANGES.has(other.type):
				continue
			var level := level_between(_town, other.type, other.footprint(), house.footprint())
			total += level
			if level > most:
				most = level
				_worst[house.id] = other.type
		if total >= FELT:
			_levels[house.id] = minf(total, MAX_LEVEL)


## 0 คือเงียบสงบ
func level_of(home: int) -> float:
	return _levels.get(home, 0.0)


## สาเหตุหลักที่บ้านนี้ถูกรบกวน
func reason_of(home: int) -> String:
	return NOISE_NAMES[_worst[home]] if _levels.has(home) else ""


## โรงงานชนิด type ที่ตั้งบน rect รบกวนบ้านบน home แค่ไหน
static func level_between(town: Town, type: StringName, rect: Rect2i, home: Rect2i) -> float:
	var gap := Neighborhoods.gap_between(rect, home)
	if not RANGES.has(type) or gap >= RANGES[type]:
		return 0.0
	var level := POWER[type] * (1.0 - float(maxi(gap, 0)) / RANGES[type])
	return level * (1.0 - minf(_trees_between(town, rect, home) * TREE_SOFTENS, MAX_SOFTENED))


## บ้านที่จะโดนรบกวนถ้าวางโรงงานตรงนี้
static func homes_near(town: Town, type: StringName, rect: Rect2i) -> Array[Building]:
	var found: Array[Building] = []
	for house: Building in town.buildings.values():
		if house.type == BuildingTypes.COTTAGE and level_between(town, type, rect, house.footprint()) >= FELT:
			found.append(house)
	return found


## โรงงานที่จะรบกวนบ้านถ้าวางบ้านตรงนี้
static func noise_near(town: Town, home: Rect2i) -> Array[Building]:
	var found: Array[Building] = []
	for other: Building in town.buildings.values():
		if RANGES.has(other.type) and level_between(town, other.type, other.footprint(), home) >= FELT:
			found.append(other)
	return found


## ช่องหญ้าว่างรอบอาคารอยู่ฝั่งไหน โรงงานชนะบ้านเมื่ออยู่ติดกัน
static func sides(town: Town) -> Dictionary[Vector2i, Ground]:
	var found: Dictionary[Vector2i, Ground] = {}
	for side: Ground in [Ground.HOME, Ground.FARM, Ground.WORK]:
		for building: Building in town.buildings.values():
			if SIDES[building.type] != side:
				continue
			for cell in Town.cells_in(building.footprint().grow(REACH[side])):
				if town.check_cell(cell) == Town.BuildError.OK:
					found[cell] = side
	return found


## จำนวนช่องป่าบนเส้นตรงจากกลางโรงงานถึงกลางบ้าน
static func _trees_between(town: Town, from: Rect2i, to: Rect2i) -> int:
	var start := Vector2(from.position) + Vector2(from.size - Vector2i.ONE) / 2.0
	var goal := Vector2(to.position) + Vector2(to.size - Vector2i.ONE) / 2.0
	var steps := ceili(start.distance_to(goal))
	var seen: Dictionary[Vector2i, bool] = {}
	for i in range(1, steps):
		var cell := Vector2i(start.lerp(goal, i / float(steps)).round())
		if town.world.in_bounds(cell) and town.world.terrain_at(cell) == WorldMap.Terrain.FOREST:
			seen[cell] = true
	return seen.size()
