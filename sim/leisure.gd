class_name Leisure
extends RefCounted
## เวลาว่างของคนที่ไม่มีงาน: ดูแลสวนหน้าบ้าน ตกปลา หรือเดินเล่นแถวบ้าน

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_REST_SPOT, Villager.Task.GARDEN, Villager.Task.FISH]
const SECONDS := Vector2(14.0, 30.0)
## ไปตกปลาได้ไกลจากตัวกี่ช่อง
const SHORE_RANGE := 14
const GARDEN_CHANCE := 0.35
const FISH_CHANCE := 0.3
## ทำงานอดิเรกครบเวลานี้จึงจำเป็นเรื่องดี
const REMEMBER_SECONDS := 10.0

var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories
var _rng: RandomNumberGenerator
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


## เรียกเมื่อได้แผนที่ใหม่ น้ำไม่เปลี่ยนระหว่างเล่น จึงหาครั้งเดียว
func map_loaded() -> void:
	_beside_water.assign(Town.cells_in(Rect2i(Vector2i.ZERO, _town.world.size)).filter(func(cell: Vector2i) -> bool:
		return _town.world.terrain_at(cell) != WorldMap.Terrain.WATER and water_beside(_town, cell) != Vector2i.ZERO))
	refresh()


## ทิศที่มีน้ำติดกับช่องนี้ ZERO ถ้าไม่มี
static func water_beside(town: Town, cell: Vector2i) -> Vector2i:
	for step in Town.NEIGHBORS:
		if town.world.in_bounds(cell + step) and town.world.terrain_at(cell + step) == WorldMap.Terrain.WATER:
			return step
	return Vector2i.ZERO


## คืน false ถ้าไม่ได้อยากทำอะไรเป็นพิเศษ
func seek(villager: Villager) -> bool:
	var roll := _rng.randf()
	if roll < GARDEN_CHANCE:
		return _go(villager, _garden_spot(villager), Villager.Task.GARDEN)
	if roll < GARDEN_CHANCE + FISH_CHANCE:
		return _go(villager, _shore_spot(villager), Villager.Task.FISH)
	return false


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	if villager.task == Villager.Task.GO_TO_REST_SPOT:
		if villager.cell() != villager.work_cell:
			villager.drop_task()
			return
		villager.task = Villager.Task.FISH if villager.work_building == 0 else Villager.Task.GARDEN
		return
	villager.work_left -= delta
	if villager.work_left <= 0.0:
		_memories.record(villager, Memories.Kind.WENT_FISHING if villager.task == Villager.Task.FISH else Memories.Kind.GARDENED)
		villager.drop_task()


## ที่ที่นั่งอยู่อาจถูกสร้างทับ
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task not in TASKS:
			continue
		var is_garden := villager.work_building != 0
		if (is_garden and not _town.buildings.has(villager.work_building)) or not _pathfinder.is_walkable(villager.work_cell):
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


## ช่องหญ้าข้างบ้านตัวเอง
func _garden_spot(villager: Villager) -> Vector2i:
	var home: Building = _town.buildings.get(villager.home)
	if home == null or home.type != BuildingTypes.COTTAGE:
		return Town.NOWHERE
	var spots := Town.adjacent_cells(home).filter(func(cell: Vector2i) -> bool:
		return _town.check_cell(cell) == Town.BuildError.OK and not _town.is_yard(cell) and _is_free(villager, cell) \
			and _pathfinder.is_reachable(villager.cell(), cell))
	return spots[_rng.randi_range(0, spots.size() - 1)] if spots else Town.NOWHERE


func _shore_spot(villager: Villager) -> Vector2i:
	var best := Town.NOWHERE
	var nearest := float(SHORE_RANGE * SHORE_RANGE)
	for cell in _shore:
		var distance := villager.position.distance_squared_to(cell)
		if distance < nearest and _is_free(villager, cell) and _pathfinder.is_reachable(villager.cell(), cell):
			nearest = distance
			best = cell
	return best


func _is_free(villager: Villager, cell: Vector2i) -> bool:
	for other in _villagers:
		if other != villager and other.task in TASKS and other.work_cell == cell:
			return false
	return true
