class_name BuildingLevels
extends RefCounted
## เลเวลของอาคาร 1 ค่าย (ผ้าใบ) 2 หมู่บ้าน (ไม้) 3 เมือง (หินปูน) ไม่มีอาคารไหนเลเวลเกินเมือง (Town.level)
## ราคาและแรงงานใน BuildingTypes เป็นของเลเวล 3

const CAMP := 1
const VILLAGE := 2
const LAST := 3
const NAMES: Array[String] = ["", "ค่าย", "หมู่บ้าน", "เมือง"]

## สร้างได้ตั้งแต่ยังเป็นค่าย
const IN_CAMP: Array[StringName] = [BuildingTypes.STOREHOUSE, BuildingTypes.WOODCUTTER, BuildingTypes.QUARRY, BuildingTypes.HUNTER, BuildingTypes.FISHERY,
	BuildingTypes.FARM, BuildingTypes.KITCHEN, BuildingTypes.TAVERN, BuildingTypes.HERBALIST, BuildingTypes.INFIRMARY]
const DECOR_IN_CAMP: Array[StringName] = [Decor.WELL, Decor.SEAT, Decor.CAMPFIRE, Decor.FIREWOOD, Decor.CRATES, Decor.BARRELS, Decor.LAUNDRY,
	Decor.LAMP, Decor.FLOWERS, Decor.TREE, Decor.SIGNPOST, Decor.FENCE_WOOD]
## ทางแบบไหนวางได้ตั้งแต่เลเวลเมืองเท่าไร ที่ไม่มีในนี้วางได้เลย
const WAYS: Dictionary[Streets.Way, int] = {Streets.Way.STEPS: VILLAGE, Streets.Way.GRAVEL: VILLAGE, Streets.Way.COBBLE: LAST, Streets.Way.BRICK: LAST}

const CAMP_COSTS: Dictionary[StringName, Dictionary] = {
	BuildingTypes.TOWN_HALL: {},
	BuildingTypes.STOREHOUSE: {Goods.Kind.WOOD: 10},
	BuildingTypes.WOODCUTTER: {Goods.Kind.WOOD: 6},
	BuildingTypes.QUARRY: {Goods.Kind.WOOD: 8},
	BuildingTypes.HUNTER: {Goods.Kind.WOOD: 6},
	BuildingTypes.FISHERY: {Goods.Kind.WOOD: 8},
	BuildingTypes.FARM: {Goods.Kind.WOOD: 8},
	BuildingTypes.KITCHEN: {Goods.Kind.WOOD: 8, Goods.Kind.STONE: 4},
	BuildingTypes.TAVERN: {Goods.Kind.WOOD: 12, Goods.Kind.STONE: 4},
	BuildingTypes.HERBALIST: {Goods.Kind.WOOD: 10},
	BuildingTypes.INFIRMARY: {Goods.Kind.WOOD: 12},
	# กำแพงไม้ สร้างได้ตั้งแต่เป็นหมู่บ้าน (first_build)
	BuildingTypes.RAMPART: {Goods.Kind.WOOD: 45},
}
## เลเวล 2 ที่ไม่ได้คิดจากส่วนของราคาเต็ม
const VILLAGE_COSTS: Dictionary[StringName, Dictionary] = {BuildingTypes.RAMPART: {Goods.Kind.WOOD: 55, Goods.Kind.STONE: 40}}
## ศาลากลางมีมาตั้งแต่ต้นจึงไม่มีราคาสร้าง มีแต่ค่าเปลี่ยนเป็นเลเวลนั้น
const HALL_RAISES: Dictionary[int, Dictionary] = {VILLAGE: {Goods.Kind.WOOD: 50, Goods.Kind.STONE: 10}, LAST: {Goods.Kind.WOOD: 60, Goods.Kind.STONE: 60}}
const HALL_LABOR: Dictionary[int, float] = {VILLAGE: 180.0, LAST: 320.0}
## ส่วนของราคาเต็ม แรงงาน ความจุ และของที่ทำได้ ตามเลเวล ช่องแรกไม่ใช้
const COST_SHARE := 0.7
const LABOR: Array[float] = [0.0, 0.3, 0.65, 1.0]
const STORAGE: Array[float] = [0.0, 0.6, 0.8, 1.0]
const OUTPUT: Array[float] = [0.0, 0.85, 0.92, 1.0]


## เลเวลแรกที่อาคารชนิดนี้มี
static func first(type: StringName) -> int:
	return CAMP if type == BuildingTypes.TOWN_HALL or type in IN_CAMP else LAST if BuildingTypes.ERAS.get(type, 0) > 0 else VILLAGE


static func cost(type: StringName, level: int) -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	if level == CAMP:
		found.assign(CAMP_COSTS[type])
		return found
	if level == VILLAGE and VILLAGE_COSTS.has(type):
		found.assign(VILLAGE_COSTS[type])
		return found
	found = BuildingTypes.cost_of(type)
	if level == VILLAGE:
		for kind in found:
			found[kind] = ceili(found[kind] * COST_SHARE)
	return found


## ส่วนต่างที่ต้องจ่ายเพื่อขึ้นเป็นเลเวล to
static func raise_cost(type: StringName, from: int, to: int) -> Dictionary[int, int]:
	var found: Dictionary[int, int] = {}
	if type == BuildingTypes.TOWN_HALL:
		found.assign(HALL_RAISES[to])
		return found
	var had := cost(type, from)
	var full := cost(type, to)
	for kind in full:
		if full[kind] > had.get(kind, 0):
			found[kind] = full[kind] - had.get(kind, 0)
	return found


static func labor(type: StringName, level: int) -> float:
	return BuildingTypes.LABOR.get(type, 1.0) * LABOR[level]


static func raise_labor(type: StringName, from: int, to: int) -> float:
	return HALL_LABOR[to] if type == BuildingTypes.TOWN_HALL else labor(type, to) - labor(type, from)
