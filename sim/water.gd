class_name Water
extends RefCounted
## น้ำใช้ในบ้าน แต่ละหลังมีโอ่งน้ำ (Building.water) คนในบ้านหาบถังไปตักที่บ่อหรือลำธารใกล้บ้านวันละไม่กี่เที่ยว
## บ้านที่ไม่มีแหล่งน้ำใกล้พอไม่มีน้ำใช้ คนในบ้านไม่พอใจ และขึ้นไอคอนเหนือหลังคา (Lacks)

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_WATER, Villager.Task.DRAW_WATER, Villager.Task.BRING_WATER]
## บ้านห่างแม่น้ำ ลำธาร หรือบึงได้กี่ช่อง และห่างบ่อหรือน้ำพุได้กี่ช่อง
const BANK_REACH := 6.0
const WELL_REACH := 8.0
## บ่อของศาลากลางอยู่ห่างผนังไม่เกินกี่ช่อง
const WELL_OUT := 3
## หนึ่งคนใช้น้ำวันละกี่ส่วนของโอ่ง และหาบหนึ่งเที่ยวเติมได้กี่ส่วน
const USED_A_DAY := 0.4
const BUCKETS := 0.34
const DRAW_SECONDS := 3.0
const FROM_HOUR := 6.0
const UNTIL_HOUR := 20.0
## อยู่ไกลบ้านกว่านี้ไม่ย้อนมาตักน้ำ ถ้าโอ่งยังไม่เกือบแห้ง
const NOT_FAR := 22.0
const NEARLY_DRY := 0.2
const USE_TICKS := 50
const LACK_EFFECT := -0.08
## น้ำระดับทะเลที่กว้างเกินส่วนนี้ของพื้นที่รอบๆ คือทะเล น้ำเค็ม
const WIDE_OPEN := 0.5
const TRIES := 6
## บ่อเดียวใช้ได้หลายหลัง ละแวกเดียวกันจึงเตือนหลังเดียว
const TELL_APART := 7.0
## ที่ตักน้ำที่น้ำเสียเหมือนไกลออกไปอีกเท่านี้
const FOUL_FAR := 100.0

## บ่อข้างศาลากลาง มีมาแต่แรก ย้ายไปช่องว่างอื่นเองถ้าถูกสร้างทับ Town.NOWHERE ถ้ารอบศาลากลางเต็มหมด
var hall_well := Town.NOWHERE
## ตั้งโดย Simulation น้ำเสียตักเป็นที่สุดท้าย
var pollution: Pollution
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rest: Rest
## ช่องริมน้ำจืด และจุดในน้ำที่หันไปหา คิดครั้งเดียวต่อแผนที่
var _banks: Dictionary[Vector2i, Vector2] = {}
## ช่องที่ยืนตักน้ำได้ตอนนี้: จุดที่หันหา (x, y) และใช้ได้ไกลกี่ช่อง (z)
var _spots: Dictionary[Vector2i, Vector3] = {}
## ที่ตักน้ำของแต่ละหลัง ใกล้สุดก่อน คิดเมื่อมีคนถาม
var _near: Dictionary[int, Array] = {}


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rest: Rest) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rest = rest


## เรียกเมื่อได้แผนที่ใหม่หรือผู้เล่นปรับที่ดิน
func land_changed(cells: Array[Vector2i]) -> void:
	if cells.any(is_by_water.bind(_town.world)):
		map_loaded()


static func is_by_water(cell: Vector2i, world: WorldMap) -> bool:
	return world.is_water(cell) or Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return world.is_water(cell + step))


func map_loaded() -> void:
	_banks.clear()
	var world := _town.world
	# โลกใบใหญ่ยังไม่มีคนมาตักน้ำ
	if world.is_vast():
		return
	var sea := _sea_of(world)
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, world.size)):
		if not world.is_plain(cell):
			continue
		for step in Town.NEIGHBORS:
			if world.is_water(cell + step) and not sea.has(cell + step):
				_banks[cell] = Vector2(cell + step)
				break
	refresh()


## เรียกเมื่อเมืองเปลี่ยน
func refresh() -> void:
	_spots.clear()
	_near.clear()
	for cell in _banks:
		if _town.is_open_water(Vector2i(_banks[cell])):
			_add(cell, _banks[cell], BANK_REACH)
	for brook in _town.brooks.all:
		for i in brook.points.size():
			if not brook.covered[i]:
				var at := Vector2i(brook.points[i].round())
				for cell: Vector2i in [at] + Town.NEIGHBORS.map(func(step: Vector2i) -> Vector2i: return at + step):
					_add(cell, brook.points[i], BANK_REACH)
	for cell in _town.decor_cells():
		if _town.decor_at(cell) == Decor.WELL:
			_add_around(cell, _town.decor_spot(cell))
	for court in _town.courts().courts:
		if court.feature in [Courts.Feature.WELL, Courts.Feature.FOUNTAIN]:
			_add_around(court.heart, Vector2(court.heart))
	for building: Building in _town.buildings.values():
		if building.type == BuildingTypes.TOWN_HALL:
			hall_well = _well_beside(building) if _town.arranges_itself else Town.NOWHERE
			if hall_well != Town.NOWHERE:
				_add_around(hall_well, Vector2(hall_well))
		elif building.type == BuildingTypes.FOUNTAIN and building.is_open():
			for cell in Town.adjacent_cells(building):
				_add(cell, building.middle(), WELL_REACH)


## น้ำในโอ่งลดลงตามจำนวนคนที่อยู่บ้านนั้น
func tick(ticks: int) -> void:
	if ticks % USE_TICKS:
		return
	for villager in _villagers:
		var home: Building = _town.buildings.get(villager.home)
		if home and home.type == BuildingTypes.COTTAGE:
			home.water = maxf(home.water - USED_A_DAY * USE_TICKS * Simulation.STEP / Simulation.DAY_SECONDS, 0.0)


## ไปตักน้ำเข้าบ้าน บ้านละคนเดียวในแต่ละครั้ง คืน false ถ้ายังไม่ต้องหรือไม่มีที่ให้ตัก
func seek(villager: Villager, hour: float) -> bool:
	var home: Building = _town.buildings.get(villager.home)
	if home == null or home.type != BuildingTypes.COTTAGE or home.water > 1.0 - BUCKETS or hour < FROM_HOUR or hour >= UNTIL_HOUR:
		return false
	if home.water > NEARLY_DRY and villager.position.distance_to(home.middle()) > NOT_FAR:
		return false
	if _villagers.any(func(other: Villager) -> bool: return other != villager and other.home == home.id and other.task in TASKS):
		return false
	var tries := 0
	for spot: Vector2i in _spots_of(home):
		if not _pathfinder.is_reachable(villager.cell(), spot) or _is_taken(spot):
			continue
		villager.task = Villager.Task.GO_TO_WATER
		villager.work_cell = spot
		villager.work_building = home.id
		villager.work_left = DRAW_SECONDS
		villager.rest_time = 0.0
		if villager.walk_to(spot, _pathfinder):
			return true
		villager.drop_task()
		tries += 1
		if tries >= TRIES:
			break
	return false


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	match villager.task:
		Villager.Task.GO_TO_WATER:
			if villager.cell() == villager.work_cell and _spots.has(villager.work_cell):
				villager.task = Villager.Task.DRAW_WATER
			else:
				villager.drop_task()
		Villager.Task.DRAW_WATER:
			villager.work_left -= delta
			if villager.work_left > 0.0:
				return
			var door := _rest.door_of(villager)
			if door == Town.NOWHERE:
				villager.drop_task()
				return
			villager.task = Villager.Task.BRING_WATER
			villager.work_cell = door
			villager.walk_to(door, _pathfinder)
		Villager.Task.BRING_WATER:
			if villager.cell() == villager.work_cell and villager.home == villager.work_building:
				var home := _town.buildings[villager.home]
				home.water = minf(home.water + BUCKETS, 1.0)
			villager.drop_task()


## บ้านหรือบ่ออาจหายไประหว่างทาง
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task not in TASKS:
			continue
		var is_home := villager.home == villager.work_building and _town.buildings.has(villager.home)
		if not is_home or not _pathfinder.is_walkable(villager.work_cell) or (villager.task != Villager.Task.BRING_WATER and not _spots.has(villager.work_cell)):
			villager.drop_task()


## บ้านหลังนี้ไม่มีที่ตักน้ำใกล้พอ
func is_short(home: int) -> bool:
	var building: Building = _town.buildings.get(home)
	return building != null and building.type == BuildingTypes.COTTAGE and building.is_open() and _spots_of(building).is_empty()


## จุดในน้ำที่บ้านนี้ใช้ตัก Town.NOWHERE ถ้าไม่มี
func source_for(home: int) -> Vector2:
	var building: Building = _town.buildings.get(home)
	if building == null or building.type != BuildingTypes.COTTAGE or not building.is_open() or _spots_of(building).is_empty():
		return Vector2(Town.NOWHERE)
	return looks_at(_spots_of(building)[0])


## จุดในน้ำที่คนตักหันหา
func looks_at(cell: Vector2i) -> Vector2:
	var spot: Vector3 = _spots.get(cell, Vector3(cell.x, cell.y + 1.0, 0))
	return Vector2(spot.x, spot.y)


## บ้านที่จะปลูกตรงนี้ยังไม่มีที่ตักน้ำใกล้พอ
func is_dry(area: Rect2i) -> bool:
	for cell in Town.cells_in(area.grow(ceili(WELL_REACH))):
		if _spots.has(cell) and Vector2(cell).distance_to(Vector2(cell.clamp(area.position, area.end - Vector2i.ONE))) <= _spots[cell].z:
			return false
	return true


## บ้านที่จะเริ่มมีน้ำใช้ถ้าขุดบ่อตรงนี้
func homes_helped(cell: Vector2i) -> Array[Building]:
	var helped: Array[Building] = []
	for house: Building in _town.buildings.values():
		if is_short(house.id) and gap(house, cell) <= WELL_REACH:
			helped.append(house)
	return helped


## ห่างจากผนังบ้านกี่ช่อง
static func gap(home: Building, cell: Vector2i) -> float:
	var rect := home.footprint()
	return Vector2(cell).distance_to(Vector2(cell.clamp(rect.position, rect.end - Vector2i.ONE)))


## ที่ตักน้ำที่เดินจากบ้านไปถึง ใกล้สุดก่อน
func _spots_of(home: Building) -> Array:
	if _near.has(home.id):
		return _near[home.id]
	var doors := Town.adjacent_cells(home).filter(_pathfinder.is_walkable)
	var found: Array[Vector3] = []
	for cell in Town.cells_in(home.footprint().grow(ceili(WELL_REACH))):
		if not _spots.has(cell):
			continue
		var far := gap(home, cell)
		if far <= _spots[cell].z and doors.any(func(door: Vector2i) -> bool: return _pathfinder.is_reachable(door, cell)):
			found.append(Vector3(far + (FOUL_FAR if pollution and pollution.is_foul(looks_at(cell)) else 0.0), cell.x, cell.y))
	found.sort()
	_near[home.id] = found.map(func(spot: Vector3) -> Vector2i: return Vector2i(int(spot.y), int(spot.z)))
	return _near[home.id]


## แหล่งน้ำที่ใกล้จุดนี้ที่สุด Town.NOWHERE ถ้าไม่มีเลย
func nearest_to(point: Vector2) -> Vector2:
	var best := Vector2(Town.NOWHERE)
	var least := INF
	for spot: Vector3 in _spots.values():
		var gap_to := Vector2(spot.x, spot.y).distance_squared_to(point)
		if gap_to < least:
			least = gap_to
			best = Vector2(spot.x, spot.y)
	return best


## บ่อของศาลากลาง เว้นจากผนังอย่างน้อยหนึ่งช่อง เลือกที่โล่งรอบตัวและใกล้ถนน ไม่มีที่แบบนั้นจึงอยู่ติดผนัง
func _well_beside(hall: Building) -> Vector2i:
	var beside := Town.adjacent_cells(hall)
	var best := Town.NOWHERE
	var least := INF
	for cell in Town.cells_in(hall.footprint().grow(WELL_OUT)) + beside:
		if hall.footprint().has_point(cell) or not _is_free_for_well(cell):
			continue
		# ใกล้ถนนคนเดินมาตักสะดวก แต่ไม่ชิดถนน
		var by_road := Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)).any(_town.has_road)
		var score := crowding(_town, cell) + (20.0 if cell in beside else 0.0) - (1.5 if by_road else 0.0) + Vector2(cell).distance_to(hall.middle()) * 0.4 + absi(hash(cell)) % 100 / 400.0
		if score < least:
			least = score
			best = cell
	return best


func _is_free_for_well(cell: Vector2i) -> bool:
	return _town.check_cell(cell) == Town.BuildError.OK and not _town.quarter.has(cell) \
		and not _town.yards.any(func(yard: Yard) -> bool: return yard.cell == cell or cell in yard.seats()) \
		and not _town.courts().courts.any(func(court: Courts.Court) -> bool: return cell in court.cells)


## รอบช่องนี้อึดอัดแค่ไหน ผนังกับหน้าผานับมากกว่าของตกแต่ง 0 คือโล่งทุกด้าน
static func crowding(town: Town, cell: Vector2i) -> float:
	var total := 0.0
	for near in Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(1)):
		if near == cell:
			continue
		if town.building_at(near) or not town.world.in_bounds(near) or town.world.terrain_at(near) in [WorldMap.Terrain.CLIFF, WorldMap.Terrain.ROCK]:
			total += 3.0
		elif town.decor_at(near) != &"" or town.is_bench(near):
			total += 2.0
		elif town.world.terrain_at(near) == WorldMap.Terrain.FOREST:
			total += 0.5
	return total


func _is_taken(spot: Vector2i) -> bool:
	return _villagers.any(func(other: Villager) -> bool:
		return other.work_cell == spot and other.task in [Villager.Task.GO_TO_WATER, Villager.Task.DRAW_WATER])


func _add(cell: Vector2i, water: Vector2, reach: float) -> void:
	if _pathfinder.is_walkable(cell) and (not _spots.has(cell) or _spots[cell].z < reach):
		_spots[cell] = Vector3(water.x, water.y, reach)


func _add_around(cell: Vector2i, water: Vector2) -> void:
	for step in Town.NEIGHBORS:
		_add(cell + step, water, WELL_REACH)


## ช่องน้ำเค็ม: น้ำระดับทะเลที่ต่อถึงขอบแผนที่และเปิดกว้าง แม่น้ำที่ไหลลงทะเลยังเป็นน้ำจืด
static func _sea_of(world: WorldMap) -> Dictionary[Vector2i, bool]:
	var joined: Dictionary[Vector2i, bool] = {}
	var edge: Array[Vector2i] = []
	for cell in world.edge_cells():
		if world.is_water(cell) and world.level_at(cell) == 0:
			joined[cell] = true
			edge.append(cell)
	while not edge.is_empty():
		var cell: Vector2i = edge.pop_back()
		for step in Town.NEIGHBORS:
			var next := cell + step
			if world.is_water(next) and world.level_at(next) == 0 and not joined.has(next):
				joined[next] = true
				edge.append(next)
	var sea: Dictionary[Vector2i, bool] = {}
	for cell in joined:
		var wet := 0
		for step: Vector2i in Town.cells_in(Rect2i(-2, -2, 5, 5)):
			wet += int(not world.in_bounds(cell + step * 2) or world.is_water(cell + step * 2))
		if wet >= 25 * WIDE_OPEN:
			sea[cell] = true
	return sea
