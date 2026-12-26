class_name Departures
extends RefCounted
## คนที่ทุกข์ใจนานเกินไปย้ายออกจากหมู่บ้าน เตือนก่อนเพื่อให้ผู้เล่นมีเวลาแก้

## ทุกข์ใจมานานจนเริ่มคิดย้ายออก
signal warned(villager: Villager)

## ต่ำกว่านี้คือทุกข์ใจ (ระดับล่างสุดของ Memories.LEVELS)
const MISERY := 0.2
const DAYS_TO_WARN := 1.0
const DAYS_TO_LEAVE := 2.5
## อารมณ์ดีขึ้นแล้วเลิกคิดเร็วกว่าตอนเริ่มคิด
const RECOVERY := 2.0
## มีเพื่อนอยู่ด้วยทำให้ตัดใจยาก
const FRIEND_SLOWS := 0.5
## หมู่บ้านที่เหลือคนน้อยเท่านี้จะไม่มีใครทิ้งไป เพื่อให้ฟื้นได้
const MIN_PEOPLE := Migration.PIONEER_POPULATION

var _world: WorldMap
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _bonds: Bonds


func _init(world: WorldMap, pathfinder: Pathfinder, villagers: Array[Villager], bonds: Bonds) -> void:
	_world = world
	_pathfinder = pathfinder
	_villagers = villagers
	_bonds = bonds


func update(villager: Villager, delta: float) -> void:
	if villager.task == Villager.Task.LEAVE:
		return
	if villager.mood >= MISERY:
		villager.misery_time = maxf(villager.misery_time - delta * RECOVERY, 0.0)
		return
	var before := villager.misery_time
	var limit := DAYS_TO_WARN * Simulation.DAY_SECONDS
	villager.misery_time += delta * (1.0 if _bonds.friends_of(villager).is_empty() else FRIEND_SLOWS)
	if before < limit and villager.misery_time >= limit:
		warned.emit(villager)


static func is_considering(villager: Villager) -> bool:
	return villager.misery_time >= DAYS_TO_WARN * Simulation.DAY_SECONDS


## ออกเดินทางตอนกลางวัน คืน false ถ้ายังไม่ถึงที่สุด หรือไม่มีทางออก
func seek_exit(villager: Villager, hour: float) -> bool:
	if villager.misery_time < DAYS_TO_LEAVE * Simulation.DAY_SECONDS or Rest.is_late(hour) or _staying() <= MIN_PEOPLE:
		return false
	var best := Town.NOWHERE
	for cell in _world.edge_cells():
		if (best == Town.NOWHERE or villager.position.distance_squared_to(cell) < villager.position.distance_squared_to(best)) \
				and _pathfinder.is_reachable(villager.cell(), cell):
			best = cell
	if best == Town.NOWHERE:
		return false
	villager.task = Villager.Task.LEAVE
	villager.work_cell = best
	villager.walk_to(best, _pathfinder)
	return true


## เรียกเมื่อกำลังย้ายออกและไม่ได้เดินอยู่ ถ้าทางขาดจะอยู่ต่อไปก่อน
func advance(villager: Villager) -> void:
	if not has_left(villager) and not villager.walk_to(villager.work_cell, _pathfinder):
		villager.drop_task()


func has_left(villager: Villager) -> bool:
	return villager.task == Villager.Task.LEAVE and villager.cell() == villager.work_cell


func _staying() -> int:
	return _villagers.filter(func(v: Villager) -> bool: return v.task != Villager.Task.LEAVE).size()
