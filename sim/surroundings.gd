class_name Surroundings
extends RefCounted
## รอบอาคารเป็นอย่างไร: เสียงและฝุ่นจากโรงงานที่รบกวนบ้าน และช่องว่างรอบอาคารเป็นฝั่งไหน
## คิดใหม่ทุกครั้งที่เมืองหรือป่าเปลี่ยน จึงไม่ต้องบันทึก

enum Ground { HOME, WORK, FARM, DECOR }

## รบกวนไกลกี่ช่องและแรงแค่ไหนเมื่ออยู่ติดกัน อาคารที่ไม่มีในนี้ไม่รบกวนใคร
const RANGES: Dictionary[StringName, int] = {BuildingTypes.QUARRY: 5, BuildingTypes.WOODCUTTER: 5, BuildingTypes.HUNTER: 3,
	BuildingTypes.MINE: 6, BuildingTypes.SMITHY: 4}
const POWER: Dictionary[StringName, float] = {BuildingTypes.QUARRY: 1.0, BuildingTypes.WOODCUTTER: 0.8, BuildingTypes.HUNTER: 0.35,
	BuildingTypes.MINE: 1.1, BuildingTypes.SMITHY: 0.7}
const NOISE_NAMES: Dictionary[StringName, String] = {
	BuildingTypes.QUARRY: "เสียงและฝุ่นจากโรงหินใกล้บ้าน",
	BuildingTypes.WOODCUTTER: "เสียงจากโรงตัดไม้ใกล้บ้าน",
	BuildingTypes.HUNTER: "กลิ่นจากกระท่อมพรานใกล้บ้าน",
	BuildingTypes.MINE: "เสียงและฝุ่นจากเหมืองใกล้บ้าน",
	BuildingTypes.SMITHY: "เสียงค้อนจากโรงตีเหล็กใกล้บ้าน",
}
## ของสวยงามที่บ้านรอบๆ ชอบ: ไกลกี่ช่อง ผลต่ออารมณ์ และข้อความ ชนิดเดียวกันหลายหลังไม่บวกกัน
const CHEER_RANGES: Dictionary[StringName, int] = {BuildingTypes.CHAPEL: 14, BuildingTypes.FOUNTAIN: 7, BuildingTypes.THEATER: 10, BuildingTypes.CASTLE: 64}
const CHEER: Dictionary[StringName, float] = {BuildingTypes.CHAPEL: 0.07, BuildingTypes.FOUNTAIN: 0.05, BuildingTypes.THEATER: 0.06, BuildingTypes.CASTLE: 0.05}
const CHEER_NAMES: Dictionary[StringName, String] = {
	BuildingTypes.CHAPEL: "ได้ยินเสียงระฆังวิหารจากบ้าน",
	BuildingTypes.FOUNTAIN: "มีน้ำพุงามใกล้บ้าน",
	BuildingTypes.THEATER: "มีโรงละครให้ไปพักผ่อนใกล้บ้าน",
	BuildingTypes.CASTLE: "ภูมิใจในปราสาทของนคร",
}
## ต้นไม้หนึ่งช่องที่คั่นอยู่ลดเสียงลงเท่าใด และลดได้มากสุดเท่าใด
const TREE_SOFTENS := 0.2
const MAX_SOFTENED := 0.7
## ต้นไม้ไกลจากบ้านกว่านี้ไม่คั่นเสียงใด: ระยะรบกวนไกลสุดบวกขนาดโรงงาน
const TREES_MATTER := 10
## หลายโรงงานรวมกันไม่เกินนี้
const MAX_LEVEL := 1.4
## ต่ำกว่านี้ไม่รู้สึก
const FELT := 0.08
## ผลต่ออารมณ์เมื่อระดับเป็น 1
const MOOD_EFFECT := -0.18
const SIDES: Dictionary[StringName, Ground] = {
	BuildingTypes.COTTAGE: Ground.HOME, BuildingTypes.TOWN_HALL: Ground.HOME,
	BuildingTypes.WOODCUTTER: Ground.WORK, BuildingTypes.QUARRY: Ground.WORK, BuildingTypes.STOREHOUSE: Ground.WORK,
	BuildingTypes.HUNTER: Ground.WORK, BuildingTypes.FISHERY: Ground.WORK, BuildingTypes.FARM: Ground.FARM, BuildingTypes.ORCHARD: Ground.FARM, BuildingTypes.ARENA: Ground.HOME, BuildingTypes.TRAINING_YARD: Ground.HOME,
	BuildingTypes.BAKERY: Ground.HOME, BuildingTypes.TAVERN: Ground.HOME, BuildingTypes.PASTURE: Ground.FARM, BuildingTypes.WEAVER: Ground.WORK,
	BuildingTypes.MINE: Ground.WORK, BuildingTypes.SMITHY: Ground.WORK, BuildingTypes.SCHOOL: Ground.HOME, BuildingTypes.CHAPEL: Ground.HOME,
	BuildingTypes.FOUNTAIN: Ground.HOME, BuildingTypes.THEATER: Ground.HOME, BuildingTypes.WATCHTOWER: Ground.WORK, BuildingTypes.RAMPART: Ground.WORK, BuildingTypes.CASTLE: Ground.HOME,
	BuildingTypes.KITCHEN: Ground.HOME, BuildingTypes.CARVER: Ground.HOME, BuildingTypes.TAILOR: Ground.HOME, BuildingTypes.ARMORY: Ground.HOME,
	BuildingTypes.HERBALIST: Ground.HOME, BuildingTypes.BELL_HALL: Ground.HOME, BuildingTypes.GUARD_HALL: Ground.HOME, BuildingTypes.INFIRMARY: Ground.HOME, BuildingTypes.POTION_SHOP: Ground.HOME, BuildingTypes.GUILD_HALL: Ground.HOME,
}
## สวนกว้างกว่าลานโรงงาน
const REACH: Dictionary[Ground, int] = {Ground.HOME: 2, Ground.WORK: 1, Ground.FARM: 1}

var _town: Town
## บ้านที่ถูกรบกวน: ระดับรวม และชนิดที่รบกวนมากที่สุด
var _levels: Dictionary[int, float] = {}
var _worst: Dictionary[int, StringName] = {}
## ของสวยงามที่แต่ละบ้านได้
var _cheers: Dictionary[int, Array] = {}
## ผลของของตกแต่งใกล้แต่ละบ้าน
var _beauty: Dictionary[int, float] = {}


func _init(town: Town) -> void:
	_town = town


func refresh() -> void:
	_levels.clear()
	_cheers.clear()
	_worst.clear()
	for house: Building in _town.buildings.values():
		if house.type != BuildingTypes.COTTAGE:
			continue
		for other: Building in _town.buildings.values():
			if other.connected and CHEER.has(other.type) and Neighborhoods.gap_between(other.footprint(), house.footprint()) < CHEER_RANGES[other.type]:
				var liked: Array = _cheers.get_or_add(house.id, [])
				if other.type not in liked:
					liked.append(other.type)
		_listen(house)


## เรียกเมื่อป่าช่องหนึ่งเปลี่ยน คิดใหม่เฉพาะบ้านที่ต้นไม้ช่องนั้นอาจคั่นอยู่
func refresh_near(cell: Vector2i) -> void:
	for house: Building in _town.buildings.values():
		if house.type == BuildingTypes.COTTAGE and house.footprint().grow(TREES_MATTER).has_point(cell):
			_listen(house)


## เสียงรวมที่บ้านหลังนี้ได้ยิน
func _listen(house: Building) -> void:
	_levels.erase(house.id)
	_worst.erase(house.id)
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


## เรียกเมื่อเมืองเปลี่ยน ป่าที่เปลี่ยนไม่มีผลกับของตกแต่ง
func refresh_beauty() -> void:
	_beauty.clear()
	if _town.decor_cells().is_empty():
		return
	for house: Building in _town.buildings.values():
		if house.type != BuildingTypes.COTTAGE:
			continue
		var counts: Dictionary[StringName, int] = {}
		for cell in Town.cells_in(house.footprint().grow(Decor.RANGE)):
			var type := _town.decor_at(cell)
			if type:
				counts[type] = counts.get(type, 0) + 1
		if not counts.is_empty():
			_beauty[house.id] = Decor.beauty(counts)


func beauty_of(home: int) -> float:
	return _beauty.get(home, 0.0)


## ชนิดของของสวยงามที่บ้านนี้ได้
func cheers_of(home: int) -> Array:
	return _cheers.get(home, [])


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


## บ้านกี่หลังที่จะได้ชื่นชมของสวยงามถ้าวางตรงนี้
static func homes_cheered(town: Town, type: StringName, rect: Rect2i) -> int:
	return town.buildings.values().filter(func(house: Building) -> bool:
		return house.type == BuildingTypes.COTTAGE and Neighborhoods.gap_between(rect, house.footprint()) < CHEER_RANGES[type]).size()


## บ้านกี่หลังที่เห็นของตกแต่งในช่องนี้
static func homes_near_decor(town: Town, cell: Vector2i) -> int:
	return town.buildings.values().filter(func(house: Building) -> bool:
		return house.type == BuildingTypes.COTTAGE and house.footprint().grow(Decor.RANGE).has_point(cell)).size()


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
			if SIDES.get(building.type, -1) != side:
				continue
			for cell in Town.cells_in(building.footprint().grow(REACH[side])):
				if town.check_cell(cell) == Town.BuildError.OK:
					found[cell] = side
	for cell in town.decor_cells():
		found[cell] = Ground.DECOR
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
