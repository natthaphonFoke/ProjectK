class_name Simulation
extends RefCounted
## สถานะทั้งเกม เดินเวลาด้วย tick() ช่วงละ STEP วินาทีเสมอ ผลจึงเหมือนเดิมทุกเครื่อง

const STEP := 0.1
const START_VILLAGERS := 10
const WANDER_RADIUS := 9
const REST_MIN := 1.0
const REST_MAX := 4.0
const NAMES: Array[String] = [
	"บุญ", "แก้ว", "ทองดี", "มะลิ", "สิงห์", "จันทร์", "เพชร", "ดาว", "ขาม", "พิกุล",
]

var world: WorldMap
var town: Town
var pathfinder: Pathfinder
var villagers: Array[Villager] = []
var _rng := RandomNumberGenerator.new()


func _init(map_size: Vector2i, map_seed: int) -> void:
	_rng.seed = map_seed
	world = WorldMap.new(map_size, map_seed)
	town = Town.new(world)
	town.place_building(BuildingTypes.TOWN_HALL, map_size / 2 - Vector2i.ONE)
	pathfinder = Pathfinder.new(town)
	town.changed.connect(_on_town_changed)
	for cell in pathfinder.nearest_walkable(map_size / 2 + Vector2i(3, 3), START_VILLAGERS):
		_add_villager(cell)


func tick() -> void:
	for villager in villagers:
		villager.previous_position = villager.position
		if villager.is_walking():
			villager.walk(STEP, pathfinder)
			if not villager.is_walking():
				villager.rest_time = _rng.randf_range(REST_MIN, REST_MAX)
		else:
			villager.rest_time -= STEP
			if villager.rest_time <= 0.0:
				_wander(villager)


func _add_villager(cell: Vector2i) -> void:
	var villager := Villager.new()
	villager.id = villagers.size() + 1
	villager.name = NAMES[villagers.size() % NAMES.size()]
	villager.position = Vector2(cell)
	villager.previous_position = villager.position
	villager.rest_time = _rng.randf_range(0.0, REST_MAX)
	villagers.append(villager)


## เดินเล่นแถวศาลากลาง ใช้ไปก่อนจนกว่าจะมีระบบงาน
func _wander(villager: Villager) -> void:
	var offset := Vector2i(
		_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS),
		_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS))
	if not villager.walk_to(world.size / 2 + offset, pathfinder) or not villager.is_walking():
		villager.rest_time = REST_MIN


func _on_town_changed() -> void:
	pathfinder.rebuild(town)
	for villager in villagers:
		villager.map_changed(pathfinder)
