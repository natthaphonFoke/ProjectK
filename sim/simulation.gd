class_name Simulation
extends RefCounted
## สถานะทั้งเกม เดินเวลาด้วย tick() ช่วงละ STEP วินาทีเสมอ ผลจึงเหมือนเดิมทุกเครื่อง

const STEP := 0.1
const START_VILLAGERS := 10
const START_SKILL_MAX := 3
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
var zones: WorkZones
var _work: WorkSystem
var _production: Production
var _needs: Needs
var _rng := RandomNumberGenerator.new()


func _init(map_size: Vector2i, map_seed: int) -> void:
	_rng.seed = map_seed
	world = WorldMap.new(map_size, map_seed)
	town = Town.new(world)
	town.place_building(BuildingTypes.TOWN_HALL, map_size / 2 - Vector2i.ONE)
	pathfinder = Pathfinder.new(town)
	zones = WorkZones.new(world)
	_work = WorkSystem.new(world, town, zones, pathfinder, villagers)
	_production = Production.new(town)
	_needs = Needs.new(town, pathfinder)
	town.changed.connect(_on_town_changed)
	world.terrain_changed.connect(_on_terrain_changed)
	zones.changed.connect(_work.drop_cancelled)
	for cell in pathfinder.nearest_walkable(map_size / 2 + Vector2i(3, 3), START_VILLAGERS):
		_add_villager(cell)


func tick() -> void:
	_production.tick(STEP)
	for villager in villagers:
		_needs.grow_hungry(villager, STEP)
		villager.previous_position = villager.position
		if villager.is_walking():
			villager.walk(STEP, pathfinder)
			if not villager.is_walking() and villager.task == Villager.Task.NONE:
				villager.rest_time = _rng.randf_range(REST_MIN, REST_MAX)
		elif villager.task in [Villager.Task.GO_TO_EAT, Villager.Task.EAT]:
			_needs.advance(villager, STEP)
		elif villager.task != Villager.Task.NONE:
			_work.advance(villager, STEP)
		else:
			villager.rest_time -= STEP
			if villager.rest_time <= 0.0 and not _needs.seek_food(villager) and not _work.assign(villager):
				_wander(villager)


## สั่งเก็บของในกรอบ คนที่ว่างอยู่จะเลิกเดินเล่นแล้วมาทำทันที
func mark_zone(rect: Rect2i, kind: Goods.Kind) -> void:
	zones.mark(rect, kind)
	town.stock.request(kind)
	for villager in villagers:
		if villager.task == Villager.Task.NONE:
			villager.drop_task()


func _add_villager(cell: Vector2i) -> void:
	var villager := Villager.new()
	villager.id = villagers.size() + 1
	villager.name = NAMES[villagers.size() % NAMES.size()]
	villager.position = Vector2(cell)
	villager.previous_position = villager.position
	villager.rest_time = _rng.randf_range(0.0, REST_MAX)
	villager.hunger = _rng.randf_range(0.0, 0.4)
	# ทุกคนถนัดมาหนึ่งอย่าง สลับกันไปเพื่อให้เริ่มเกมมีครบทุกทักษะ
	var talent := villager.id % Skills.Kind.size()
	villager.practice[talent] = Skills.rounds_for(_rng.randi_range(1, START_SKILL_MAX))
	villagers.append(villager)


## เดินเล่นแถวศาลากลางเมื่อไม่มีงาน
func _wander(villager: Villager) -> void:
	var offset := Vector2i(
		_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS),
		_rng.randi_range(-WANDER_RADIUS, WANDER_RADIUS))
	if not villager.walk_to(world.size / 2 + offset, pathfinder) or not villager.is_walking():
		villager.rest_time = REST_MIN


func _on_terrain_changed(cell: Vector2i) -> void:
	pathfinder.refresh_cost(town, cell)
	zones.clear(Rect2i(cell, Vector2i.ONE))
	_production.refresh()


func _on_town_changed() -> void:
	pathfinder.rebuild(town)
	for villager in villagers:
		villager.map_changed(pathfinder)
	_production.refresh()
	_work.drop_cancelled()
