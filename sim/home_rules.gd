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
const WHEEL := &"wheel"
const TREE := &"tree"
const MAGE := &"mage"
const INN := &"inn"

const NAMES: Dictionary[StringName, String] = {
	HUT: "กระท่อมมุงฟาง", HOME: "บ้านกรอบไม้", TOWN: "เรือนแถว", SHORE: "เรือนริมน้ำ", BELFRY: "บ้านหอระฆัง", MILL: "บ้านกังหัน",
	WHEEL: "บ้านกังหันน้ำ", TREE: "บ้านบนต้นไม้", MAGE: "กระท่อมจอมเวท", INN: "บ้านพักริมทาง"}
## แนวของละแวก: สีหลังคาและวัสดุของบ้านทั้งกลุ่มมาจากสิ่งแวดล้อม บ้านที่อยู่ใกล้กันจึงเป็นชุดเดียวกัน
const LAKE := &"lake"
const CRAG := &"crag"
const WOODS := &"woods"
const FIELD := &"field"
const STREET := &"street"
const STYLE_NAMES: Dictionary[StringName, String] = {LAKE: "ริมน้ำ", CRAG: "เชิงผา", WOODS: "กลางป่า", FIELD: "ริมทุ่ง", STREET: ""}
## แนวที่หมู่บ้านหนึ่งใช้ทั้งหมู่บ้านได้ (Town.theme) หมู่บ้านของผู้เล่นใช้ STREET ที่เหลือเก็บไว้ให้หมู่บ้านอื่นในอนาคต
const THEMES: Dictionary[StringName, String] = {STREET: "แผ่นไม้หลากสี", FIELD: "ฟางริมทุ่ง", LAKE: "ไม้ยกพื้นริมน้ำ", CRAG: "หินชนวนเชิงผา", WOODS: "หญ้าและไม้กระดานกลางป่า"}
## ดูสิ่งแวดล้อมไกลกี่ช่อง และน้ำหนักของแต่ละอย่างต่อสัดส่วนของพื้นที่
const FAR := 4
const WEIGHTS: Dictionary[StringName, float] = {LAKE: 4.0, CRAG: 4.5, WOODS: 2.3, FIELD: 3.0}
const PLAIN := 0.42
## อยู่ห่างคนอื่นเป็นบ้านทุ่ง
const LONELY := 0.5
## บ้านที่สร้างไว้แล้วแถวนั้นชวนให้เป็นแนวเดียวกัน
const EXAMPLE := 0.07
const MOST_EXAMPLES := 3
## บ้านที่ใหญ่ที่สุดมีชื่อของตัวเอง
const COURT_NAME := "หมู่เรือนล้อมลาน"

## สิ่งที่นับได้รอบบ้านหนึ่งหลัง
enum Near {
	WATER,       ## ช่องน้ำที่ติดบ้าน
	ROAD_SIDES,  ## กี่ด้านจากสี่ด้านที่ติดถนนหรือซอยอย่างน้อยครึ่งด้าน
	FIELD_SIDES, ## กี่ด้านที่ติดไร่
	CROWD,       ## ร้อยละของพื้นที่รอบบ้านในระยะ REACH ที่เป็นบ้าน
	TIER,        ## ขั้นที่ยกระดับแล้ว
	TREES,       ## กี่ด้านที่ติดป่าอย่างน้อยครึ่งด้าน
	CROSSING,    ## สามแยกหรือสี่แยกที่ติดบ้าน
}
const REACH := 2

## look แบบบ้าน / least ต้องมีอย่างน้อย / most ต้องไม่เกิน / areas ขนาดที่มีแบบนี้ (จำนวนช่อง) / apart ห่างบ้านแบบเดียวกันอย่างน้อยกี่ช่อง
const RULES: Array[Dictionary] = [
	{"look": BELFRY, "least": {Near.ROAD_SIDES: 4}, "areas": [4, 9], "apart": 10},
	{"look": MILL, "least": {Near.FIELD_SIDES: 2}, "most": {Near.CROWD: 30}, "areas": [4, 9], "apart": 8},
	{"look": MILL, "least": {Near.FIELD_SIDES: 1}, "most": {Near.CROWD: 6}, "areas": [4, 9], "apart": 8},
	{"look": INN, "least": {Near.CROSSING: 1}, "areas": [4, 6, 9], "apart": 12},
	{"look": MAGE, "least": {Near.TREES: 1}, "most": {Near.CROWD: 0, Near.TREES: 2, Near.WATER: 0}, "areas": [1, 2, 4], "apart": 14},
	{"look": WHEEL, "least": {Near.WATER: 1}, "areas": [2, 4, 6], "apart": 9},
	{"look": TREE, "least": {Near.TREES: 3}, "areas": [1, 2, 4], "apart": 4},
	{"look": SHORE, "least": {Near.WATER: 2}, "areas": [2, 4, 6, 9]},
	{"look": SHORE, "least": {Near.WATER: 1}, "areas": [1]},
	{"look": TOWN, "least": {Near.CROWD: 42}},
	{"look": TOWN, "least": {Near.TIER: 2}},
	{"look": HOME, "least": {Near.CROWD: 10}},
	{"look": HOME, "least": {Near.TIER: 1}},
	{"look": HUT},
]


## ที่ตั้งของบ้านทุกแปลงในย่าน ทั้งที่สร้างแล้วและที่ยังรอ คีย์คือที่ดินของแปลง
static func sites(town: Town) -> Dictionary[Rect2i, HomeSite]:
	var found: Dictionary[Rect2i, HomeSite] = {}
	if town.quarter.plan == null:
		return found
	var lots: Array[HomePlan.Lot] = town.quarter.plan.lots.duplicate()
	var planned: Dictionary[Rect2i, bool] = {}
	for lot in lots:
		planned[lot.key()] = true
	# บ้านเดิมที่ยังไม่ตรงผังมีหน้าตาของตัวเองไปก่อน
	for building: Building in town.buildings.values():
		if building.in_quarter:
			var lot := HomePlan.Lot.of(building)
			if not planned.has(lot.key()):
				lots.append(lot)
	# หลังใหญ่ได้เป็นของพิเศษก่อน ลำดับไม่ขึ้นกับว่าสร้างหลังไหนก่อน
	lots.sort_custom(func(a: HomePlan.Lot, b: HomePlan.Lot) -> bool:
		return a.area() > b.area() if a.area() != b.area() else a.rect.position < b.rect.position)
	var frames: Dictionary[Rect2i, StringName] = {}
	for lot in lots:
		var near := measure(town, lot)
		for rule in RULES:
			if _fits(rule, lot, near, frames):
				var site := HomeSite.of(town, lot)
				site.look = rule.look
				var home := town.building_at(lot.core())
				site.style = town.theme if town.theme else home.style if home and home.in_quarter and home.style else style_of(town, lot)
				site.is_wooden = town.home_level() < BuildingLevels.LAST
				if home and home.in_quarter and lot.is_same(home):
					site.grown = mini(home.grown, HomeGrowth.LIMITS.get(site.look, 0))
					site.tent = home.is_tent
				if home and home.in_quarter and not home.is_tent:
					site.is_wooden = home.level < BuildingLevels.LAST
				found[lot.key()] = site
				frames[lot.rect] = rule.look
				break
	return found


## แนวที่เข้ากับสิ่งแวดล้อมของที่ดินผืนนี้
static func style_of(town: Town, lot: HomePlan.Lot) -> StringName:
	var score: Dictionary[StringName, float] = {STREET: PLAIN, LAKE: 0.0, CRAG: 0.0, WOODS: 0.0, FIELD: 0.0}
	var around := Town.cells_in(lot.rect.grow(FAR))
	var is_alone := true
	var examples: Dictionary[Building, bool] = {}
	for cell in around:
		if not town.world.in_bounds(cell):
			continue
		var kind: StringName = {WorldMap.Terrain.WATER: LAKE, WorldMap.Terrain.ROCK: CRAG, WorldMap.Terrain.FOREST: WOODS}.get(town.world.terrain_at(cell), &"")
		var other := town.building_at(cell)
		if other and other.type == BuildingTypes.FARM:
			kind = FIELD
		if kind:
			score[kind] += WEIGHTS[kind] / around.size()
		if lot.rect.has_point(cell):
			continue
		is_alone = is_alone and not town.quarter.has(cell) and (other == null or other.type != BuildingTypes.COTTAGE)
		if other and other.in_quarter and other.style and examples.size() < MOST_EXAMPLES and not examples.has(other):
			examples[other] = true
			score[other.style] += EXAMPLE
	if is_alone:
		score[FIELD] += LONELY
	var best := STREET
	for style in score:
		if score[style] > score[best]:
			best = style
	return best


## ค่าทุกอย่างใน Near ของที่ดินผืนนี้
static func measure(town: Town, lot: HomePlan.Lot) -> Dictionary[Near, int]:
	var near: Dictionary[Near, int] = {Near.WATER: 0, Near.ROAD_SIDES: 0, Near.FIELD_SIDES: 0, Near.CROWD: 0, Near.TIER: 0, Near.TREES: 0, Near.CROSSING: 0}
	for edge: Array[Vector2i] in lot.edges():
		var ways := 0
		var fields := 0
		var trees := 0
		for cell in edge:
			ways += int(town.has_road(cell) or town.quarter.plan.lanes.has(cell))
			var other := town.building_at(cell)
			fields += int(other != null and other.type == BuildingTypes.FARM)
			near[Near.WATER] += int(town.world.in_bounds(cell) and town.world.terrain_at(cell) == WorldMap.Terrain.WATER)
			trees += int(town.world.in_bounds(cell) and town.world.terrain_at(cell) == WorldMap.Terrain.FOREST)
		near[Near.TREES] += int(trees * 2 >= edge.size())
		near[Near.ROAD_SIDES] += int(ways * 2 >= edge.size())
		near[Near.FIELD_SIDES] += int(fields > 0)
	var around := 0
	var homes := 0
	var own: Dictionary[Vector2i, bool] = {}
	for cell in lot.cells():
		own[cell] = true
	for cell in Town.cells_in(lot.rect.grow(1)):
		near[Near.CROSSING] += int(is_crossing(town, cell))
	for cell in Town.cells_in(lot.rect.grow(REACH)):
		if own.has(cell):
			continue
		around += 1
		var other := town.building_at(cell)
		homes += int((town.quarter.has(cell) and not town.quarter.plan.lanes.has(cell) and not town.quarter.plan.greens.has(cell) and (other == null or other.in_quarter))
			or (other != null and other.type == BuildingTypes.COTTAGE))
	near[Near.CROWD] = homes * 100 / around
	var home := town.building_at(lot.core())
	if home and home.in_quarter:
		near[Near.TIER] = home.tier
	return near


## ถนนแยกออกอย่างน้อยสามทาง ไม่นับถนนกว้างและลาน
static func is_crossing(town: Town, cell: Vector2i) -> bool:
	if not town.has_road(cell) or Town.NEIGHBORS.filter(func(step: Vector2i) -> bool: return town.has_road(cell + step)).size() < 3:
		return false
	for corner: Vector2i in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i.ZERO]:
		if Town.cells_in(Rect2i(cell + corner, Vector2i(2, 2))).all(town.has_road):
			return false
	return true


static func _fits(rule: Dictionary, lot: HomePlan.Lot, near: Dictionary[Near, int], found: Dictionary[Rect2i, StringName]) -> bool:
	if rule.has("areas") and lot.area() not in rule.areas:
		return false
	for what: Near in rule.get("least", {}):
		if near[what] < rule.least[what]:
			return false
	for what: Near in rule.get("most", {}):
		if near[what] > rule.most[what]:
			return false
	if rule.has("apart"):
		for other in found:
			if found[other] == rule.look and Neighborhoods.gap_between(other, lot.rect) < rule.apart:
				return false
	return true


## is_wooden คือบ้านไม้ของหมู่บ้าน is_themed คือทั้งหมู่บ้านแนวเดียวกัน จึงไม่ต้องบอกละแวก
static func name_of(look: StringName, area: int, style := STREET, is_wooden := false, is_themed := false) -> String:
	if is_wooden and look != TREE:
		return "กระท่อมไม้" if area < 2 else "บ้านไม้" if area < 6 else "บ้านไม้หลังใหญ่"
	if is_themed:
		return COURT_NAME if area >= 16 else "กระท่อมหลังคาไม้" if look == HUT and style != FIELD else NAMES[look]
	var name := COURT_NAME if area >= 16 else NAMES[look]
	return name + STYLE_NAMES[style] if look in [HOME, TOWN] or area >= 16 else name
