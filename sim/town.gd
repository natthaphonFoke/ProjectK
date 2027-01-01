class_name Town
extends RefCounted
## ถนนและอาคารทั้งหมดบนแผนที่

signal changed
## รื้อทางกับแปลงบ้านแล้ว ส่งก่อน changed ให้ภาพเล่นตอนหายไป ทางแต่ละช่องมากับผิวทาง
signal taken_away(roads: Dictionary[Vector2i, int], plots: Array[Building])
## แปลงนี้กำลังจะย้าย ยังอยู่ที่เดิม
signal lifted(plot: Building)
signal decor_removed(type: StringName)

enum BuildError { OK, OUT_OF_BOUNDS, BAD_TERRAIN, OCCUPIED, CANT_AFFORD, TOO_EARLY, ONLY_ONE, NOT_CLOSE, NO_COINS, NO_SHORE, TOO_STEEP, IN_FOG, NO_ROOM }
enum UpgradeError { OK, NOT_HOME, ALREADY_FINE, NO_TAVERN, CANT_AFFORD, TOO_EARLY }
enum ImproveError {OK, NOT_A_WORKPLACE, FINISHED, NO_ROOM, BUSY, CANT_AFFORD, NO_COINS}

const NOWHERE := Vector2i(-1, -1)
## ช่องที่กลางช่องห่างกำแพงของอาคารที่วางอิสระไม่เกินนี้คือช่องติดอาคาร
const NEXT_TO := 1.1
## ปลายทางที่ลากดูดเข้าหาทางเดิมในระยะนี้ และทางหลบช่องที่วางไม่ได้เมื่อล้ำไม่เกิน SQUEEZE ให้พ้นขอบ CLEAR
const JOIN := 0.42
const SQUEEZE := 0.35
const CLEAR := 0.12
## ทางเดิมที่ห่างเส้นใหม่ไม่เกินกี่ส่วนของความกว้างถือว่าถูกแทน
const REPLACED := 0.22
## เส้นที่ต้องเว้นช่วง ท่อนสั้นกว่านี้ไม่วาง
const SHORTEST_PART := 0.6
## สองเส้นไปทางเดียวกันเมื่อทำมุมกันไม่เกินราว 50 องศา
const ALONGSIDE := 0.64
const PLAZA_WIDTH := 3.0
const NEIGHBORS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]

## func(cell) -> bool ว่างคือไม่มีหมอก
var hidden_at: Callable
var world: WorldMap
var stock := Stockpile.new(BuildingTypes.STORAGE[BuildingTypes.TOWN_HALL])
var buildings: Dictionary[int, Building] = {}
## ยุคของเมือง (Eras.Era) เป็นตัวกำหนดว่าสร้างอะไรได้
var era := 0
## อาคารที่เปิดก่อนยุคของมัน (Unlocks)
var opened: Dictionary[StringName, bool] = {}
## เกมใหม่เริ่มที่ค่ายก่อนเป็นหมู่บ้าน และอาคารมีเลเวลตามเมือง (BuildingLevels) เซฟเก่าไม่มีทั้งสองอย่าง
var is_camp := false
var has_levels := false
## บ้านที่สร้างตอนยังเป็นหมู่บ้านเป็นบ้านไม้ (Building.level) เปลี่ยนเป็นบ้านเมืองเมื่อยกระดับหรือต่อเติมหลังเป็นเมือง เปิดใน go_live
var builds_wooden := false
## แนวบ้านแนวเดียวทั้งหมู่บ้าน ว่างคือแยกตามละแวก (HomeRules.style_of) หมู่บ้านอื่นเลือกแนวอื่นได้ เปิดใน go_live
var theme := &""
## ที่ดินของบ้านมีแค่ตัวบ้าน ไม่มีสวน ต้นไม้ รั้ว ของวาง หรือลานที่ขึ้นเองระหว่างบ้าน เหลือแค่กองไฟที่ใช้กินข้าว เปิดใน go_live
var has_plain_homes := false
## ทุกอย่างวางตรงตามช่อง ทางเดินไม่โค้ง และย่านบ้านไม่มีแปลงเอียง เปิดในเกมจริง
var keeps_to_grid := false
## เกมจัดของวางเอง: กองไฟ บ่อข้างศาลากลาง โคมริมทาง ของบนลาน ของรอบอาคาร ในเกมจริงปิดไว้ ผู้เล่นวางเองทั้งหมด
## ปิดแล้วกองไฟของเพื่อนบ้านคือกองไฟที่ผู้เล่นวาง และของตกแต่งที่เคยวางเยื้องกลับเข้ากลางช่อง
var arranges_itself := true:
	set(on):
		if on == arranges_itself:
			return
		arranges_itself = on
		if not on:
			for cell in _decor:
				_decor[cell] = _decor[cell].slice(0, 2)
		_after_change()
## ทางขึ้นหน้าผาเป็นทางลาดแทนบันได ขึ้นได้ทุกแนวรวมมุมผา พื้นใต้ทางปรับให้เรียบ (Relief)
var has_ramps := false
## ล่าสัตว์ ตกปลา เก็บของป่าได้โดยไม่ต้องมีอาคาร เปิดใน Main
var forages := false
## มีโรงเรียนที่ใช้งานได้ ทุกคนจึงเก่งขึ้นเร็ว
var has_school := false
## ลานกองไฟของกลุ่มเพื่อนบ้าน
var yards: Array[Yard] = []
## ย่านบ้านที่ผู้เล่นระบายไว้
var _looks: Dictionary[Rect2i, HomeSite] = {}
var _looks_due := true
## แบบของถนนแต่ละช่องและของที่ตั้งบนลาน (Streets) คิดใหม่เมื่อเมืองเปลี่ยน
var _street_kinds: Dictionary[Vector2i, Streets.Kind] = {}
var _street_things: Dictionary[Vector2i, Array] = {}
var _streets_due := true
var _road_shape: RoadShape
var _courts: Courts
var quarter: Quarter
var _roads: Dictionary[Vector2i, bool] = {}
## ผิวทางที่เลือกไว้ (Streets.Way) ถนนจากเซฟเก่าไม่มีชื่ออยู่ในนี้
var _ways: Dictionary[Vector2i, int] = {}
## ทางที่วางทับต้นไม้หรือหินไว้ (SimpleTown) ช่องและผิวทาง เป็นทางจริงเมื่อมีคนมาตัดออก
var _waiting: Dictionary[Vector2i, int] = {}
## ทางที่ผู้เล่นลากเอง เส้นหลังทับเส้นก่อน ช่องที่เส้นผ่านอยู่ใน _roads ด้วย
var lines: Array[RoadLine] = []
## รอยเท้าที่คนเดินซ้ำจนเป็นทางเอง
var trails := Trails.new()
## พืชที่แต่ละไร่ปลูกในฤดูนี้
var crops := Crops.new()
## ลำธารเล็กบนแผนที่
var brooks := Brooks.new()
## ที่ดินก่อนผู้เล่นปรับ
var land_log := LandLog.new()
## ช่องของทางที่ลากเองซึ่งกว้างพอเป็นลาน และช่องของทางที่แคบกว่านั้น
var _drawn: Dictionary[Vector2i, bool] = {}
var _building_at: Dictionary[Vector2i, int] = {}
## ช่องรับและจ่ายของแต่ละชนิด จำไว้จนกว่าเมืองจะเปลี่ยน
var _drop_cells: Dictionary[int, Array] = {}
## ของตกแต่งแต่ละช่อง: ชนิด (Decor) และทิศที่หัน
## [ชนิด, ทิศ] ที่วางอิสระมี [จุด, มุม] ต่อท้าย
var _decor: Dictionary[Vector2i, Array] = {}
## เพิ่มขึ้นทุกครั้งที่เมืองเปลี่ยน ใช้ดูว่าต้องคิดใหม่ไหม ไม่บันทึก
var version := 0
## กองไฟเดียวต่อบริเวณ คนมากก็ยืนล้อมวงนอก เปิดในเกมจริง กองเดิมที่ใกล้กันรวมเป็นกองเดียว
var big_yards := false:
	set(on):
		if on and not big_yards:
			big_yards = true
			_after_change()
		big_yards = on
## คลังจุมากขึ้น และคนเริ่มหาไม้กับหินใหม่เร็วขึ้น เปิดในเกมจริง
var is_roomy := false:
	set(on):
		if on == is_roomy:
			return
		is_roomy = on
		_refresh_capacity()
		if on:
			stock.keep_topped_up([Goods.Kind.WOOD, Goods.Kind.STONE] as Array[Goods.Kind])
## ช่วงตรงยาวตั้งแต่เท่านี้อ่อนตัวเล็กน้อย (natural_line)
const LONG_PART := 5.0
## วางอาคารทับป่าได้ ชาวบ้านมาโค่นก่อนแล้วจึงสร้าง (Clearing) เปิดในเกมจริง
var builds_on_trees := false
## ผู้เล่นวางอาคารทับหินและทางเดินได้ด้วย ชาวบ้านมาขุดและรื้อก่อน
var clears_ground := false
## เมืองที่มีแค่บ้านกับทาง (SimpleTown): ไม่ใช้ของ บ้านอยู่กับที่ ทุกหลังอยู่ได้โดยไม่ต้องติดทาง และต้นไม้กับหินหายทันทีเมื่อวางทับ
var is_simple := false:
	set(on):
		if on == is_simple:
			return
		is_simple = on
		stock.is_endless = on
		quarter.is_fixed = on
		_after_change()
## เงิน ของ และเวลาสร้างของแปลง null คือวางแล้วเสร็จทันทีและฟรี (SimpleTown.has_works)
var works: PlotWorks:
	set(on):
		works = on
		_refresh_capacity()
## กำลังเก็บต้นไม้กับหินหลายช่องพร้อมกัน เมืองคิดใหม่ครั้งเดียวตอนจบ
var is_clearing := false
## ช่องของไซต์ที่ยังมีต้นไม้ค้าง เดินเข้าไปโค่นได้จนกว่าจะโล่ง
var _wooded: Dictionary[Vector2i, bool] = {}
var _next_id := 1
var _sites: Array[Building] = []
## กำแพงหน้าเมือง มีได้แนวเดียว null ถ้าไม่มี
var _rampart: Building


func _init(world_map: WorldMap) -> void:
	world = world_map
	quarter = Quarter.new(self)
	# แผนที่ที่โหลดมามีลำธารในไฟล์แล้ว
	if not world.is_loaded:
		brooks.find(world)


## หน้าตาของบ้านทุกแปลงในย่านตามสิ่งรอบบ้าน (HomeRules) คิดใหม่เมื่อเมืองหรือผังเปลี่ยน
func home_sites() -> Dictionary[Rect2i, HomeSite]:
	if _looks_due:
		_looks = HomeRules.sites(self)
		_looks_due = false
	return _looks


## null คือไม่ใช่บ้านในย่าน
func site_of(home: Building) -> HomeSite:
	return home_sites().get(HomePlan.Lot.of(home).key()) if home.in_quarter else null


func look_of(home: Building) -> StringName:
	var site := site_of(home)
	return site.look if site else &""


## ชื่อที่ใช้เรียกอาคารหลังนี้ บ้านในย่านเรียกตามแบบของบ้าน
func name_of(building: Building) -> String:
	if building.is_tent:
		return "เต็นท์บนที่เช่า"
	var site := site_of(building)
	return HomeRules.name_of(site.look, building.area(), site.style, site.is_wooden, theme != &"") if site else BuildingTypes.name_of(building.type)


func street_kinds() -> Dictionary[Vector2i, Streets.Kind]:
	_find_streets()
	return _street_kinds


## น้ำพุ แผงขายของ ม้านั่ง และต้นไม้บนลาน แต่ละช่องคือ [Streets.Thing, ทิศ]
func street_things() -> Dictionary[Vector2i, Array]:
	_find_streets()
	return _street_things


## แนวถนนที่เกลี่ยให้โค้งแล้ว ใช้วาดพื้นและให้คนเดินตาม
func road_shape() -> RoadShape:
	_find_streets()
	return _road_shape


## สะพาน ท่าเรือ และขอบน้ำเป็นชิ้นตรงกลางช่อง ถนนตรงนั้นจึงไม่ขยับ
func bend_roads(cells: Array[Vector2i]) -> RoadShape:
	var fixed: Dictionary[Vector2i, bool] = {}
	for cell in cells:
		if is_water(cell) or not world.is_plain(cell) or _street_kinds.get(cell, Streets.Kind.STREET) == Streets.Kind.QUAY:
			fixed[cell] = true
	return RoadShape.new(cells, fixed, lines, not keeps_to_grid)


func _find_streets() -> void:
	if _streets_due:
		_streets_due = false
		_street_kinds = Streets.kinds(self)
		_street_things.clear()
		if arranges_itself:
			_street_things = Streets.things(self, _street_kinds)
		_road_shape = bend_roads(road_cells())


## ลานที่บ้านล้อม ทุ่งเลี้ยงสัตว์ และของที่พาดข้ามซอย
func courts() -> Courts:
	if _courts == null:
		_courts = Courts.find(self)
	return _courts


## ป่าใกล้บ้านเปลี่ยน ลานอาจเปิดหรือปิด
func forget_courts() -> void:
	_courts = null
	# ผังบ้านเปลี่ยนพร้อมกัน หน้าตาบ้านจึงต้องคิดใหม่ด้วย ไม่งั้นแปลงใหม่ไม่มีข้อมูล
	_looks_due = true


## ช่องที่มีม้านั่ง ทั้งที่ผู้เล่นวางและที่ขึ้นเองบนลาน
func seats() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	found.assign(_decor.keys().filter(is_bench) + street_things().keys().filter(is_bench) + courts().seat_cells())
	return found


func is_bench(cell: Vector2i) -> bool:
	return decor_at(cell) == Decor.SEAT or street_things().get(cell, [-1])[0] == Streets.Thing.BENCH or courts().court_of_seat(cell) != null


func bench_yaw(cell: Vector2i) -> float:
	var court := courts().court_of_seat(cell)
	return decor_yaw(cell) if _decor.has(cell) else court.seats[cell].z if court else street_things()[cell][1] * PI / 2.0


## จุดที่นั่งจริง ที่นั่งในลานอยู่ชิดจุดเด่น ไม่ใช่กลางช่อง
func bench_spot(cell: Vector2i) -> Vector2:
	var court := courts().court_of_seat(cell)
	return Vector2(court.seats[cell].x, court.seats[cell].y) if court else Vector2(cell)


## น้ำที่ยังไม่มีอะไรอยู่ข้างบน
func is_open_water(cell: Vector2i) -> bool:
	return is_water(cell) and not _roads.has(cell) and not _building_at.has(cell) and not quarter.is_deck(cell)


## เดินข้ามน้ำหรือหน้าผาช่องนี้ได้ เพราะมีสะพาน ท่าเรือ บันได หรือซอยไม้ของย่านริมน้ำ
func is_crossed(cell: Vector2i) -> bool:
	return _roads.has(cell) or quarter.is_deck(cell)


func is_water(cell: Vector2i) -> bool:
	return world.in_bounds(cell) and world.terrain_at(cell) == WorldMap.Terrain.WATER


func has_road(cell: Vector2i) -> bool:
	return _roads.has(cell)


func road_cells() -> Array[Vector2i]:
	return _roads.keys()


## ช่องนี้เป็นของทางที่ลากเอง ภาพวาดตามเส้น ไม่ใช่ตามช่อง
func is_drawn(cell: Vector2i) -> bool:
	return _drawn.has(cell)


## กว้างพอเป็นลานได้: ถนนแบบช่อง หรือทางที่ลากกว้างสามช่องขึ้นไป
func is_broad(cell: Vector2i) -> bool:
	return _drawn.get(cell, true)


## คืน null ถ้าไม่มีอาคารในช่องนั้น
func building_at(cell: Vector2i) -> Building:
	return buildings.get(_building_at.get(cell, 0))


## ช่องที่คนนั่งหรือยืนล้อมกอง ห้ามมีของวางขวาง
func is_by_fire(yard: Yard, cell: Vector2i) -> bool:
	return Neighborhoods._spacing(yard.cell, cell) <= (2 if big_yards else 1)


## ลานที่บ้านหลังนี้ใช้ร่วมกับเพื่อนบ้าน คืน null ถ้าไม่มี
func yard_of(home: int) -> Yard:
	for yard in yards:
		if home in yard.homes:
			return yard
	return null


## ช่องรอบศาลากลาง
func hall_cells() -> Array[Vector2i]:
	for building: Building in buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			return adjacent_cells(building)
	return []


func is_yard(cell: Vector2i) -> bool:
	return yards.any(func(yard: Yard) -> bool: return yard.cell == cell)


## ทุกช่องที่ไม่ใช่พื้นเดิม: ถนน อาคาร ของตกแต่ง และกองไฟ
func used_cells() -> Array[Vector2i]:
	var cells: Array[Vector2i] = _roads.keys()
	cells.append_array(_building_at.keys())
	cells.append_array(_decor.keys())
	cells.append_array(quarter.decks())
	for yard in yards:
		cells.append(yard.cell)
	cells.append_array(courts().in_the_way())
	return cells


func decor_cells() -> Array[Vector2i]:
	return _decor.keys()


## ชนิดของตกแต่งในช่องนั้น ว่างถ้าไม่มี
func decor_at(cell: Vector2i) -> StringName:
	return _decor[cell][0] if _decor.has(cell) else &""


func decor_facing(cell: Vector2i) -> int:
	return _decor[cell][1]


## จุดที่ของตั้งอยู่จริง ไม่จำเป็นต้องกลางช่อง
func decor_spot(cell: Vector2i) -> Vector2:
	return _decor[cell][2] if _decor[cell].size() > 2 else Vector2(cell)


func decor_yaw(cell: Vector2i) -> float:
	return _decor[cell][3] if _decor[cell].size() > 2 else decor_facing(cell) * PI / 2.0


## ซากโบราณที่มีอยู่ก่อนตั้งเมือง ช่องต้องเป็นทุ่งหญ้า
func raise_ruin(cell: Vector2i) -> void:
	_decor[cell] = [Decor.RUIN, absi(hash(cell)) % 4]
	_after_change()


func ruins() -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in _decor:
		if _decor[cell][0] == Decor.RUIN:
			found.append(cell)
	return found


func check_decor(type: StringName, cell: Vector2i) -> BuildError:
	if type == Decor.RUIN:
		return BuildError.BAD_TERRAIN
	if not is_known(type):
		return BuildError.TOO_EARLY
	var error := check_spot(cell)
	if error != BuildError.OK:
		return error
	# ที่ล้อมกองไฟต้องว่างไว้ให้คนนั่ง กองที่ผู้เล่นวางเอง ผู้เล่นเลือกเองว่าจะวางอะไรข้างๆ
	if arranges_itself and yards.any(func(yard: Yard) -> bool: return yard.cell == cell or cell in yard.seats()):
		return BuildError.OCCUPIED
	if building_at(cell) and quarter.makes_room and not room_for_decor(type, cell).is_ok:
		return BuildError.NO_ROOM
	return BuildError.OK if stock.missing(Decor.cost_of(type)).is_empty() else BuildError.CANT_AFFORD


## บ้านที่ต้องขยับถ้าวางของตกแต่งตรงนี้
func room_for_decor(type: StringName, cell: Vector2i) -> HomeShift:
	return quarter.find_room(type, [cell] as Array[Vector2i], [] as Array[Vector2i])


## บ้านที่ต้องขยับถ้าวางอาคารหลังนี้ null คือไม่เกี่ยวกับย่านบ้าน
func room_for_building(plan: Building) -> HomeShift:
	if not quarter.makes_room or not plan.cells().any(quarter.has):
		return null
	var lot := HomePlan.Lot.of(plan)
	var front: Array[Vector2i] = []
	front.assign(lot.edges()[0 if lot.is_free else plan.facing])
	return quarter.find_room(plan.type, plan.cells(), front)


## บ้านที่อยู่นอกช่องของย่านขยับไม่ได้ จึงวางทับไม่ได้
func _can_move_homes(plan: Building) -> bool:
	var shift := room_for_building(plan)
	return shift != null and shift.is_ok


## ทิศที่จะหันถ้าวางตรงนี้
func planned_facing(cell: Vector2i, turned := -1) -> int:
	return _facing_of(Rect2i(cell, Vector2i.ONE), turned)


## วางตรงไหนในช่องและหันทางไหนก็ได้
func place_decor_free(type: StringName, spot: Vector2, heading: float) -> bool:
	var cell := Vector2i(spot.round())
	var facing := posmod(roundi(heading / (PI / 2.0)), 4)
	return place_decor(type, cell, facing, [spot, heading])


## exact คือจุดและมุมที่แน่นอน ว่างคือกลางช่อง
func place_decor(type: StringName, cell: Vector2i, turned := -1, exact := []) -> bool:
	quarter.forget_room()
	if check_decor(type, cell) != BuildError.OK:
		return false
	stock.spend(Decor.cost_of(type))
	var made_way := false
	if quarter.makes_room and quarter.has(cell):
		quarter.make_room(room_for_decor(type, cell))
	else:
		made_way = quarter.lift([cell])
	_decor[cell] = [type, planned_facing(cell, turned)] + exact
	# ช่องว่างน้อยลงหนึ่งช่องและไม่ใช่ที่กองไฟเดิม ลานจึงไม่เปลี่ยน นอกจากบ้านต้องหลีกทาง
	_after_change(made_way or quarter.has(cell) or type == Decor.CAMPFIRE)
	return true


func rampart() -> Building:
	return _rampart


## ใต้ซุ้มประตูกำแพง วางได้แต่ถนน
func is_gateway(cell: Vector2i) -> bool:
	return _rampart != null and cell in _rampart.passage


## ลานในเวทีประลองที่สร้างเสร็จแล้ว เดินเข้าได้ แต่ยังเป็นที่ของเวที
func is_arena_floor(cell: Vector2i) -> bool:
	var arena := building_at(cell)
	return arena != null and arena.type == BuildingTypes.ARENA and arena.is_open() and BuildingTypes.is_arena_floor(Plot.inside(Vector2(cell), arena.middle(), arena.yaw()))


## ช่องที่ยังไม่ได้สำรวจ ก่อสร้างไม่ได้ (Simulation ผูกกับ FogOfWar)
func is_hidden(cell: Vector2i) -> bool:
	return hidden_at.is_valid() and hidden_at.call(cell)


func check_cell(cell: Vector2i) -> BuildError:
	if is_gateway(cell):
		return BuildError.OCCUPIED
	if not world.in_bounds(cell):
		return BuildError.OUT_OF_BOUNDS
	if world.terrain_at(cell) != WorldMap.Terrain.GRASS:
		return BuildError.BAD_TERRAIN
	if _roads.has(cell) or _building_at.has(cell) or _decor.has(cell):
		return BuildError.OCCUPIED
	return BuildError.OK


## เหมือน check_cell แต่บ้านในย่านที่ระบายไว้หลีกทางให้ แล้วเปลี่ยนรูปตามที่เหลือ
func check_spot(cell: Vector2i) -> BuildError:
	var home := building_at(cell)
	return BuildError.OK if home and home.in_quarter else check_cell(cell)


## เหมือน check_spot แต่ป่าก็ได้ถ้ามีคนมาถางให้ may_clear คือหินกับทางเดินก็ได้ ใช้เมื่อผู้เล่นวางเอง
func check_ground(cell: Vector2i, may_clear := false) -> BuildError:
	if not world.in_bounds(cell):
		return BuildError.OUT_OF_BOUNDS
	if may_clear and clears_ground and world.is_plain(cell) and (_roads.has(cell) or world.terrain_at(cell) == WorldMap.Terrain.ROCK):
		return BuildError.OCCUPIED if _building_at.has(cell) or _decor.has(cell) else BuildError.OK
	if builds_on_trees and world.terrain_at(cell) == WorldMap.Terrain.FOREST or can_clear(cell):
		return BuildError.OCCUPIED if _roads.has(cell) or _building_at.has(cell) or _decor.has(cell) else BuildError.OK
	return check_spot(cell)


## ของที่ชาวบ้านต้องเก็บออกก่อนสร้างทับ: ต้นไม้ หิน ทางเดิน
func needs_clearing(cell: Vector2i) -> bool:
	var terrain := world.terrain_at(cell)
	return terrain == WorldMap.Terrain.FOREST or (clears_ground and (terrain == WorldMap.Terrain.ROCK or _roads.has(cell)))


## ถนนที่ต้องรื้อถ้าวางอาคารนี้
func roads_under(plan: Building) -> Array[Vector2i]:
	return plan.cells().filter(func(cell: Vector2i) -> bool: return _roads.has(cell))


## อาคารที่จะไม่ติดเมืองแล้ว ถ้ารื้อถนนใต้อาคารนี้
func cut_off_by(plan: Building) -> int:
	var gone: Dictionary[Vector2i, bool] = {}
	for cell in roads_under(plan):
		gone[cell] = true
	return cut_off_without(gone)


## อาคารที่จะไม่ติดเมืองแล้ว ถ้าทางช่องเหล่านี้หายไป
func cut_off_without(gone: Dictionary[Vector2i, bool]) -> int:
	if gone.is_empty():
		return 0
	var reached := main_roads(gone)
	var joined := _reached_quarter(reached)
	return buildings.values().filter(func(building: Building) -> bool: return building.on_road and not _is_joined(building, reached, joined)).size()


## ไซต์นี้ยังมีต้นไม้ค้างอยู่ จึงยังเริ่มสร้างไม่ได้
func is_wooded(site: Building) -> bool:
	return not _wooded.is_empty() and site.cells().any(func(cell: Vector2i) -> bool: return _wooded.has(cell))


func is_wooded_cell(cell: Vector2i) -> bool:
	return _wooded.has(cell)


func wooded_cells() -> Array[Vector2i]:
	return _wooded.keys()


func _find_wooded() -> void:
	_wooded.clear()
	for site in _sites:
		var cells := _ground_of(site)
		# บ้านในย่านและหลังที่กำลังต่อเติม ถนนข้างๆ ไม่ได้ขวาง
		if cells.any(_is_tree if site.in_quarter or site.is_rising else needs_clearing):
			for cell in cells:
				_wooded[cell] = true


## ช่องที่ต้องโล่งก่อนสร้าง รวมใต้ซุ้มประตูกำแพง ซึ่งถนนอยู่ต่อได้
func _ground_of(site: Building) -> Array[Vector2i]:
	return site.cells() if site.passage.is_empty() else site.cells() + site.passage.filter(func(cell: Vector2i) -> bool: return not _roads.has(cell))


func _is_tree(cell: Vector2i) -> bool:
	return world.terrain_at(cell) == WorldMap.Terrain.FOREST


## ต้นไม้หรือหินในไซต์หายไปหนึ่งช่อง โล่งครบแล้วเริ่มสร้างได้
func tree_felled(cell: Vector2i) -> void:
	var site := _rampart if is_gateway(cell) else building_at(cell)
	if site and _wooded.has(cell) and not _ground_of(site).any(needs_clearing):
		_after_change(false)


## over_homes คือวางทับบ้านในย่านได้
## may_clear คือวางทับหินและทางเดินได้
func check_building(type: StringName, origin: Vector2i, over_homes := true, may_clear := false) -> BuildError:
	if not is_known(type):
		return BuildError.TOO_EARLY
	if type in BuildingTypes.SINGLE and has_any(type):
		return BuildError.ONLY_ONE
	if type == BuildingTypes.RAMPART:
		return check_free(plan_building(type, origin))
	var size := BuildingTypes.SIZES[type]
	var rect := Rect2i(origin, Vector2i(size, size))
	for cell in cells_in(rect):
		var error := BuildError.IN_FOG if world.in_bounds(cell) and is_hidden(cell) else check_ground(cell, may_clear) if over_homes else check_cell(cell)
		if error != BuildError.OK:
			return error
	if type == BuildingTypes.FISHERY and not Production.has_water_near(world, rect):
		return BuildError.NO_SHORE
	if over_homes and quarter.makes_room:
		var plan := plan_building(type, origin)
		if not homes_under(plan).is_empty() and not _can_move_homes(plan):
			return BuildError.NO_ROOM
	if not stock.missing(price_of(type)).is_empty():
		return BuildError.CANT_AFFORD
	return BuildError.OK


## อาคารที่วางอิสระ วางชิดหลังอื่นได้เท่าที่กำแพงไม่ล้ำกัน
func check_free(plan: Building) -> BuildError:
	if not is_known(plan.type):
		return BuildError.TOO_EARLY
	if plan.type in BuildingTypes.SINGLE and has_any(plan.type):
		return BuildError.ONLY_ONE
	if plan.cells().any(func(cell: Vector2i) -> bool: return world.in_bounds(cell) and is_hidden(cell)):
		return BuildError.IN_FOG
	var error := room_for(plan)
	if error == BuildError.OK and not homes_under(plan).is_empty() and quarter.makes_room and not _can_move_homes(plan):
		return BuildError.NO_ROOM
	if error == BuildError.OK and not stock.missing(cost_of(plan, plan.level)).is_empty():
		return BuildError.CANT_AFFORD
	if error == BuildError.OK and works and plan.type in BuildingTypes.PLOTS:
		return works.check(works.price_of(plan.type))
	return error


## ที่ตรงนี้ว่างพอไหม ไม่นับของที่ต้องจ่าย
func room_for(plan: Building) -> BuildError:
	for cell in plan.cells() + plan.passage:
		if building_at(cell) == null:
			var error := check_ground(cell, true)
			if error != BuildError.OK:
				return error
	if _near(plan).any(func(other: Building) -> bool: return not other.in_quarter and Plot.overlap(plan, other)):
		return BuildError.OCCUPIED
	if plan.type == BuildingTypes.FISHERY and not Production.has_water_near(world, plan.footprint()):
		return BuildError.NO_SHORE
	return BuildError.OK


## บ้านในย่านที่ต้องหลีกทางให้อาคารนี้
func homes_under(plan: Building) -> Array[Building]:
	return _near(plan).filter(func(other: Building) -> bool: return other.in_quarter and Plot.overlap(plan, other))


## วางแล้วติดถนนหรือย่านไหม
func is_by_road(plan: Building) -> bool:
	return adjacent_cells(plan).any(func(cell: Vector2i) -> bool: return _roads.has(cell))


## อาคารที่อาจล้ำกับหลังนี้
func _near(plan: Building) -> Array[Building]:
	var found: Array[Building] = []
	for cell in cells_in(plan.footprint().grow(2)):
		var other := building_at(cell)
		if other and other != plan and other not in found:
			found.append(other)
	return found


## ตรงกับช่องพอดีได้อาคารแบบตรงช่อง ซึ่งรวมหลังกับบ้านข้างๆ ได้
func plan_free(type: StringName, at: Vector2, heading: float, length := 0) -> Building:
	if type == BuildingTypes.RAMPART:
		return _plan_wall(at, heading, length)
	var corner := at - Vector2.ONE * (BuildingTypes.SIZES[type] - 1) / 2.0
	var quarters := heading / (PI / 2.0)
	if corner.distance_to(corner.round()) < 0.01 and absf(quarters - roundf(quarters)) < 0.01:
		return plan_building(type, Vector2i(corner.round()), posmod(roundi(quarters), 4))
	var building := Building.new()
	building.id = _next_id
	building.type = type
	building.size = BuildingTypes.SIZES[type]
	building.level = build_level(type)
	building.set_free(at, heading)
	if type == BuildingTypes.COTTAGE:
		building.variant = building.id % BuildingTypes.COTTAGE_VARIANTS
	return building


## length 0 คือความยาวปกติ หน้าหันออกนอกเมือง
func _plan_wall(at: Vector2, heading: float, length: int) -> Building:
	var building := Building.new()
	building.id = _next_id
	building.type = BuildingTypes.RAMPART
	building.extent = Vector2i(length if length > 0 else BuildingTypes.WALL_USUAL, BuildingTypes.WALL_DEPTH)
	building.size = building.extent.x
	building.level = first_build(BuildingTypes.RAMPART)
	building.set_free(at, heading)
	return building


## คืน null ถ้าวางไม่ได้
func place_free(type: StringName, at: Vector2, heading: float, labor := 0.0, length := 0) -> Building:
	var building := plan_free(type, at, heading, length)
	quarter.forget_room()
	if check_free(building) != BuildError.OK:
		return null
	var moved := building.cells().duplicate()
	for other in homes_under(building):
		moved.append_array(other.cells())
	return _raise(building, moved, labor)


## วางไซต์ก่อสร้าง ต้องมีคนมาสร้างจนเสร็จก่อนจึงใช้ได้ คืน null ถ้าวางไม่ได้
func place_site(type: StringName, origin: Vector2i, turned := -1) -> Building:
	return place_building(type, origin, turned, BuildingTypes.LABOR.get(type, 0.0), true)


func sites() -> Array[Building]:
	return _sites


func has_sites() -> bool:
	return not _sites.is_empty()


func finish(building: Building) -> void:
	building.labor_left = 0.0
	if building.is_rising and building.type in BuildingTypes.PLOTS:
		building.is_rising = false
		building.tier += 1
	elif building.is_rising:
		building.is_rising = false
		building.was_raised = true
		building.is_urgent = false
		building.level += 1
	building.is_mending = false
	_after_change()


## เปลี่ยนอาคารเป็นเลเวลถัดไป จ่ายส่วนต่างตอนเริ่ม ใช้กับ Uplift เท่านั้น
func start_raise(building: Building) -> void:
	stock.spend(raise_cost_of(building))
	building.is_rising = true
	building.labor_left = building.labor_total()
	_after_change()


## ซ่อมส่วนที่พัง ระหว่างซ่อมยังใช้งานได้ ใช้กับ Ramparts เท่านั้น
func start_mending(building: Building, cost: Dictionary[int, int], labor: float) -> void:
	stock.spend(cost)
	building.is_mending = true
	building.labor_left = labor
	_after_change()


## ไซต์ที่ยังไม่มีใครลงแรง ย้ายไปที่อื่นได้โดยไม่เสียของ
func can_move_site(site: Building) -> bool:
	return site != null and buildings.has(site.id) and site.type not in BuildingTypes.PLOTS and site.type != BuildingTypes.RAMPART and not site.in_quarter and not site.is_rising and not site.is_done() and site.labor_left >= site.labor_total()


## วางไซต์นี้ที่ใหม่ได้ไหม ไม่นับตัวไซต์เองว่าขวาง
func check_move(site: Building, at: Vector2, heading: float) -> BuildError:
	if not can_move_site(site):
		return BuildError.OCCUPIED
	_release(site)
	quarter.forget_room()
	var error := check_free(plan_free(site.type, at, heading))
	buildings[site.id] = site
	_claim(site)
	quarter.forget_room()
	return BuildError.OK if error == BuildError.CANT_AFFORD else error


func move_site(site: Building, at: Vector2, heading: float) -> bool:
	if check_move(site, at, heading) != BuildError.OK:
		return false
	_release(site)
	var plan := plan_free(site.type, at, heading)
	var moved := plan.cells().duplicate()
	for other in homes_under(plan):
		moved.append_array(other.cells())
	site.set_plain()
	if plan.is_free:
		site.set_free(at, heading)
	else:
		site.origin = plan.origin
		site.turned = plan.turned
		site.facing = plan.facing
	var shift := room_for_building(site)
	if shift:
		quarter.make_room(shift)
	else:
		quarter.lift(moved)
	buildings[site.id] = site
	_claim(site)
	_after_change()
	return true


## ไฟไหม้หมด เหลือซากที่ต้องซ่อมด้วยแรงงาน part ของทั้งหลัง และของครึ่งหนึ่งของค่าสร้างเท่าที่คลังมี
func burn_down(building: Building, part: float) -> void:
	building.is_rising = false
	building.labor_left = building.labor_total() * part
	building.kept = 0
	building.ready = 0.0
	var cost: Dictionary = BuildingTypes.HOME_COSTS[building.area()] if building.in_quarter else BuildingLevels.cost(building.type, building.level)
	var paid: Dictionary[int, int] = {}
	for kind: int in cost:
		paid[kind] = mini(roundi(cost[kind] * part), stock.amount(kind))
	stock.spend(paid)
	_after_change()


## อาคารที่เสร็จแล้วทันที หรือยังต้องใช้แรงงาน labor คืน null ถ้าวางไม่ได้
func place_building(type: StringName, origin: Vector2i, turned := -1, labor := 0.0, may_clear := false) -> Building:
	quarter.forget_room()
	if check_building(type, origin, true, may_clear) != BuildError.OK:
		return null
	var building := plan_building(type, origin, turned)
	return _raise(building, building.cells(), labor)


## แปลงของ SimpleTown จ่ายตอนวางแล้วรอสร้าง ไม่มี works คือเสร็จทันที ต้นไม้กับหินตรงนั้นหายไปเลย คืน null ถ้าวางไม่ได้
func place_plot(type: StringName, origin: Vector2i, turned := -1) -> Building:
	var plot := plan_building(type, origin, turned)
	if check_free(plot) != BuildError.OK:
		return null
	for cell in plot.cells():
		_waiting.erase(cell)
	_clear_ground(plot.cells())
	if works == null:
		return _raise(plot, plot.cells(), 0.0)
	works.pay(plot, works.price_of(type))
	return _raise(plot, plot.cells(), plot.labor_total())


## แปลงนี้ถ้าย้ายไปมุม origin ยังไม่เปลี่ยนอะไรในเมือง turned -1 คือหันหาทางที่ใหม่เอง ไม่มีทางก็หันทางเดิม
func plan_move(plot: Building, origin: Vector2i, turned := -1) -> Building:
	var plan := Building.new()
	plan.id = plot.id
	plan.type = plot.type
	plan.size = plot.size
	plan.variant = plot.variant
	plan.tier = plot.tier
	plan.level = plot.level
	plan.labor_left = plot.labor_left
	plan.is_rising = plot.is_rising
	plan.origin = origin
	plan.turned = plot.turned if turned < 0 and _roads_beside(plan.footprint()).max() == 0 else turned
	plan.facing = _facing_of(plan.footprint(), plan.turned)
	return plan


## ย้ายได้ทุกแปลง ทั้งที่สร้างเสร็จแล้วและที่กำลังสร้าง ที่ใหม่ซ้อนกับที่เดิมได้
func check_plot_move(plot: Building, plan: Building) -> BuildError:
	if plot == null or plot.type not in BuildingTypes.PLOTS or buildings.get(plot.id) != plot:
		return BuildError.OCCUPIED
	for cell in plan.cells():
		if building_at(cell) == plot:
			continue
		if world.in_bounds(cell) and is_hidden(cell):
			return BuildError.IN_FOG
		var error := check_ground(cell, true)
		if error != BuildError.OK:
			return error
	return BuildError.OK


## ย้ายฟรีและทันที งานที่สร้างไปแล้ว เลเวล และของที่จ่ายไปอยู่ครบ คืน false ถ้าไม่ได้ย้าย
func move_plot(plot: Building, origin: Vector2i, turned := -1) -> bool:
	var plan := plan_move(plot, origin, turned)
	if check_plot_move(plot, plan) != BuildError.OK or plan.origin == plot.origin and plan.facing == plot.facing:
		return false
	lifted.emit(plot)
	_release(plot)
	plot.origin = plan.origin
	plot.turned = plan.turned
	plot.facing = plan.facing
	for cell in plot.cells():
		_waiting.erase(cell)
	_clear_ground(plot.cells())
	buildings[plot.id] = plot
	_claim(plot)
	_after_change()
	return true


## อัปเกรดโรงนี้ได้ไหม โรง 3x3 จากเซฟเก่าต้องขยายเป็น 4x4 ก่อน
func check_improve(plot: Building) -> ImproveError:
	if plot == null or not buildings.has(plot.id) or not BuildingTypes.PLOT_TIERS.has(plot.type):
		return ImproveError.NOT_A_WORKPLACE
	if not plot.is_done():
		return ImproveError.BUSY
	if plot.tier >= BuildingTypes.PLOT_TIERS[plot.type]:
		return ImproveError.FINISHED
	if is_old_size(plot) and wider_spot(plot, true) == NOWHERE:
		return ImproveError.NO_ROOM
	if works:
		match works.check(works.price_of(plot.type, plot.tier + 1)):
			BuildError.CANT_AFFORD:
				return ImproveError.CANT_AFFORD
			BuildError.NO_COINS:
				return ImproveError.NO_COINS
	return ImproveError.OK


## เริ่มสร้างเลเวลถัดไป จ่ายตอนเริ่ม โรงเดิมยังใช้ได้ในนั่งร้าน ไม่มี works คือได้ทันทีและฟรี
func improve(plot: Building) -> bool:
	if check_improve(plot) != ImproveError.OK:
		return false
	if is_old_size(plot):
		_widen(plot, wider_spot(plot, true))
	if works:
		works.pay(plot, works.price_of(plot.type, plot.tier + 1))
		plot.is_rising = true
		plot.labor_left = plot.labor_total()
	else:
		plot.tier += 1
	_after_change()
	return true


func is_old_size(plot: Building) -> bool:
	return BuildingTypes.OLD_SIZES.has(plot.type) and plot.size < BuildingTypes.SIZES[plot.type]


## โรงในเซฟเก่าที่รอบตัวว่างอยู่ขยายเป็นขนาดใหม่ ที่ไม่ว่างคงเดิม ไม่แตะทาง บ้าน และต้นไม้
func widen_old_plots() -> void:
	var is_changed := false
	for plot: Building in buildings.values():
		if is_old_size(plot):
			var at := wider_spot(plot, false)
			if at != NOWHERE:
				_widen(plot, at)
				is_changed = true
	if is_changed:
		_after_change()


## มุมของแปลงถ้าขยายเป็นขนาดใหม่ NOWHERE ถ้าไม่มีที่ เลือกแบบที่หน้าโรงอยู่ที่เดิมก่อน
func wider_spot(plot: Building, may_clear: bool) -> Vector2i:
	var size := BuildingTypes.SIZES[plot.type]
	var found := NOWHERE
	for step: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var at := plot.origin - step
		var is_free := cells_in(Rect2i(at, Vector2i(size, size))).all(func(cell: Vector2i) -> bool:
			return building_at(cell) == plot or check_ground(cell, true) == BuildError.OK and not _waiting.has(cell) and not is_hidden(cell) and (may_clear or not can_clear(cell)))
		if not is_free:
			continue
		var keeps_front: bool = [step.y == 1, step.x == 1, step.y == 0, step.x == 0][plot.facing]
		if keeps_front:
			return at
		if found == NOWHERE:
			found = at
	return found


func _widen(plot: Building, at: Vector2i) -> void:
	_release(plot)
	plot.origin = at
	plot.size = BuildingTypes.SIZES[plot.type]
	_clear_ground(plot.cells())
	buildings[plot.id] = plot
	_claim(plot)


## บ้านในย่านที่ทับช่อง moved หลีกทางให้
func _raise(building: Building, moved: Array[Vector2i], labor: float) -> Building:
	building.level = first_build(building.type)
	stock.spend(cost_of(building, building.level))
	if labor > 0.0 and building.type not in BuildingTypes.PLOTS:
		labor *= BuildingLevels.LABOR[building.level] * building.scale()
	var shift := room_for_building(building)
	if shift:
		quarter.make_room(shift)
	else:
		quarter.lift(moved)
	building.labor_left = labor
	_next_id += 1
	buildings[building.id] = building
	_claim(building)
	_after_change()
	return building


## ช่องที่สองหลังแตะร่วมกันเป็นของหลังที่กลางบ้านใกล้กว่า จึงได้ผลเดิมเสมอไม่ว่าสร้างหลังไหนก่อน
func _claim(building: Building) -> void:
	for cell in building.cells():
		var other := building_at(cell)
		if other == null or _is_nearer(building, other, cell):
			_building_at[cell] = building.id


func _is_nearer(building: Building, other: Building, cell: Vector2i) -> bool:
	var gap := building.middle().distance_squared_to(cell) - other.middle().distance_squared_to(cell)
	return gap < -0.001 or (absf(gap) <= 0.001 and building.id < other.id)


func _release(building: Building) -> void:
	var gone := building.cells()
	for cell in gone:
		if _building_at.get(cell, 0) == building.id:
			_building_at.erase(cell)
	buildings.erase(building.id)
	for other: Building in buildings.values():
		if other.is_free and other.cells().any(func(cell: Vector2i) -> bool: return cell in gone):
			_claim(other)


## อาคารที่จะได้ถ้าวางตรงนี้ ใช้แสดงตัวอย่างก่อนวาง ยังไม่อยู่ในเมือง
func plan_building(type: StringName, origin: Vector2i, turned := -1) -> Building:
	if type == BuildingTypes.RAMPART:
		return _plan_wall(Vector2(origin), maxi(turned, 0) * PI / 2.0, 0)
	var building := Building.new()
	building.id = _next_id
	building.type = type
	building.origin = origin
	building.size = BuildingTypes.SIZES[type]
	building.level = build_level(type)
	if type == BuildingTypes.COTTAGE:
		building.variant = _pick_variant(building)
	elif type == BuildingTypes.HOMESTEAD:
		building.variant = _pick_homestead(building)
	building.turned = turned
	building.facing = _facing_of(building.footprint(), turned)
	return building


## ทางลาด (หรือบันไดหินถ้าไม่มี has_ramps) บนหน้าผา
func is_stairs(cell: Vector2i) -> bool:
	return _roads.has(cell) and world.terrain_at(cell) == WorldMap.Terrain.CLIFF


## ช่องที่มีถนนอยู่แล้วถือว่าผ่าน น้ำไม่ผ่าน แต่ทั้งแนวข้ามน้ำได้ ดู check_path
func check_road(cell: Vector2i) -> BuildError:
	if _roads.has(cell) or is_gateway(cell):
		return BuildError.OK
	match world.terrain_at(cell):
		WorldMap.Terrain.SLOPE:
			return BuildError.OK
		WorldMap.Terrain.CLIFF:
			return BuildError.OK if has_ramps or world.uphill(cell) != Vector2i.ZERO else BuildError.TOO_STEEP
		WorldMap.Terrain.PEAK:
			return BuildError.TOO_STEEP
	if is_simple:
		return BuildError.OCCUPIED if building_at(cell) or _decor.has(cell) else BuildError.OK if can_clear(cell) else check_cell(cell)
	return check_spot(cell)


## ข้ามน้ำเป็นสะพานหรือท่าเรือได้ ใช้ไม้ตามจำนวนช่อง แต่ต้องเริ่มจากฝั่งหรือสะพานเดิม
func check_path(path: Array[Vector2i]) -> BuildError:
	for cell in path:
		if world.in_bounds(cell) and is_hidden(cell):
			return BuildError.IN_FOG
		var error := check_road(cell)
		if error != BuildError.OK and not is_water(cell):
			return error
		if world.is_fall(cell):
			return BuildError.TOO_STEEP
	var over_water := path.filter(is_water)
	if not over_water.is_empty():
		var roads := road_cells()
		roads.append_array(path)
		for part in Streets.crossings(self, roads):
			if part.any(func(cell: Vector2i) -> bool: return cell in path) and Streets.shores(self, part).is_empty():
				return BuildError.NO_SHORE
	return BuildError.OK if stock.missing(path_cost(path)).is_empty() else BuildError.CANT_AFFORD


## ทางหินทุกแบบกลายเป็นทางดินตรงที่เดิม รวมที่รอตัดต้นไม้อยู่
func lift_stones() -> void:
	var is_stone := func(way: int) -> bool: return Streets.look_of(way as Streets.Way) == Streets.Way.COBBLE
	var is_changed := false
	for cell in road_cells():
		if is_stone.call(way_of(cell)):
			_ways[cell] = Streets.Way.PATH
			is_changed = true
	for cell in _waiting:
		if is_stone.call(_waiting[cell]):
			_waiting[cell] = Streets.Way.PATH
			is_changed = true
	for line in lines:
		if is_stone.call(line.way):
			line.way = Streets.Way.PATH
			is_changed = true
	if is_changed:
		_after_change()


## ถนนที่ไม่ได้เลือกผิวเป็นทางกรวดในหมู่บ้าน และปูหินเองเมื่อเป็นเมือง
func way_of(cell: Vector2i) -> Streets.Way:
	return _ways.get(cell, Streets.Way.COBBLE if era > 0 else Streets.Way.GRAVEL) as Streets.Way


func path_cost(path: Array[Vector2i]) -> Dictionary[int, int]:
	var cost: Dictionary[int, int] = {}
	for cell in path:
		if not _roads.has(cell):
			var price := _road_price(cell)
			for kind in price:
				cost[kind] = cost.get(kind, 0) + price[kind]
	return cost


func _road_price(cell: Vector2i) -> Dictionary[int, int]:
	if is_water(cell):
		return BuildingTypes.BRIDGE_COST
	if world.terrain_at(cell) == WorldMap.Terrain.CLIFF:
		return BuildingTypes.STAIRS_COST
	return {}


## สะพานเก่าที่มีอยู่ก่อนตั้งเมือง ไม่ต้องจ่าย
func lay_old_road(path: Array[Vector2i]) -> void:
	for cell in path:
		_roads[cell] = true
		if not is_water(cell):
			_ways[cell] = Streets.Way.PATH
	_after_change()


## แผนที่ที่ยังไม่มีใครมาอยู่ ใช้ตอนเริ่ม SimpleTown เท่านั้น
func clear_old_things() -> void:
	_roads.clear()
	_ways.clear()
	_waiting.clear()
	_decor.clear()
	_after_change()


## เอาศาลากลางออก ใช้ตอนเริ่ม SimpleTown เท่านั้น ผู้เรียกต้องเรียก _after_change() ต่อ
func lift_hall() -> void:
	for building: Building in buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			_release(building)


## คิดทุกอย่างใหม่หลัง lift_hall() ของเมืองที่บันทึกไว้
func settle_plan() -> void:
	_after_change()


## ทางที่รอคนมาตัดต้นไม้หรือหินออก ช่องและผิวทาง
func waiting_roads() -> Dictionary[Vector2i, int]:
	return _waiting


## ตัดออกแล้ว ทางที่รออยู่เป็นทางจริง
func open_waiting(cell: Vector2i) -> void:
	if not _waiting.has(cell) or can_clear(cell):
		return
	_roads[cell] = true
	_ways[cell] = _waiting[cell]
	_waiting.erase(cell)
	_after_change()


## ต้นไม้กับหินตรงนี้หายไปเลย ผู้เรียกต้องเรียก _after_change() ต่อ
func _clear_ground(cells: Array[Vector2i]) -> void:
	is_clearing = true
	for cell in cells:
		if can_clear(cell):
			world.take(cell, world.remaining_at(cell))
	is_clearing = false


func can_clear(cell: Vector2i) -> bool:
	return is_simple and world.terrain_at(cell) in [WorldMap.Terrain.FOREST, WorldMap.Terrain.ROCK]


## บ้านขึ้นเต็มกรอบทันที คืนบ้านที่ได้
func raise_homes(area: Rect2i) -> Array[Building]:
	var homes := quarter.raise_in(area)
	if not homes.is_empty():
		for cell: Vector2i in _waiting.keys():
			if building_at(cell):
				_waiting.erase(cell)
		_after_change()
		quarter.planned.emit()
	return homes


## เอาบ้านทุกหลังที่แตะกรอบออก คืนจำนวนหลัง
func remove_homes(area: Rect2i) -> int:
	var homes := homes_in(area)
	if homes.is_empty():
		return 0
	quarter.remove(homes)
	_after_change()
	quarter.planned.emit()
	return homes.size()


func homes_in(area: Rect2i) -> Array[Building]:
	var found: Array[Building] = []
	for cell in cells_in(area):
		var home := building_at(cell)
		if home and home.in_quarter and home not in found:
			found.append(home)
	return found


## วางทั้งแนวหรือไม่วางเลย ถ้ามีช่องใดวางไม่ได้จะคืน false วางทับทางเดิมคือเปลี่ยนผิว way ติดลบคือไม่เลือก
func place_road(path: Array[Vector2i], way := -1) -> bool:
	if path.is_empty() or check_path(path) != BuildError.OK:
		return false
	stock.spend(path_cost(path))
	quarter.lift(path)
	if keeps_to_grid and way >= 0:
		_take_over(path)
	for cell in path:
		if can_clear(cell):
			_waiting[cell] = way if way >= 0 else Streets.Way.PATH
			continue
		_roads[cell] = true
		if way >= 0 and not is_water(cell):
			_ways[cell] = way
	_after_change()
	return true


## เส้นทางที่จะได้จริงจากเส้นที่ลากด้วยมือ: โค้งนุ่ม ปลายดูดเข้าหาทางเดิม (joins) และหลบอาคารที่เฉียดไป
func plan_line(raw: PackedVector2Array, way: int, width: float, joins := true) -> RoadLine:
	var line := raw.duplicate()
	if joins:
		line[0] = _joined(line[0])
	if joins and line.size() > 1:
		line[-1] = _joined(line[-1])
	line = RoadLine.smooth(line)
	for turn in 3:
		for i in line.size():
			line[i] = _beside_blocked(line[i])
	return RoadLine.of(line, way, width)


## หญ้าโล่งที่คนเดินซ้ำแล้วเป็นรอยได้
func is_soft(cell: Vector2i) -> bool:
	return world.terrain_at(cell) in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST] and not _roads.has(cell) and not _building_at.has(cell) and not _decor.has(cell)


## หญ้าในช่องถนนที่เส้นทางไม่ได้ทับ
func is_beside_road(place: Vector2) -> bool:
	var cell := Vector2i(place.round())
	if not _roads.has(cell) or world.terrain_at(cell) not in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST]:
		return false
	var shape := road_shape()
	var line := shape.line_at(cell)
	return (line.nearest(place) if line else shape.spot(cell)).distance_to(place) > (line.width if line else 1.0) * 0.25


## เหมือน plan_line แต่ทางกว้างแคบลงเองเมื่อข้างทางมีของขวาง
func fit_line(raw: PackedVector2Array, way: int, width: float, joins := true) -> RoadLine:
	var line := plan_line(raw, way, width, joins)
	while line.width > 1.0 and check_path(line.cells()) not in [BuildError.OK, BuildError.CANT_AFFORD, BuildError.NO_SHORE]:
		line = plan_line(raw, way, maxf(line.width - 0.5, 1.0), joins)
	return line


## วางเส้นที่ลาก ช่วงที่มีของขวางเว้นไว้ ที่เหลือยังวางได้ คืน false ถ้าวางไม่ได้เลย
func lay_open(line: RoadLine) -> bool:
	if lay_line(line):
		return true
	if check_path(line.cells()) in [BuildError.CANT_AFFORD, BuildError.NO_SHORE]:
		return false
	var is_any := false
	for part in open_parts(line):
		is_any = lay_line(part) or is_any
	return is_any


## ท่อนที่เหลือเมื่อเว้นช่วงที่มีของขวาง เศษสั้นๆ ไม่นับ
func open_parts(line: RoadLine) -> Array[RoadLine]:
	var parts := line.cut(func(point: Vector2, _width: float) -> bool:
		var cell := Vector2i(point.round())
		return not is_water(cell) and (is_hidden(cell) or world.is_fall(cell) or check_road(cell) != BuildError.OK))
	return parts.filter(func(part: RoadLine) -> bool: return RoadLine.length_of(part.points) >= SHORTEST_PART)


## แนวตามช่องกลายเป็นแนวที่คนเดินจริง: ตัดตรงที่โล่ง โค้งตรงเลี้ยว และช่วงยาวอ่อนตัวเล็กน้อย ไม่ผ่านของที่ขวาง
func natural_line(path: Array[Vector2i]) -> PackedVector2Array:
	var corners := PackedVector2Array([Vector2(path[0])])
	var i := 0
	while i < path.size() - 1:
		var k := path.size() - 1
		while k > i + 1 and not _is_open_between(path[i], path[k]):
			k -= 1
		var from := Vector2(path[i])
		var to := Vector2(path[k])
		var far := from.distance_to(to)
		if far >= LONG_PART:
			var bow := (to - from).orthogonal() * (0.08 if hash(path[i] + path[k]) % 2 else -0.08)
			var middle := (from + to) / 2.0 + bow.limit_length(0.8)
			if _is_open_between(from, middle) and _is_open_between(middle, to):
				corners.append(middle)
		corners.append(to)
		i = k
	for reach: float in [3.0, 1.6, 0.8]:
		var line := _rounded(corners, reach)
		if range(1, line.size()).all(func(n: int) -> bool: return _is_open_between(line[n - 1], line[n])):
			return line
	return corners


static func _rounded(corners: PackedVector2Array, reach: float) -> PackedVector2Array:
	var line := PackedVector2Array([corners[0]])
	for i in range(1, corners.size() - 1):
		var at := corners[i]
		var from := at + (corners[i - 1] - at).limit_length(minf(reach, at.distance_to(corners[i - 1]) / 2.0))
		var to := at + (corners[i + 1] - at).limit_length(minf(reach, at.distance_to(corners[i + 1]) / 2.0))
		for n in 7:
			var t := n / 6.0
			line.append(from.lerp(at, t).lerp(at.lerp(to, t), t))
	line.append(corners[-1])
	return line


## วางทางตรงจากจุดนี้ไปจุดนั้นได้ตลอดแนวโดยไม่ต้องข้ามน้ำ
func _is_open_between(from: Vector2, to: Vector2) -> bool:
	var side := from.direction_to(to).orthogonal() * 0.3
	var steps := ceili(from.distance_to(to) / 0.3)
	for i in steps + 1:
		var at := from.lerp(to, float(i) / maxi(steps, 1))
		for spot: Vector2 in [at, at + side, at - side]:
			var cell := Vector2i(spot.round())
			if not world.in_bounds(cell) or is_hidden(cell) or is_water(cell) or check_road(cell) != BuildError.OK:
				return false
	return true


## ปลายทางที่ลากมาใกล้ทางเดิมต่อกันพอดี
func _joined(point: Vector2) -> Vector2:
	var road := Siting.nearest_road(self, point, JOIN)
	return road.at if road else point


## เลื่อนจุดที่ล้ำเข้าไปในช่องที่วางไม่ได้นิดเดียวออกมาข้างนอก ลึกกว่านั้นปล่อยไว้ให้เห็นว่าวางไม่ได้
func _beside_blocked(point: Vector2) -> Vector2:
	var here := point
	for cell in cells_in(Rect2i(Vector2i(point.round()) - Vector2i.ONE, Vector2i(3, 3))):
		if is_water(cell) or check_road(cell) == BuildError.OK:
			continue
		var off := here - Vector2(cell)
		var near := off.clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
		if near == off:
			# อยู่ในช่องนั้น ออกทางด้านที่ใกล้ที่สุดถ้าล้ำไม่มาก
			var depth := Vector2(0.5, 0.5) - off.abs()
			if minf(depth.x, depth.y) < SQUEEZE:
				here += Vector2(signf(off.x) * (depth.x + CLEAR), 0) if depth.x < depth.y else Vector2(0, signf(off.y) * (depth.y + CLEAR))
		elif off.distance_to(near) < CLEAR:
			here += (off - near).normalized() * (CLEAR - off.distance_to(near))
	return here


## สร้างทางตามเส้นที่ลาก ทั้งเส้นหรือไม่เลย
func draw_road(raw: PackedVector2Array, way: int, width := 1.0) -> bool:
	return lay_line(plan_line(raw, way, width))


func lay_line(line: RoadLine) -> bool:
	var path := line.cells()
	if check_path(path) != BuildError.OK:
		return false
	stock.spend(path_cost(path))
	quarter.lift(path)
	_drop_covered(line)
	lines.append(line)
	for cell in path:
		_roads[cell] = true
		if not is_water(cell):
			_ways[cell] = line.way
	_after_change()
	return true


## ทางเดิมช่วงที่ไปทางเดียวกับเส้นใหม่และเส้นใหม่ทับเกือบสนิทหายไป ตรงที่ตัดกันยังเป็นเส้นเดียวไม่ขาดตอน
## ช่วงที่เส้นอื่นๆ รวมกันทับจนมิดแล้วก็หายไปด้วย ระบายซ้ำที่เดิมจึงไม่เพิ่มเส้น
func _drop_covered(line: RoadLine) -> void:
	var all: Array[RoadLine] = lines.duplicate()
	for old in lines:
		if not old.box.intersects(line.box):
			continue
		var near: Array[RoadLine] = [line]
		for other in all:
			if other != old and other.box.intersects(old.box):
				near.append(other)
		var left := old.cut(func(point: Vector2, width: float) -> bool:
			var fwd := old.direction_at(point)
			if absf(fwd.dot(line.direction_at(point))) < ALONGSIDE:
				return false
			if line.nearest(point).distance_to(point) < line.width * REPLACED:
				return true
			for side: float in [-0.42, 0.0, 0.42]:
				var spot := point + fwd.orthogonal() * side * width
				if not near.any(func(other: RoadLine) -> bool: return absf(fwd.dot(other.direction_at(spot))) >= ALONGSIDE and other.nearest(spot).distance_to(spot) <= other.width / 2.0):
					return false
			return true)
		if left != [old]:
			var at := all.find(old)
			all.remove_at(at)
			for part in left:
				all.insert(at, part)
	lines = all


func _cut_lines(area: Rect2, is_gone: Callable) -> void:
	var left: Array[RoadLine] = []
	for line in lines:
		if line.box.intersects(area):
			left.append_array(line.cut(is_gone))
		else:
			left.append(line)
	lines = left


## ทางตามช่องที่วางลงบนทางที่เคยลากอิสระ แทนที่เส้นเดิมตรงนั้น ไม่ซ้อนกันสองชั้น สะพานเดิมอยู่อย่างเดิม
func _take_over(path: Array[Vector2i]) -> void:
	var taken: Dictionary[Vector2i, bool] = {}
	for cell in path:
		if _drawn.has(cell) and not is_water(cell):
			taken[cell] = true
	if taken.is_empty():
		return
	var old: Array[RoadLine] = lines.duplicate()
	var area := Rect2(Vector2(taken.keys()[0]), Vector2.ZERO)
	for cell in taken:
		area = area.expand(cell)
	var after := _drawn
	# เส้นที่แค่เฉียดมุมช่องไม่มีจุดอยู่ข้างใน ตัดกว้างขึ้นจนช่องว่างจริง
	for reach: float in [0.0, 0.25, 0.5, 0.75]:
		_cut_lines(area.grow(3.0), func(point: Vector2, width: float) -> bool:
			var at := Vector2i(point.round())
			if is_water(at):
				return false
			for near in cells_in(Rect2i(at, Vector2i.ONE).grow(ceili(width / 2.0 + reach))):
				if taken.has(near):
					var off := (point - Vector2(near)).abs()
					if maxf(off.x, off.y) <= 0.5 + reach or (width > 1.0 and off.length() <= width / 2.0 + reach):
						return true
			return false)
		after = _cover_of(lines)
		if not taken.keys().any(func(cell: Vector2i) -> bool: return after.has(cell)):
			break
	# ช่องที่เส้นเดิมแค่เฉียดกลับเป็นหญ้า ช่องที่เส้นผ่านกลางยังเป็นทางตามช่อง คนจึงเดินต่อกันได้
	for cell in _drawn:
		if after.has(cell) or taken.has(cell) or is_water(cell):
			continue
		if not old.any(func(line: RoadLine) -> bool: return line.nearest(cell).distance_to(cell) <= maxf(0.4, line.width / 2.0 - 0.1)):
			_roads.erase(cell)
			_ways.erase(cell)


## ช่องที่ทางที่ลากเองผ่าน
func _cover_of(all: Array[RoadLine]) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	for line in all:
		for cell in line.cells():
			found[cell] = found.get(cell, false) or line.width >= PLAZA_WIDTH
	return found


## ลบทางที่ลากเองตรงช่องนี้ คืนช่องที่ไม่มีทางแล้ว
func _erase_line(cell: Vector2i) -> Array[Vector2i]:
	var before := _drawn
	var after := before
	# ช่องหัวมุมที่เส้นแค่เฉียดไม่มีจุดของเส้นอยู่ข้างใน จึงตัดกว้างขึ้นจนช่องว่างจริง
	for reach: float in [0.0, 0.25, 0.5, 0.75]:
		_cut_lines(Rect2(Vector2(cell), Vector2.ZERO).grow(3.0), func(point: Vector2, width: float) -> bool:
			var off := (point - Vector2(cell)).abs()
			return maxf(off.x, off.y) <= 0.5 + reach or (width > 1.0 and off.length() <= width / 2.0 + reach))
		after = _cover_of(lines)
		if not after.has(cell):
			break
	var lost: Array[Vector2i] = []
	for near in before:
		if not after.has(near) and _roads.has(near):
			lost.append(near)
	return lost


## ระบายย่านบ้าน คืนช่องที่เพิ่งได้ บ้านขึ้นเองเมื่อเรียก grow_homes()
func paint_homes(cells: Array[Vector2i]) -> Array[Vector2i]:
	var added := quarter.paint(cells)
	if not added.is_empty():
		quarter.replan()
		_looks_due = true
		quarter.planned.emit()
	return added


## ลบย่านบ้าน บ้านที่เหลือที่น้อยลงเปลี่ยนเป็นหลังเล็กทันที
func erase_homes(cells: Array[Vector2i]) -> bool:
	if not quarter.erase(cells):
		return false
	_after_change()
	quarter.planned.emit()
	return true


## บ้านในย่านเริ่มสร้างหรือต่อเติมเท่าที่ของพอ
func grow_homes() -> void:
	if not quarter.is_empty() and quarter.grow():
		_after_change()


## มีคนเช่าแปลงว่างและกางเต็นท์ ใช้กับ Leases เท่านั้น
func pitch_tent(lot: HomePlan.Lot) -> Building:
	var home := Building.new()
	home.is_tent = true
	put_home(home, lot, 0)
	_after_change()
	return home


## เต็นท์ที่ไม่มีคนแล้วรื้อไป ที่ดินกลับมาว่างให้เช่า
func strike_tents(homes: Array[Building]) -> void:
	for home in homes:
		_release(home)
	_after_change()


## เริ่มสร้างบ้านแทนเต็นท์ คนเดิมพักที่เดิมระหว่างสร้าง
func build_over_tent(home: Building) -> void:
	home.kept = Housing.places_of(home)
	home.is_tent = false
	home.level = home_level()
	home.labor_left = home.labor_total()
	_after_change()


## บ้านริมถนนต่อเติมแล้ว ใช้กับ HomeGrowth เท่านั้น
func homes_grew() -> void:
	_after_change()


## ยกบ้านออกจากแผนที่โดยยังไม่คืนของ ใช้กับ Quarter เท่านั้น
func lift_home(home: Building) -> void:
	_release(home)


## ตั้งบ้านในย่านให้ตรงกับแปลง ใช้กับ Quarter เท่านั้น
func put_home(home: Building, lot: HomePlan.Lot, tier: int) -> void:
	if home.id == 0:
		home.id = _next_id
		_next_id += 1
		home.level = home_level()
	home.type = BuildingTypes.COTTAGE
	home.in_quarter = true
	home.extent = lot.size
	home.size = maxi(lot.size.x, lot.size.y)
	if lot.is_free:
		home.set_free(lot.spot, lot.heading)
	else:
		home.set_plain()
		home.origin = lot.rect.position
		home.facing = lot.facing
	home.turned = -1
	home.held = false
	home.tier = tier
	home.block = Rect2i()
	buildings[home.id] = home
	_claim(home)
	home.variant = _pick_variant(home)
	home.style = HomeRules.style_of(self, lot)


func can_demolish(cell: Vector2i) -> bool:
	if _roads.has(cell) or _decor.has(cell):
		return true
	var building := building_at(cell)
	return building != null and building.type != BuildingTypes.TOWN_HALL


func demolish(cell: Vector2i) -> bool:
	if not can_demolish(cell):
		return false
	var refund: Dictionary[int, int] = {}
	var gone := decor_at(cell)
	if _decor.has(cell):
		refund = Decor.cost_of(decor_at(cell))
		for kind in refund:
			refund[kind] /= 2
		_decor.erase(cell)
	elif _roads.has(cell):
		refund = _take_road(cell)
	else:
		var building := building_at(cell)
		if building.in_quarter:
			# ลบย่านตรงนั้นด้วย ไม่อย่างนั้นบ้านขึ้นใหม่
			quarter.keep_homes()
			return erase_homes(building.cells())
		_release(building)
		refund = cost_of(building, building.level)
		for kind in refund:
			refund[kind] /= 2
	_after_change()
	for kind in refund:
		stock.add(kind, refund[kind])
	if gone:
		decor_removed.emit(gone)
	return true


## ทางในกรอบที่รื้อได้ รวมทางที่ยังรอคนมาตัดต้นไม้ ไม่รวมทางใต้ไซต์และทางที่ยังอยู่ในหมอก
func roads_in(area: Rect2i) -> Array[Vector2i]:
	return cells_in(area.intersection(Rect2i(Vector2i.ZERO, world.size))).filter(func(cell: Vector2i) -> bool:
		return (_roads.has(cell) or _waiting.has(cell)) and not _building_at.has(cell) and not is_hidden(cell))


## แปลงบ้านและบ่อน้ำที่แตะกรอบ
func plots_in(area: Rect2i) -> Array[Building]:
	var found: Array[Building] = []
	for cell in cells_in(area):
		var plot := building_at(cell)
		if plot and plot.type in BuildingTypes.PLOTS and plot not in found:
			found.append(plot)
	return found


## รื้อทาง แปลงบ้าน และบ่อน้ำในกรอบทีเดียว อาคารอื่นไม่โดน ได้ของคืนบางส่วนเฉพาะที่จ่ายไป คืน false ถ้าไม่มีอะไรให้รื้อ
func take_away(area: Rect2i) -> bool:
	var cells := roads_in(area)
	var plots := plots_in(area)
	if cells.is_empty() and plots.is_empty():
		return false
	for plot in plots:
		_release(plot)
	var before: Dictionary[Vector2i, int] = {}
	for cell in _roads:
		before[cell] = way_of(cell)
	var refund: Dictionary[int, int] = {}
	for cell in cells:
		_waiting.erase(cell)
		# ช่องก่อนหน้าอาจพาช่องนี้หายไปด้วยแล้ว เช่นปลายสะพานที่ลอยอยู่
		if _roads.has(cell):
			var back := _take_road(cell)
			for kind in back:
				refund[kind] = refund.get(kind, 0) + back[kind]
	for cell in _roads:
		before.erase(cell)
	taken_away.emit(before, plots)
	_after_change()
	if works:
		for plot in plots:
			works.refund(plot)
	# ทางที่ไม่เสียของก็ไม่มีของคืน
	for kind in refund if not stock.is_endless else {}:
		stock.add(kind, refund[kind])
	return true


## ถนนใต้ไซต์ถูกรื้อ ไซต์ยังอยู่
func lift_road(cell: Vector2i) -> void:
	if not _roads.has(cell):
		return
	var refund := _take_road(cell)
	_after_change()
	for kind in refund:
		stock.add(kind, refund[kind])


## เอาถนนช่องนี้ออก คืนของที่ได้กลับ
func _take_road(cell: Vector2i) -> Dictionary[int, int]:
	var refund: Dictionary[int, int] = {}
	var emptied: Array[Vector2i] = [cell]
	if _drawn.has(cell):
		emptied = _erase_line(cell)
	for lost: Vector2i in emptied:
		_roads.erase(lost)
		_ways.erase(lost)
		var price := _road_price(lost)
		for kind in price:
			refund[kind] = refund.get(kind, 0) + price[kind] / 2
	# ส่วนที่ไม่ติดฝั่งแล้วลอยอยู่กลางน้ำไม่ได้
	for part in Streets.crossings(self, road_cells()):
		if Streets.shores(self, part).is_empty():
			for loose: Vector2i in part:
				_roads.erase(loose)
			_cut_lines(Rect2(part[0], Vector2.ZERO).grow(world.size.x), func(point: Vector2, _width: float) -> bool: return Vector2i(point.round()) in part)
	return refund


## ลากเส้นต่อจากช่องสุดท้ายไปถึงช่องนี้แบบไม่ขาดตอน แต่ละก้าวติดกันทางด้าน จึงเดินต่อกันได้
static func freehand(path: Array[Vector2i], to: Vector2i) -> void:
	var from := path[-1]
	var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
	for i in range(1, steps + 1):
		var next := Vector2i(Vector2(from).lerp(Vector2(to), i / float(steps)).round())
		if next.x != path[-1].x and next.y != path[-1].y:
			path.append(Vector2i(next.x, path[-1].y))
		path.append(next)


## แนวถนนรูปตัว L จากจุดเริ่มไปจุดจบ เดินตามด้านที่ยาวกว่าก่อน ไม่มีช่องซ้ำ
static func road_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var path: Array[Vector2i] = [from]
	var delta := to - from
	var x_first := absi(delta.x) >= absi(delta.y)
	var corner := Vector2i(to.x, from.y) if x_first else Vector2i(from.x, to.y)
	var cell := from
	for target: Vector2i in [corner, to]:
		while cell != target:
			cell += (target - cell).sign()
			path.append(cell)
	return path


static func cells_in(rect: Rect2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(rect.position.y, rect.end.y):
		for x in range(rect.position.x, rect.end.x):
			cells.append(Vector2i(x, y))
	return cells


## ช่องข้างอาคารที่รับและจ่ายของชนิดนี้ ซึ่งใกล้ชาวบ้านที่สุด คืน NOWHERE ถ้าไปไม่ถึงสักที่
func nearest_drop_spot(villager: Villager, kind: Goods.Kind, pathfinder: Pathfinder) -> Vector2i:
	if not _drop_cells.has(kind):
		var found: Array[Vector2i] = []
		for building: Building in buildings.values():
			if building.connected and kind in BuildingTypes.ACCEPTS.get(building.type, []):
				found.append_array(adjacent_cells(building))
		_drop_cells[kind] = found
	var best := NOWHERE
	var nearest := INF
	var here := villager.cell()
	var place := villager.position
	for cell: Vector2i in _drop_cells[kind]:
		var distance := place.distance_squared_to(cell)
		if distance < nearest and pathfinder.is_reachable(here, cell):
			nearest = distance
			best = cell
	return best


## เมืองนี้มีทางได้ของชนิดนี้ไหม ของบางอย่างต้องมีอาคารก่อน
func can_get(kind: Goods.Kind) -> bool:
	if forages and WorkSystem.WILD.has(kind):
		return true
	return not Goods.CRAFTED.has(kind) or buildings.values().any(func(b: Building) -> bool: return b.type == Goods.CRAFTED[kind])


func has_any(type: StringName) -> bool:
	return buildings.values().any(func(b: Building) -> bool: return b.type == type)


## อาคารชนิดนี้ที่ใช้งานได้
func count_of(type: StringName) -> int:
	return buildings.values().filter(func(b: Building) -> bool: return b.type == type and b.connected).size()


## บ้านที่ยกระดับถึงขั้นนี้แล้ว นับตามพื้นที่เทียบกับบ้านขนาดปกติ
func homes_of_tier(tier: int) -> int:
	var area := 0
	for building: Building in buildings.values():
		if building.type == BuildingTypes.COTTAGE and building.tier >= tier:
			area += building.area()
	return area / BuildingTypes.HOME_CELLS


## บ้านที่สร้างเสร็จแล้ว ไม่นับเต็นท์ คิดเป็นหลังขนาดปกติ
func houses() -> int:
	var area := 0
	for building: Building in buildings.values():
		if building.type == BuildingTypes.COTTAGE and not building.is_tent and building.is_done():
			area += building.area()
	return area / BuildingTypes.HOME_CELLS


## ค่ายกระดับบ้านหลังนี้ขึ้นอีกหนึ่งขั้น
func upgrade_cost_of(home: Building) -> Dictionary[int, int]:
	return BuildingTypes.home_upgrade_cost(home.area(), home.tier + 1) if home.in_quarter else BuildingTypes.upgrade_cost(home.tier + 1)


## เลเวลของเมือง (BuildingLevels) อาคารใหม่สร้างตามเลเวลนี้
func level() -> int:
	return BuildingLevels.CAMP if is_camp else BuildingLevels.VILLAGE if era == 0 else BuildingLevels.LAST


## อาคารชนิดนี้จะขึ้นเป็นเลเวลไหนถ้าสร้างตอนนี้
func build_level(type: StringName) -> int:
	return maxi(level(), BuildingLevels.VILLAGE if opened.has(type) else BuildingLevels.first(type)) if has_levels and type != BuildingTypes.COTTAGE else BuildingLevels.LAST


## บ้านหลังใหม่ในย่านเป็นบ้านไม้หรือบ้านเมือง
func home_level() -> int:
	return maxi(level(), BuildingLevels.VILLAGE) if has_levels and builds_wooden else BuildingLevels.LAST


## บ้านไม้ที่เพิ่งยกระดับหรือต่อเติมได้หน้าตาตามเลเวลของเมืองตอนนี้
func renew_home(home: Building) -> void:
	home.level = maxi(home.level, home_level())


## หลังใหม่เริ่มที่เลเวลไหน กำแพงเริ่มเป็นไม้เสมอแล้วช่างค่อยเสริมให้ทันเมือง (Uplift)
func first_build(type: StringName) -> int:
	return BuildingLevels.CAMP if type == BuildingTypes.RAMPART and has_levels else build_level(type)


## ค่าก่อสร้างตอนนี้
func price_of(type: StringName) -> Dictionary[int, int]:
	return BuildingLevels.cost(type, first_build(type))


## ค่าก่อสร้างของหลังนี้ที่เลเวลนั้น กำแพงคิดตามความยาว
func cost_of(building: Building, at_level: int) -> Dictionary[int, int]:
	return _scaled(BuildingLevels.cost(building.type, at_level), building.scale())


func raise_cost_of(building: Building) -> Dictionary[int, int]:
	return _scaled(BuildingLevels.raise_cost(building.type, building.level, building.level + 1), building.scale())


static func _scaled(cost: Dictionary[int, int], scale: float) -> Dictionary[int, int]:
	if scale != 1.0:
		for kind in cost:
			cost[kind] = ceili(cost[kind] * scale)
	return cost


## เมืองรู้จักสร้างอาคารหรือของตกแต่งแบบนี้แล้วหรือยัง
func is_known(type: StringName) -> bool:
	if is_camp and type not in BuildingLevels.IN_CAMP and type not in BuildingLevels.DECOR_IN_CAMP and type != Decor.RUIN and not Decor.GIFTS.has(type):
		return false
	return opened.has(type) or type not in BuildingTypes.DISCOVERED and BuildingTypes.ERAS.get(type, Decor.ERAS.get(type, 0)) <= era


## เปิดให้สร้างก่อนถึงยุคของมัน
func open_up(type: StringName) -> void:
	opened[type] = true
	changed.emit()


## วางทางแบบนี้ได้แล้วหรือยัง
func is_way_known(way: Streets.Way) -> bool:
	return is_simple or not has_levels or BuildingLevels.WAYS.get(way, 0) <= level()


## เกมใหม่เริ่มจากค่าย ศาลากลางเป็นกระโจม เซฟเก่าไม่เรียก
func begin_camp() -> void:
	has_levels = true
	is_camp = true
	for building: Building in buildings.values():
		building.level = build_level(building.type)
	_after_change()


func leave_camp() -> void:
	is_camp = false
	_after_change()


func set_era(new_era: int) -> void:
	era = new_era
	_courts = null
	changed.emit()


## บ้านใหญ่ยกระดับทีละหลังในสี่หลัง หลังที่ขั้นต่ำสุดก่อน
func home_to_upgrade(cell: Vector2i) -> Building:
	var home := building_at(cell)
	if home and home.is_merged():
		for part in block_of(home):
			if part.tier < home.tier:
				home = part
	return home


## บ้านทุกหลังที่รวมเป็นหลังเดียวกัน
func block_of(home: Building) -> Array[Building]:
	var parts: Array[Building] = []
	for other: Building in buildings.values():
		if other == home or (home.is_merged() and other.block == home.block):
			parts.append(other)
	return parts


## ขั้นที่มองเห็นจากภายนอก บ้านใหญ่งามเมื่อครบทั้งสี่หลัง
func tier_of(home: Building) -> int:
	return home_to_upgrade(home.origin).tier if home.type == BuildingTypes.COTTAGE else home.tier


func check_upgrade(cell: Vector2i) -> UpgradeError:
	var home := home_to_upgrade(cell)
	if home == null or home.type != BuildingTypes.COTTAGE or not home.connected or home.is_tent or home.is_burning:
		return UpgradeError.NOT_HOME
	if home.tier >= BuildingTypes.MAX_TIER:
		return UpgradeError.ALREADY_FINE
	if not buildings.values().any(func(b: Building) -> bool: return b.type == BuildingTypes.TAVERN and b.connected):
		return UpgradeError.NO_TAVERN
	if (Eras.Era.TOWN if has_levels else BuildingTypes.TIER_ERAS[home.tier + 1]) > era:
		return UpgradeError.TOO_EARLY
	if not stock.missing(upgrade_cost_of(home)).is_empty():
		return UpgradeError.CANT_AFFORD
	return UpgradeError.OK


## ยกระดับบ้านที่ช่องนี้ คืนบ้านหลังนั้น หรือ null ถ้าทำไม่ได้
func upgrade(cell: Vector2i) -> Building:
	if check_upgrade(cell) != UpgradeError.OK:
		return null
	var home := home_to_upgrade(cell)
	stock.spend(upgrade_cost_of(home))
	home.tier += 1
	renew_home(home)
	_after_change()
	return home


func to_data() -> Dictionary:
	var saved: Array[Dictionary] = []
	for building: Building in buildings.values():
		saved.append({
			"id": building.id, "type": building.type, "origin": building.origin,
			"variant": building.variant, "ready": building.ready, "turned": building.turned,
			"labor_left": building.labor_left, "tier": building.tier, "grown": building.grown,
			"extent": building.extent, "in_quarter": building.in_quarter, "kept": building.kept, "is_tent": building.is_tent, "fund": building.fund, "style": building.style, "keeper": building.keeper, "water": building.water, "is_mending": building.is_mending, "held": building.held, "is_urgent": building.is_urgent, "level": building.level, "is_rising": building.is_rising, "size": building.size, "paid": building.paid.duplicate(), "paid_coins": building.paid_coins,
		})
		if building.is_free:
			saved[-1].merge({"spot": building.spot, "heading": building.heading})
	return {"era": era, "has_levels": has_levels, "is_camp": is_camp, "is_roomy": is_roomy, "quarter": quarter.cells(), "makes_room": quarter.makes_room, "squares": quarter.squares.keys(), "is_simple": is_simple, "lanes": quarter.plan.lanes.keys() if is_simple and quarter.plan else [], "greens": quarter.plan.greens.keys() if is_simple and quarter.plan else [], "buildings": saved, "roads": road_cells(), "ways": _ways.duplicate(), "waiting": _waiting.duplicate(), "lines": lines.map(func(line: RoadLine) -> Array: return line.to_data()), "decor": _decor.duplicate(true), "next_id": _next_id, "stock": stock.to_data(),
		"yards": yards.map(func(yard: Yard) -> Dictionary: return yard.to_data()), "trails": trails.to_data(), "brooks": brooks.to_data(), "land_log": land_log.to_data()}


## สิ่งที่คำนวณได้จากตำแหน่ง เช่น การติดถนนและการรวมบ้าน ไม่ได้บันทึกแต่คิดใหม่
func load_data(data: Dictionary) -> void:
	era = data.get("era", 0)
	# เมืองที่บันทึกก่อนมีเลเวลถือว่าผ่านค่ายแล้ว อาคารเดิมไม่ถอยกลับ
	has_levels = data.get("has_levels", false)
	is_camp = data.get("is_camp", false)
	is_roomy = data.get("is_roomy", false)
	buildings.clear()
	_building_at.clear()
	_roads.clear()
	_ways.clear()
	_ways.assign(data.get("ways", {}))
	_waiting.assign(data.get("waiting", {}))
	for saved: Dictionary in data.buildings:
		var building := Building.new()
		building.id = saved.id
		building.type = saved.type
		building.origin = saved.origin
		building.size = BuildingTypes.SIZES[building.type]
		if BuildingTypes.OLD_SIZES.has(building.type):
			building.size = saved.get("size", BuildingTypes.OLD_SIZES[building.type])
		building.variant = saved.variant
		building.ready = saved.ready
		# ไฟล์ที่บันทึกก่อนมีการหมุนอาคารไม่มีค่านี้
		building.turned = saved.get("turned", -1)
		building.labor_left = saved.get("labor_left", 0.0)
		building.tier = saved.get("tier", 0)
		building.grown = saved.get("grown", 0)
		building.extent = saved.get("extent", Vector2i.ZERO)
		building.in_quarter = saved.get("in_quarter", false)
		building.kept = saved.get("kept", 0)
		building.is_tent = saved.get("is_tent", false)
		building.fund = saved.get("fund", 0)
		building.style = saved.get("style", &"")
		building.keeper = saved.get("keeper", 0)
		building.is_urgent = saved.get("is_urgent", false)
		building.level = saved.get("level", BuildingLevels.LAST)
		building.is_rising = saved.get("is_rising", false)
		building.is_mending = saved.get("is_mending", false)
		building.water = saved.get("water", 1.0)
		building.paid.assign(saved.get("paid", {}))
		building.paid_coins = saved.get("paid_coins", 0)
		building.held = saved.get("held", false)
		if building.extent:
			building.size = maxi(building.extent.x, building.extent.y)
		buildings[building.id] = building
		if saved.has("spot"):
			building.set_free(saved.spot, saved.heading)
			building.turned = saved.get("turned", -1)
		_claim(building)
	for cell: Vector2i in data.roads:
		_roads[cell] = true
	lines.clear()
	# ไฟล์ที่บันทึกก่อนมีทางที่ลากเองไม่มีค่านี้
	for saved: Array in data.get("lines", []):
		lines.append(RoadLine.from_data(saved))
	trails.load_data(data.get("trails", {}))
	brooks.load_data(data, world)
	land_log.load_data(data.get("land_log", {}))
	_decor.assign(data.get("decor", {}).duplicate(true))
	_next_id = data.next_id
	quarter.load_cells(data.get("quarter", []))
	quarter.makes_room = data.get("makes_room", false)
	for cell: Vector2i in data.get("squares", []):
		quarter.squares[cell] = true
	# บ้านในเมืองแบบนี้อยู่กับที่ ต้องรู้ก่อนคิดผัง
	stock.is_endless = data.get("is_simple", false)
	quarter.is_fixed = stock.is_endless
	if quarter.is_fixed:
		quarter.load_plan(data.lanes, data.greens)
	if is_simple != stock.is_endless:
		is_simple = stock.is_endless
	yards.clear()
	for saved: Dictionary in data.get("yards", []):
		yards.append(Yard.from_data(saved))
	_after_change(not data.has("yards"))
	stock.load_data(data.stock)


## ที่ดินเปลี่ยนรูปแล้ว คิดทุกอย่างที่ขึ้นกับพื้นใหม่
func land_reshaped() -> void:
	_after_change()


## ตอนโหลดใช้ลานตามที่บันทึก เพราะที่ว่างอาจเปลี่ยนไปหลังลานถูกเลือก
func _after_change(find_yards := true) -> void:
	version += 1
	_drawn = _cover_of(lines)
	_drop_cells.clear()
	_looks_due = true
	_streets_due = true
	if not quarter.is_empty() or quarter.plan:
		quarter.replan()
		quarter.settle()
	_rampart = null
	for building: Building in buildings.values():
		if building.type == BuildingTypes.RAMPART:
			_rampart = building
	_sites.assign(buildings.values().filter(func(building: Building) -> bool: return not building.is_done()))
	_find_wooded()
	_refresh_connections()
	_refresh_blocks()
	_refresh_capacity()
	_courts = Courts.open(self)
	if find_yards:
		yards = Neighborhoods.find_yards(self, yards)
	_courts.settle(self)
	brooks.cover(self)
	changed.emit()


## เลือกแบบที่บ้านติดกันยังไม่ใช้ เพื่อไม่ให้ซ้ำกันเป็นแถว
func _pick_variant(building: Building) -> int:
	var used: Dictionary[int, bool] = {}
	for cell in adjacent_cells(building):
		var other := building_at(cell)
		if other and other.type == BuildingTypes.COTTAGE:
			used[other.variant] = true
	for i in BuildingTypes.COTTAGE_VARIANTS:
		var variant := (building.id + i) % BuildingTypes.COTTAGE_VARIANTS
		if not used.has(variant):
			return variant
	return building.id % BuildingTypes.COTTAGE_VARIANTS


## แปลงถัดไปเป็นแบบไหน ไม่ขึ้นกับที่ที่ชี้ เว้นแต่แปลงใกล้ๆ ใช้แบบนั้นแล้ว
func _pick_homestead(building: Building) -> int:
	var first := posmod(hash(building.id * 7919), BuildingTypes.HOMESTEAD_VARIANTS)
	# รอบกว้างก่อน ถ้าใช้ครบทุกแบบแล้วขอแค่ไม่ซ้ำกับแปลงที่ติดกัน
	for reach: int in [6, 1]:
		var used: Dictionary[int, bool] = {}
		for cell in cells_in(building.footprint().grow(reach)):
			var other := building_at(cell)
			if other and other.type == BuildingTypes.HOMESTEAD:
				used[other.variant] = true
		for i in BuildingTypes.HOMESTEAD_VARIANTS:
			var variant := (first + i) % BuildingTypes.HOMESTEAD_VARIANTS
			if not used.has(variant):
				return variant
	return first


## บ้าน 4 หลังที่เรียงเป็นสี่เหลี่ยมพอดีจะรวมเป็นบ้านใหญ่ ถ้ารื้อหลังหนึ่งที่เหลือกลับเป็นบ้านเดี่ยว
## กลุ่มที่ครบก่อนได้รวมก่อน การสร้างบ้านเพิ่มจึงไม่ทำให้บ้านใหญ่เดิมเปลี่ยน
func _refresh_blocks() -> void:
	var size := BuildingTypes.SIZES[BuildingTypes.COTTAGE]
	var cottages: Dictionary[Vector2i, Building] = {}
	for building: Building in buildings.values():
		building.block = Rect2i()
		if building.in_quarter or building.is_free:
			continue
		building.facing = _facing_of(building.footprint(), building.turned)
		if building.type in BuildingTypes.PLOTS and building.turned < 0 and _roads_beside(building.footprint())[building.facing] > 0:
			# หันหาทางแล้วอยู่อย่างนั้น ทางที่มาทีหลังไม่ทำให้บ้านหมุน
			building.turned = building.facing
		if building.type == BuildingTypes.COTTAGE and building.is_done() and not building.in_quarter:
			cottages[building.origin] = building
	var groups: Array[Array] = []
	for origin in cottages:
		var group: Array[Building] = []
		for step: Vector2i in [Vector2i.ZERO, Vector2i(size, 0), Vector2i(0, size), Vector2i(size, size)]:
			if cottages.has(origin + step):
				group.append(cottages[origin + step])
		if group.size() == 4:
			groups.append(group)
	groups.sort_custom(func(a: Array, b: Array) -> bool: return _newest(a) < _newest(b))
	for group in groups:
		if group.any(func(b: Building) -> bool: return b.is_merged()):
			continue
		# หลังใดหลังหนึ่งติดถนนก็พอ เพราะเป็นบ้านหลังเดียวกันแล้ว
		var any_connected := group.any(func(b: Building) -> bool: return b.connected)
		for building: Building in group:
			building.block = Rect2i(group[0].origin, Vector2i(size, size) * 2)
			building.connected = any_connected
			building.on_road = any_connected
			building.facing = _facing_of(building.block, group[0].turned)


## หันหน้าไปด้านที่ติดถนนมากที่สุด ถ้าเท่ากันเลือกทิศใต้ก่อน
func _facing_of(rect: Rect2i, turned: int) -> int:
	if turned >= 0:
		return turned
	var roads := _roads_beside(rect)
	return roads.find(roads.max())


## ช่องทางเดินที่ติดแต่ละด้าน เรียงตาม Building.facing
func _roads_beside(rect: Rect2i) -> Array[int]:
	var roads: Array[int] = [0, 0, 0, 0]
	for i in rect.size.x:
		var x := rect.position.x + i
		var y := rect.position.y + i
		var sides: Array[Vector2i] = [Vector2i(x, rect.end.y), Vector2i(rect.end.x, y),
			Vector2i(x, rect.position.y - 1), Vector2i(rect.position.x - 1, y)]
		for side in 4:
			roads[side] += int(has_road(sides[side]))
	return roads


## ถ้าบ้านหลังเดียวทำให้ครบหลายกลุ่มพร้อมกัน กลุ่มที่อยู่บนซ้ายกว่าได้ก่อน
func _newest(group: Array) -> Vector3i:
	var id: int = group.map(func(b: Building) -> int: return b.id).max()
	return Vector3i(id, group[0].origin.y, group[0].origin.x)


## เมืองมีความจุพื้นฐานเท่าศาลากลางเสมอ คลังที่ไม่ติดถนนไม่นับ
func _refresh_capacity() -> void:
	var total := BuildingTypes.STORAGE[BuildingTypes.TOWN_HALL]
	for building: Building in buildings.values():
		if building.connected and building.type != BuildingTypes.TOWN_HALL:
			total += roundi(BuildingTypes.STORAGE.get(building.type, 0) * BuildingLevels.STORAGE[building.level])
	if is_roomy:
		total = roundi(total * BuildingTypes.ROOMY)
	if works:
		total = works.capacity()
	if total != stock.capacity:
		stock.capacity = total


## คลังหลังใหม่เก็บได้เพิ่มชนิดละเท่าไร
func room_of_new_store() -> int:
	return roundi(BuildingTypes.STORAGE[BuildingTypes.STOREHOUSE] * BuildingLevels.STORAGE[build_level(BuildingTypes.STOREHOUSE)] * (BuildingTypes.ROOMY if is_roomy else 1.0))


## ถนนที่เดินต่อถึงศาลากลาง
func main_roads(without: Dictionary[Vector2i, bool] = {}) -> Dictionary[Vector2i, bool]:
	var reached: Dictionary[Vector2i, bool] = {}
	var frontier: Array[Vector2i] = []
	for building: Building in buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			for cell in adjacent_cells(building):
				if _roads.has(cell) and not without.has(cell):
					reached[cell] = true
					frontier.append(cell)
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step in NEIGHBORS:
			var next := cell + step
			if _roads.has(next) and not reached.has(next) and not without.has(next):
				reached[next] = true
				frontier.append(next)
	return reached


func _refresh_connections() -> void:
	var reached := main_roads()
	var joined := _reached_quarter(reached)
	for building: Building in buildings.values():
		building.on_road = is_simple or _is_joined(building, reached, joined)
		building.connected = building.on_road and building.is_open()
	has_school = count_of(BuildingTypes.SCHOOL) > 0


func _is_joined(building: Building, reached: Dictionary[Vector2i, bool], joined: Dictionary[Vector2i, bool]) -> bool:
	return building.type in [BuildingTypes.TOWN_HALL, BuildingTypes.RAMPART] or joined.has(building.origin) \
		or adjacent_cells(building).any(func(cell: Vector2i) -> bool: return reached.has(cell))


## ย่านที่ติดถนนตรงไหนสักแห่งใช้ทางร่วมกันได้ทั้งย่าน
func _reached_quarter(reached: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, bool]:
	var found: Dictionary[Vector2i, bool] = {}
	var frontier: Array[Vector2i] = []
	for cell in quarter.cells():
		if NEIGHBORS.any(func(step: Vector2i) -> bool: return reached.has(cell + step)):
			found[cell] = true
			frontier.append(cell)
	while not frontier.is_empty():
		var cell: Vector2i = frontier.pop_back()
		for step in NEIGHBORS:
			if quarter.has(cell + step) and not found.has(cell + step):
				found[cell + step] = true
				frontier.append(cell + step)
	return found


## ช่องที่ติดด้านของอาคาร ไม่นับมุมทแยง
static func adjacent_cells(building: Building) -> Array[Vector2i]:
	if building.is_free:
		return building.beside()
	var cells: Array[Vector2i] = []
	var rect := building.footprint()
	for i in maxi(rect.size.x, rect.size.y):
		if i < rect.size.x:
			cells.append(Vector2i(rect.position.x + i, rect.position.y - 1))
			cells.append(Vector2i(rect.position.x + i, rect.end.y))
		if i < rect.size.y:
			cells.append(Vector2i(rect.position.x - 1, rect.position.y + i))
			cells.append(Vector2i(rect.end.x, rect.position.y + i))
	return cells
