class_name Watch
extends RefCounted
## ยามกลางคืน: อาสากันเองคืนละคนหรือมากกว่า เดินตรวจตามถนน เหนื่อยแล้วคนอื่นมาเปลี่ยนเวร

## หมู่บ้านเล็กกว่านี้ยังไม่จัดยาม
const MIN_PEOPLE := 6
## ยามหนึ่งคนต่อคนกี่คน
const PEOPLE_PER_GUARD := 25
## เหนื่อยหรือหิวเกินนี้ไม่เริ่มเวร
const FRESH := 0.9
const PAUSE_MIN := 2.0
const PAUSE_MAX := 6.0
const CHECK_TICKS := 10
## เดินตรวจช้ากว่าเดินไปทำงาน
const PACE := 0.45
## ตรวจครั้งละไม่ไกลเกินกี่ช่อง
const STROLL := 10.0

var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _rng: RandomNumberGenerator
var _memories: Memories


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], rng: RandomNumberGenerator,
		memories: Memories) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_rng = rng
	_memories = memories


func guards() -> int:
	return _villagers.filter(func(v: Villager) -> bool: return v.task == Villager.Task.WATCH).size()


## จัดคนให้พอทั้งคืน ถ้าไม่มีใครว่างจะปลุกคนที่นอนมาแล้วมากที่สุด
func fill(hour: float) -> void:
	if not Rest.is_late(hour) or _villagers.size() < MIN_PEOPLE:
		return
	var hired := _villagers.filter(func(v: Villager) -> bool: return v.post == BuildingTypes.GUARD_HALL).size()
	for i in ceili(float(_villagers.size()) / PEOPLE_PER_GUARD) + hired - guards():
		var best: Villager = null
		for villager in _villagers:
			if _can_guard(villager) and (best == null or _willingness(villager) > _willingness(best)):
				best = villager
		if best == null:
			return
		best.drop_task()
		best.task = Villager.Task.WATCH


## เรียกทุก tick เมื่อเฝ้ายามและไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float, hour: float) -> void:
	if not Rest.is_late(hour) or villager.tiredness >= 1.0 or villager.hunger >= Needs.HUNGRY:
		_memories.record(villager, Memories.Kind.KEPT_WATCH)
		villager.served += float(villager.post == BuildingTypes.GUARD_HALL)
		villager.drop_task()
		return
	villager.rest_time -= delta
	if villager.rest_time > 0.0:
		return
	villager.rest_time = _rng.randf_range(PAUSE_MIN, PAUSE_MAX)
	var near := _town.road_cells().filter(func(cell: Vector2i) -> bool:
		return villager.position.distance_to(cell) <= STROLL and _pathfinder.is_reachable(villager.cell(), cell))
	if near.is_empty():
		# อยู่ไกลถนน กลับมาที่ศาลากลางก่อน
		near = _town.hall_cells().filter(func(cell: Vector2i) -> bool: return _pathfinder.is_reachable(villager.cell(), cell))
	if not near.is_empty():
		villager.walk_to(near[_rng.randi_range(0, near.size() - 1)], _pathfinder)


func _can_guard(villager: Villager) -> bool:
	return Traits.Kind.TIMID not in villager.traits and villager.carried == 0 and (villager.shift == Villager.Shift.DAY or Shifts.is_guard(villager)) \
		and villager.tiredness < FRESH and villager.hunger < Needs.HUNGRY \
		and villager.task in [Villager.Task.NONE, Villager.Task.GATHERED, Villager.Task.GO_TO_BED, Villager.Task.SLEEP]


func _willingness(villager: Villager) -> float:
	return (5.0 if villager.post == BuildingTypes.GUARD_HALL else 0.0) + (1.0 if Traits.Kind.BRAVE in villager.traits else 0.0) - villager.tiredness
