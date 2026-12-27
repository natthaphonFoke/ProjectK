class_name HomeRules
extends RefCounted
## ตารางกฎว่าบ้านแต่ละหลังในย่านมีหน้าตาแบบไหน ดูจากสิ่งรอบบ้านเท่านั้น จึงไม่ต้องบันทึก
## เพิ่มหรือแก้กฎได้ที่ RULES ที่เดียว ไล่จากบนลงล่าง กฎแรกที่เข้าเงื่อนไขได้ใช้ กฎสุดท้ายไม่มีเงื่อนไข

const HUT := &"hut"
const HOME := &"home"
const TOWN := &"town"
const SHORE := &"shore"
const BELFRY := &"belfry"
const MILL := &"mill"

const NAMES: Dictionary[StringName, String] = {
	HUT: "กระท่อมมุงฟาง", HOME: "บ้านกรอบไม้", TOWN: "เรือนแถว", SHORE: "เรือนริมน้ำ", BELFRY: "บ้านหอระฆัง", MILL: "บ้านกังหัน"}
## บ้านที่ใหญ่ที่สุดมีชื่อของตัวเอง
const COURT_NAME := "หมู่เรือนล้อมลาน"

## สิ่งที่นับได้รอบบ้านหนึ่งหลัง
enum Near {
	WATER,       ## ช่องน้ำที่ติดบ้าน
	ROAD_SIDES,  ## กี่ด้านจากสี่ด้านที่ติดถนนหรือซอยอย่างน้อยครึ่งด้าน
	FIELD_SIDES, ## กี่ด้านที่ติดไร่
	CROWD,       ## ร้อยละของพื้นที่รอบบ้านในระยะ REACH ที่เป็นบ้าน
	TIER,        ## ขั้นที่ยกระดับแล้ว
}
const REACH := 2

## look แบบบ้าน / least ต้องมีอย่างน้อย / most ต้องไม่เกิน / areas ขนาดที่มีแบบนี้ (จำนวนช่อง) / apart ห่างบ้านแบบเดียวกันอย่างน้อยกี่ช่อง
const RULES: Array[Dictionary] = [
	{"look": BELFRY, "least": {Near.ROAD_SIDES: 4}, "areas": [4, 9], "apart": 10},
	{"look": MILL, "least": {Near.FIELD_SIDES: 2}, "most": {Near.CROWD: 30}, "areas": [4, 9], "apart": 8},
	{"look": MILL, "least": {Near.FIELD_SIDES: 1}, "most": {Near.CROWD: 6}, "areas": [4, 9], "apart": 8},
	{"look": SHORE, "least": {Near.WATER: 2}, "areas": [2, 4, 6, 9]},
	{"look": SHORE, "least": {Near.WATER: 1}, "areas": [1]},
	{"look": TOWN, "least": {Near.CROWD: 42}},
	{"look": TOWN, "least": {Near.TIER: 2}},
	{"look": HOME, "least": {Near.CROWD: 10}},
	{"look": HOME, "least": {Near.TIER: 1}},
	{"look": HUT},
]


## แบบของบ้านทุกแปลงในย่าน ทั้งที่สร้างแล้วและที่ยังรอ คีย์คือที่ดินของแปลง
static func looks(town: Town) -> Dictionary[Rect2i, StringName]:
	var found: Dictionary[Rect2i, StringName] = {}
	if town.quarter.plan == null:
		return found
	var lots: Array[Rect2i] = []
	for lot in town.quarter.plan.lots:
		lots.append(lot.rect)
	# บ้านเดิมที่ยังไม่ตรงผังมีหน้าตาของตัวเองไปก่อน
	for building: Building in town.buildings.values():
		if building.in_quarter and building.footprint() not in lots:
			lots.append(building.footprint())
	# หลังใหญ่ได้เป็นของพิเศษก่อน ลำดับไม่ขึ้นกับว่าสร้างหลังไหนก่อน
	lots.sort_custom(func(a: Rect2i, b: Rect2i) -> bool:
		return a.get_area() > b.get_area() if a.get_area() != b.get_area() else a.position < b.position)
	for lot in lots:
		var near := measure(town, lot)
		for rule in RULES:
			if _fits(rule, lot, near, found):
				found[lot] = rule.look
				break
	return found


## ค่าทุกอย่างใน Near ของที่ดินผืนนี้
static func measure(town: Town, lot: Rect2i) -> Dictionary[Near, int]:
	var near: Dictionary[Near, int] = {Near.WATER: 0, Near.ROAD_SIDES: 0, Near.FIELD_SIDES: 0, Near.CROWD: 0, Near.TIER: 0}
	for side in HomePlan.SIDES:
		var edge := _edge(lot, side)
		var ways := 0
		var fields := 0
		for cell in edge:
			ways += int(town.has_road(cell) or town.quarter.plan.lanes.has(cell))
			var other := town.building_at(cell)
			fields += int(other != null and other.type == BuildingTypes.FARM)
			near[Near.WATER] += int(town.world.in_bounds(cell) and town.world.terrain_at(cell) == WorldMap.Terrain.WATER)
		near[Near.ROAD_SIDES] += int(ways * 2 >= edge.size())
		near[Near.FIELD_SIDES] += int(fields > 0)
	var around := 0
	var homes := 0
	for cell in Town.cells_in(lot.grow(REACH)):
		if lot.has_point(cell):
			continue
		around += 1
		var other := town.building_at(cell)
		homes += int((town.quarter.has(cell) and not town.quarter.plan.lanes.has(cell) and not town.quarter.plan.greens.has(cell) and (other == null or other.in_quarter))
			or (other != null and other.type == BuildingTypes.COTTAGE))
	near[Near.CROWD] = homes * 100 / around
	var home := town.building_at(lot.position)
	if home and home.in_quarter:
		near[Near.TIER] = home.tier
	return near


static func _fits(rule: Dictionary, lot: Rect2i, near: Dictionary[Near, int], found: Dictionary[Rect2i, StringName]) -> bool:
	if rule.has("areas") and lot.get_area() not in rule.areas:
		return false
	for what: Near in rule.get("least", {}):
		if near[what] < rule.least[what]:
			return false
	for what: Near in rule.get("most", {}):
		if near[what] > rule.most[what]:
			return false
	if rule.has("apart"):
		for other in found:
			if found[other] == rule.look and Neighborhoods.gap_between(other, lot) < rule.apart:
				return false
	return true


## ช่องที่ติดด้านนอกของที่ดินด้านหนึ่ง
static func _edge(lot: Rect2i, side: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for i in (lot.size.x if side.x == 0 else lot.size.y):
		cells.append(Vector2i(lot.position.x + i, lot.end.y if side.y > 0 else lot.position.y - 1) if side.x == 0
			else Vector2i(lot.end.x if side.x > 0 else lot.position.x - 1, lot.position.y + i))
	return cells


static func name_of(look: StringName, area: int) -> String:
	return COURT_NAME if area >= 16 else NAMES[look]
