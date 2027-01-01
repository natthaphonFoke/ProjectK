class_name Leisure
extends RefCounted
## เวลาว่างของคนที่ไม่มีงาน: ดูแลสวนหน้าบ้าน ตกปลา หรือเดินเล่นแถวบ้าน

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_REST_SPOT, Villager.Task.GARDEN, Villager.Task.FISH, Villager.Task.SIT]
const SECONDS := Vector2(14.0, 30.0)
## ไปตกปลาได้ไกลจากตัวกี่ช่อง
const SHORE_RANGE := 14
const GARDEN_CHANCE := 0.35
const FISH_CHANCE := 0.3
## ไปนั่งริมน้ำพุได้ไกลจากตัวกี่ช่อง
const FOUNTAIN_CHANCE := 0.25
const FOUNTAIN_RANGE := 16.0
const SEAT_RANGE := 12.0
## ที่ข้างคนกำลังตกปลาอยู่ดีกว่าที่ว่างลำพังเท่ากับใกล้ขึ้นเท่านี้ (ช่อง) เพื่อนดีกว่าคนอื่น
const BESIDE := 5.0
const BESIDE_FRIEND := 10.0
const CHAT_DISTANCE := 3.0
## ทำงานอดิเรกครบเวลานี้จึงจำเป็นเรื่องดี
const REMEMBER_SECONDS := 10.0

var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories
var _rng: RandomNumberGenerator
## ตั้งแล้วคนชอบไปตกปลาข้างเพื่อน
var bonds: Bonds
## ช่องริมน้ำที่ยืนตกปลาได้ คิดครั้งเดียวต่อการเปลี่ยนเมือง
var _shore: Array[Vector2i] = []
var _beside_water: Array[Vector2i] = []


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], memories: Memories, rng: RandomNumberGenerator) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories
	_rng = rng


## เรียกเมื่อเมืองเปลี่ยน
func refresh() -> void:
	_shore.assign(_beside_water.filter(func(cell: Vector2i) -> bool:
		return _pathfinder.is_walkable(cell) and not _town.has_road(cell)))
	# ปลายท่าเรือก็ตกปลาได้
	var kinds := _town.street_kinds()
	for cell in kinds:
		if kinds[cell] == Streets.Kind.PIER and water_beside(_town, cell) != Vector2i.ZERO:
			_shore.append(cell)


## เรียกเมื่อได้แผนที่ใหม่หรือผู้เล่นปรับที่ดิน นอกจากนั้นน้ำไม่เปลี่ยน
func map_loaded() -> void:
	# โลกใบใหญ่ยังไม่มีคนมาตกปลา
	if _town.world.is_vast():
		return
	_beside_water.assign(Town.cells_in(Rect2i(Vector2i.ZERO, _town.world.size)).filter(func(cell: Vector2i) -> bool:
		# ดูแค่แผนที่ ไม่ดูสะพาน เมืองที่โหลดมาจึงได้รายการเดียวกัน
		return _town.world.is_plain(cell) and Town.NEIGHBORS.any(func(step: Vector2i) -> bool: return _town.world.is_water(cell + step))))
	refresh()


## ที่ดินบางช่องเปลี่ยน ส่วนใหญ่ไม่แตะริมน้ำ ลำดับในรายการต้องเหมือนตอนโหลดใหม่เสมอ
func land_changed(cells: Array[Vector2i]) -> void:
	if cells.any(Water.is_by_water.bind(_town.world)):
		map_loaded()


## ทิศที่มีน้ำติดกับช่องนี้ ZERO ถ้าไม่มี
static func water_beside(town: Town, cell: Vector2i) -> Vector2i:
	for step in Town.NEIGHBORS:
		if town.is_open_water(cell + step):
			return step
	return Vector2i.ZERO


## คืน false ถ้าไม่ได้อยากทำอะไรเป็นพิเศษ
func seek(villager: Villager) -> bool:
	var roll := _rng.randf()
	if roll < GARDEN_CHANCE:
		return _go(villager, _garden_spot(villager), Villager.Task.GARDEN)
	if roll < GARDEN_CHANCE + FISH_CHANCE:
		return _go(villager, _shore_spot(villager), Villager.Task.FISH)
	if roll < GARDEN_CHANCE + FISH_CHANCE + FOUNTAIN_CHANCE:
		return _go_to_seat(villager) or _go_to_fountain(villager)
	return false


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	if villager.task == Villager.Task.GO_TO_REST_SPOT:
		if villager.cell() != villager.work_cell:
			villager.drop_task()
			return
		if villager.work_building == 0:
			# ระหว่างเดินมา ม้านั่งอาจหาย หรือน้ำอาจถูกถม
			if _town.is_bench(villager.work_cell):
				villager.task = Villager.Task.SIT
			elif water_beside(_town, villager.work_cell) != Vector2i.ZERO:
				villager.task = Villager.Task.FISH
			else:
				villager.drop_task()
		elif _town.buildings.has(villager.work_building) and _town.buildings[villager.work_building].type == BuildingTypes.FOUNTAIN:
			villager.task = Villager.Task.SIT
		else:
			villager.task = Villager.Task.GARDEN
		return
	villager.work_left -= delta
	if villager.work_left <= 0.0:
		_memories.record(villager, Memories.Kind.WENT_FISHING if villager.task == Villager.Task.FISH
			else Memories.Kind.SAT_ON_BENCH if villager.task == Villager.Task.SIT and villager.work_building == 0
			else Memories.Kind.SAT_BY_FOUNTAIN if villager.task == Villager.Task.SIT else Memories.Kind.GARDENED)
		villager.drop_task()


## ที่ที่นั่งอยู่อาจถูกสร้างทับ หรือน้ำที่ตกปลาอยู่อาจถูกถม
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task not in TASKS:
			continue
		var is_garden := villager.work_building != 0
		if villager.task == Villager.Task.SIT and not is_garden and not _town.is_bench(villager.work_cell):
			villager.drop_task()
		elif villager.task == Villager.Task.FISH and water_beside(_town, villager.work_cell) == Vector2i.ZERO:
			villager.drop_task()
		elif (is_garden and not _town.buildings.has(villager.work_building)) or not _pathfinder.is_walkable(villager.work_cell):
			villager.drop_task()


func _go(villager: Villager, spot: Vector2i, task: Villager.Task) -> bool:
	if spot == Town.NOWHERE:
		return false
	villager.task = Villager.Task.GO_TO_REST_SPOT
	villager.work_cell = spot
	villager.work_building = villager.home if task == Villager.Task.GARDEN else 0
	villager.work_left = _rng.randf_range(SECONDS.x, SECONDS.y)
	villager.rest_time = 0.0
	villager.walk_to(spot, _pathfinder)
	return true


func _go_to_seat(villager: Villager) -> bool:
	var seats := _town.seats().filter(func(cell: Vector2i) -> bool:
		return villager.position.distance_to(cell) < SEAT_RANGE \
			and _is_free(villager, cell) and _pathfinder.is_reachable(villager.cell(), cell))
	return not seats.is_empty() and _go(villager, seats[_rng.randi_range(0, seats.size() - 1)], Villager.Task.SIT)


func _go_to_fountain(villager: Villager) -> bool:
	for building: Building in _town.buildings.values():
		if building.type != BuildingTypes.FOUNTAIN or not building.connected or villager.position.distance_to(building.origin) > FOUNTAIN_RANGE:
			continue
		var spots := Town.adjacent_cells(building).filter(func(cell: Vector2i) -> bool:
			return _is_free(villager, cell) and _pathfinder.is_reachable(villager.cell(), cell))
		if spots and _go(villager, spots[_rng.randi_range(0, spots.size() - 1)], Villager.Task.SIT):
			villager.work_building = building.id
			return true
	return false


## ช่องหญ้าข้างบ้านตัวเอง
func _garden_spot(villager: Villager) -> Vector2i:
	var home: Building = _town.buildings.get(villager.home)
	if home == null or home.type != BuildingTypes.COTTAGE or _town.has_plain_homes:
		return Town.NOWHERE
	var spots := Town.adjacent_cells(home).filter(func(cell: Vector2i) -> bool:
		return _town.check_cell(cell) == Town.BuildError.OK and not _town.is_yard(cell) and _is_free(villager, cell) \
			and _pathfinder.is_reachable(villager.cell(), cell))
	return spots[_rng.randi_range(0, spots.size() - 1)] if spots else Town.NOWHERE


func _shore_spot(villager: Villager) -> Vector2i:
	if bonds and bonds.is_social:
		return _shore_beside(villager)
	var best := Town.NOWHERE
	var nearest := float(SHORE_RANGE * SHORE_RANGE)
	for cell in _shore:
		var distance := villager.position.distance_squared_to(cell)
		if distance < nearest and _is_free(villager, cell) and _pathfinder.is_reachable(villager.cell(), cell):
			nearest = distance
			best = cell
	return best


## ริมน้ำใกล้ตัว เห็นคนตกปลาอยู่ก็ไปนั่งข้างๆ แต่ไม่ไปหาคนที่ไม่ถูกกัน
func _shore_beside(villager: Villager) -> Vector2i:
	var pull: Dictionary[Vector2i, float] = {}
	for other in _villagers:
		if other == villager or not (other.task == Villager.Task.FISH or (other.task == Villager.Task.GO_TO_REST_SPOT and other.work_building == 0)):
			continue
		var bond := bonds.between(villager, other)
		pull[other.work_cell] = -BESIDE if bond <= Bonds.RIVAL else BESIDE_FRIEND if bond >= Bonds.FRIEND else BESIDE
	var best := Town.NOWHERE
	var least := float(SHORE_RANGE)
	for cell in _shore:
		var far := villager.position.distance_to(cell)
		if far >= SHORE_RANGE or pull.has(cell) or _town.decor_at(cell) != &"":
			continue
		var most := 0.0
		for spot in pull:
			if Vector2(spot).distance_to(cell) <= CHAT_DISTANCE and absf(pull[spot]) > absf(most):
				most = pull[spot]
		if far - most < least and _is_free(villager, cell) and _pathfinder.is_reachable(villager.cell(), cell):
			least = far - most
			best = cell
	return best


func _is_free(villager: Villager, cell: Vector2i) -> bool:
	for other in _villagers:
		if other != villager and other.task in TASKS and other.work_cell == cell:
			return false
	return true
