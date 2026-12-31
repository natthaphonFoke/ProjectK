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
## ต่อเติมสูงขึ้นแล้วกี่ขั้น (HomeGrowth)
var grown := 0
## ยังเป็นเต็นท์ (Leases)
var tent := false
## บ้านไม้ของหมู่บ้าน ยังไม่เป็นบ้านเมือง (Building.level)
var is_wooden := false
## ไม่มีสวน รั้ว หรือของรอบบ้าน (Town.has_plain_homes)
var is_plain := false
## บิตละช่องของที่ดินที่อยู่เหนือน้ำ ช่องที่ i จากซ้าย j จากหลังบ้านคือบิต j * MOST + i
var stands := 0


static func of(town: Town, lot: HomePlan.Lot) -> HomeSite:
	var site := HomeSite.new()
	site.is_plain = town.has_plain_homes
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
	for j in site.front.y:
		for i in site.front.x:
			var cell := Vector2i((middle + Plot.side_of(heading) * (i - (site.front.x - 1) / 2.0) + Plot.front_of(heading) * (j - (site.front.y - 1) / 2.0)).round())
			if town.is_water(cell):
				site.stands |= 1 << (j * MOST + i)
	return site


## ที่ดินเกินครึ่งอยู่เหนือน้ำ ไม่มีดินให้ทำสวน
func is_afloat() -> bool:
	var wet := 0
	for bit in MOST * MOST:
		wet += (stands >> bit) & 1
	return wet * 2 > front.x * front.y


static func is_cottage(town: Town, cell: Vector2i) -> bool:
	var other := town.building_at(cell)
	return other != null and other.type == BuildingTypes.COTTAGE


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
	return "%s +%d%s%s" % [ground_key(), grown, " tent" if tent else "", " wood" if is_wooden else ""] + (" plain" if is_plain else "")


## ชื่อของที่ตั้งโดยไม่นับการต่อเติม บ้านที่โตขึ้นจึงยังเป็นหลังเดิม
func ground_key() -> String:
	return "%s %s %dx%d %x %x %x %x" % [look, style, front.x, front.y, joined, water, ways, stands]
