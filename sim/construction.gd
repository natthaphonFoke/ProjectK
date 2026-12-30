class_name Construction
extends RefCounted
## ไซต์ก่อสร้าง: ผู้เล่นวางอาคารแล้วชาวบ้านต้องมาช่วยกันสร้างจึงจะใช้ได้

signal finished(building: Building)

const TASKS: Array[Villager.Task] = [Villager.Task.GO_TO_BUILD, Villager.Task.BUILD]
const MAX_BUILDERS := 4
## อาคารใหญ่มีที่ให้คนช่วยมากขึ้น หนึ่งคนต่อที่ดินเท่านี้ช่อง
const CELLS_PER_BUILDER := 3
## คนที่ไปก่อสร้างพร้อมกันได้ไม่เกินสัดส่วนนี้ของหมู่บ้าน
const MAX_SHARE := 0.5
## ก่อสร้างนานเท่านี้นับเป็นงานหนึ่งรอบ
const LABOR_SECONDS := 30.0
## เรื่องด่วนเหมือนอยู่ใกล้กว่าที่เป็นจริง คนจึงไปก่อน
const URGENT := 0.02

var _town: Town
var _pathfinder: Pathfinder
var _villagers: Array[Villager]
var _memories: Memories


func _init(town: Town, pathfinder: Pathfinder, villagers: Array[Villager], memories: Memories) -> void:
	_town = town
	_pathfinder = pathfinder
	_villagers = villagers
	_memories = memories


## ไปช่วยสร้างหลังที่ใกล้ที่สุด คืน false ถ้าไม่มีไซต์ที่ต้องการคน
func seek(villager: Villager) -> bool:
	if not _town.has_sites():
		return false
	var builders: Dictionary[int, int] = {}
	var taken: Dictionary[Vector2i, bool] = {}
	var total := 0
	for other in _villagers:
		if other.task in TASKS and other != villager:
			builders[other.work_building] = builders.get(other.work_building, 0) + 1
			taken[other.work_cell] = true
			total += 1
	if total >= maxi(roundi(_villagers.size() * MAX_SHARE), 1):
		return false
	var best: Building = null
	var spot := Town.NOWHERE
	var nearest := INF
	for site in _town.sites():
		if builders.get(site.id, 0) >= crew_of(site) or _town.is_wooded(site):
			continue
		for cell in Town.adjacent_cells(site):
			var distance := villager.position.distance_squared_to(cell) * (URGENT if site.is_urgent else 1.0)
			if distance < nearest and not taken.has(cell) and _pathfinder.is_reachable(villager.cell(), cell):
				nearest = distance
				best = site
				spot = cell
	if best == null:
		return false
	villager.task = Villager.Task.GO_TO_BUILD
	villager.reason = Villager.Reason.BUILDING
	villager.work_building = best.id
	villager.work_cell = spot
	villager.rest_time = 0.0
	villager.walk_to(spot, _pathfinder)
	return true


static func crew_of(site: Building) -> int:
	return maxi(site.area() / CELLS_PER_BUILDER, MAX_BUILDERS)


## เรียกทุก tick เมื่อไม่ได้กำลังเดิน
func advance(villager: Villager, delta: float) -> void:
	var site: Building = _town.buildings.get(villager.work_building)
	if site == null or site.is_done():
		villager.drop_task()
		return
	if villager.cell() != villager.work_cell:
		if not villager.walk_to(villager.work_cell, _pathfinder):
			villager.drop_task()
		return
	villager.task = Villager.Task.BUILD
	site.labor_left -= delta * WorkSystem.effort(villager)
	villager.labor += delta / LABOR_SECONDS
	if not site.is_done():
		return
	for other in _villagers:
		if other.work_building == site.id and other.task in TASKS:
			if other.task == Villager.Task.BUILD:
				_memories.record(other, Memories.Kind.BUILT, BuildingTypes.NAMES[site.type])
			other.drop_task()
	_town.finish(site)
	finished.emit(site)


## ไซต์ที่ถูกรื้อไปแล้ว
func drop_cancelled() -> void:
	for villager in _villagers:
		if villager.task in TASKS and not _town.buildings.has(villager.work_building):
			villager.drop_task()
