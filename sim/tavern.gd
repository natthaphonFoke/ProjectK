class_name Tavern
extends RefCounted
## โรงเตี๊ยม: ตอนเย็นคนที่ว่างมาดื่มและคุยกัน หายเหงาและได้เพื่อนต่างบ้าน

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_TAVERN, Villager.Task.DRINK]
const OPEN := 16.0
const CLOSE := 22.5
const SEATS := 8
const SECONDS := Vector2(22.0, 40.0)
## เพิ่งไปมาไม่ถึงเท่านี้ยังไม่ไปอีก
const REST_TICKS := 3000
## ตอนดึกคนที่มาเมื่อหัวค่ำกลับมานั่งอีกแก้วได้
const LATE_REST_TICKS := 800
const CHANCE := 0.4
const BOND := 0.05

var wages: Wages
var shops: Shops
var fitness: Fitness
var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _memories: Memories
var _bonds: Bonds


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rng: RandomNumberGenerator, memories: Memories, bonds: Bonds) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rng = rng
	_memories = memories
	_bonds = bonds


func seek(villager: Villager, hour: float) -> bool:
	if hour < OPEN or hour >= CLOSE:
		return false
	var place := _nearest(villager)
	if place == null or _was_here(villager):
		return false
	var chance := CHANCE * Traits.factor(villager.traits, Traits.LONELINESS)
	if Traits.Kind.LAZY in villager.traits:
		chance *= 1.5
	if villager.mood < Memories.SAD:
		chance *= 1.5
	return _rng.randf() < chance and _sit_down(villager, place)


## ออกมานั่งตอนดึก place คือโรงเตี๊ยมที่ยังเปิดอยู่ (Shifts) คืน false ถ้าไม่มีที่หรือเพิ่งมา
func visit_late(villager: Villager, place: Building) -> bool:
	return place != null and _town.stock.amount(Goods.Kind.ALE) >= 1 and not _was_here(villager, LATE_REST_TICKS) and _sit_down(villager, place)


func _sit_down(villager: Villager, place: Building) -> bool:
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _villagers:
		if other != villager and other.task in TASKS and other.work_building == place.id:
			taken[other.work_cell] = true
	if taken.size() >= SEATS:
		return false
	for other in _villagers:
		if Shifts.is_keeping(other) and other.work_building == place.id:
			taken[other.work_cell] = true
	var seats := Town.adjacent_cells(place).filter(func(cell: Vector2i) -> bool:
		return not taken.has(cell) and _pathfinder.is_reachable(villager.cell(), cell))
	if seats.is_empty():
		return false
	villager.task = Villager.Task.GO_TO_TAVERN
	villager.work_building = place.id
	villager.work_cell = seats[_rng.randi_range(0, seats.size() - 1)]
	villager.rest_time = 0.0
	villager.walk_to(villager.work_cell, _pathfinder)
	return true


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	var place: Building = _town.buildings.get(villager.work_building)
	var is_theater := place != null and place.type == BuildingTypes.THEATER
	if villager.task == Villager.Task.GO_TO_TAVERN:
		if villager.cell() != villager.work_cell or place == null or (not is_theater and not _town.stock.spend({Goods.Kind.ALE: 1})):
			villager.drop_task()
			return
		villager.task = Villager.Task.DRINK
		if is_theater and shops != null and shops.buy_ticket(villager, place.id):
			pass
		elif wages:
			wages.buy_drink(villager)
		if fitness and not is_theater:
			fitness.pamper(villager)
		villager.work_left = _rng.randf_range(SECONDS.x, SECONDS.y)
		return
	villager.work_left -= delta
	villager.loneliness = maxf(villager.loneliness - delta / SECONDS.x, 0.0)
	if villager.work_left > 0.0:
		return
	var bond_gain := BOND * 1.4 if is_theater else BOND
	for other in guests(villager.work_building):
		if other != villager:
			_bonds.bring_closer(villager, other, bond_gain)
	_memories.record(villager, Memories.Kind.THEATER_NIGHT if is_theater else Memories.Kind.TAVERN_NIGHT)
	villager.drop_task()


## คนที่กำลังดื่มอยู่ที่โรงเตี๊ยมหรือชมการแสดงที่โรงละครนี้
func guests(building: int) -> Array[Villager]:
	return _villagers.filter(func(other: Villager) -> bool: return other.task == Villager.Task.DRINK and other.work_building == building)


func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task in TASKS and not _town.buildings.has(villager.work_building):
			villager.drop_task()


func _was_here(villager: Villager, within := REST_TICKS) -> bool:
	return villager.memories.any(func(memory: Dictionary) -> bool:
		return memory.kind in [Memories.Kind.TAVERN_NIGHT, Memories.Kind.THEATER_NIGHT] and _memories.now - memory.tick < within)


func _nearest(villager: Villager) -> Building:
	var has_ale := _town.stock.amount(Goods.Kind.ALE) >= 1
	var best: Building = null
	for building: Building in _town.buildings.values():
		var ok := building.connected and ((building.type == BuildingTypes.TAVERN and has_ale) or building.type == BuildingTypes.THEATER)
		if ok and (best == null or villager.position.distance_squared_to(building.origin) < villager.position.distance_squared_to(best.origin)):
			best = building
	return best
