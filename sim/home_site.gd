class_name HomeSite
extends RefCounted
## ที่ตั้งของบ้านหนึ่งหลัง: หน้าตา (HomeRules) แนวของละแวก และสิ่งที่ติดแต่ละด้าน ใช้ต่อบ้านเข้ากับหลังข้างๆ

enum Face { FRONT, RIGHT, BACK, LEFT }
## ช่องของแต่ละด้านนับจากซ้ายไปขวาเมื่อมองบ้านจากด้านนอก ที่ดินกว้างสุดเท่านี้ช่อง
const MOST := 4

var look: StringName
var style: StringName
## ที่ดินกว้างและลึกเมื่อมองจากหน้าบ้าน
var front: Vector2i
## บิตละช่อง ด้านละ MOST บิตตามลำดับของ Face
var joined := 0
var water := 0
var ways := 0
var trees := 0


static func of(town: Town, lot: HomePlan.Lot) -> HomeSite:
	var site := HomeSite.new()
	site.front = lot.front()
	var middle := lot.middle()
	var heading := lot.yaw()
	for side: int in Face.values():
		var out := Plot.front_of(heading + side * PI / 2.0)
		var along := Plot.side_of(heading + side * PI / 2.0)
		var wide := site.wide_of(side)
		for i in wide:
			var cell := Vector2i((middle + out * ((site.front.x + site.front.y - wide) / 2.0 + 0.5) + along * (i - (wide - 1) / 2.0)).round())
			var bit := 1 << (side * MOST + i)
			if not town.world.in_bounds(cell):
				continue
			if town.has_road(cell) or (town.quarter.plan and town.quarter.plan.lanes.has(cell)):
				site.ways |= bit
			elif is_home(town, cell):
				site.joined |= bit
			elif town.world.terrain_at(cell) == WorldMap.Terrain.WATER:
				site.water |= bit
			elif town.world.terrain_at(cell) == WorldMap.Terrain.FOREST:
				site.trees |= bit
	return site


static func is_home(town: Town, cell: Vector2i) -> bool:
	var other := town.building_at(cell)
	if other:
		return other.type == BuildingTypes.COTTAGE
	return town.quarter.has(cell) and town.quarter.plan != null and not town.quarter.plan.greens.has(cell) and town.quarter.plan.has_lot(cell)


func wide_of(side: int) -> int:
	return front.x if side % 2 == 0 else front.y


## ด้านนี้ติดสิ่งนั้นเป็นสัดส่วนเท่าใด
func share(bits: int, side: int) -> float:
	var wide := wide_of(side)
	var found := 0
	for i in wide:
		found += (bits >> (side * MOST + i)) & 1
	return found / float(wide)


func is_joined(side: int) -> bool:
	return share(joined, side) >= 0.5


func is_wet(side: int) -> bool:
	return share(water, side) >= 0.5


## สองที่ตั้งที่ชื่อเหมือนกันต่อบ้านแบบเดียวกันได้
func key() -> String:
	return "%s %s %dx%d %x %x %x" % [look, style, front.x, front.y, joined, water, ways]
