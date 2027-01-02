class_name Clearing
extends RefCounted
## งานถางที่: ต้นไม้ในย่านที่ระบายไว้ และต้นไม้ หิน ทางเดินใต้อาคารที่สั่งสร้าง ชาวบ้านมาเก็บออกเองแม้ของในคลังพอแล้ว
## โค่นทั้งต้นในรอบเดียว เร็วกว่าตัดในเขตไม้แต่ได้ไม้น้อยกว่า

## คนที่ไปถางพร้อมกันได้ไม่เกินสัดส่วนนี้ของเมือง แต่อย่างน้อยสองคน
const MAX_SHARE := 0.2
const LEAST := 2
## โค่นทั้งต้นนานกว่าเก็บไม้หนึ่งรอบเท่านี้ และแบกกลับได้เท่านี้
const SLOW := 1.3
const LOAD := 8
## ถางจากใจกลางเมืองออกไป แปลงใกล้บ้านเดิมจึงว่างก่อน
const HEART_PULL := 0.6
const REFRESH_TICKS := 20

## ปิดในเมืองทดสอบ เปิดในเกมจริง
var enabled := false:
	set(on):
		enabled = on
		_due = true

var _sim: Simulation
var _cells: Dictionary[Vector2i, bool] = {}
var _due := true
var _next := 0


func _init(sim: Simulation) -> void:
	_sim = sim


## ช่องที่รอถาง ค่าเป็นจริงคืออยู่ใต้อาคารที่สั่งสร้าง
func cells() -> Dictionary[Vector2i, bool]:
	if _due or _sim.ticks >= _next:
		_due = false
		_next = _sim.ticks + REFRESH_TICKS
		_find()
	return _cells


func has(cell: Vector2i) -> bool:
	return enabled and cells().has(cell)


func forget() -> void:
	_due = true


func _find() -> void:
	_cells.clear()
	for cell in _sim.town.waiting_roads():
		_cells[cell] = true
	# ใต้แปลงของ SimpleTown ที่รอสร้าง (T171)
	for cell in _sim.town.wooded_cells():
		if _sim.town.can_clear(cell):
			_cells[cell] = true
	if not enabled:
		return
	for cell in _sim.town.quarter.cells() + _sim.works.cells():
		if _sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST:
			_cells[cell] = false
	for cell in _sim.petitions.trees():
		_cells[cell] = true
	for cell in _sim.town.wooded_cells():
		if _sim.town.needs_clearing(cell):
			_cells[cell] = true


## ไปโค่นต้นที่ควรโค่นก่อน คืน false ถ้าไม่มีหรือมีคนพอแล้ว
func seek(villager: Villager) -> bool:
	if not enabled or cells().is_empty() or _sim.town.stock.food() < _sim.villagers.size() * Needs.MEAL:
		return false
	var taken: Dictionary[Vector2i, bool] = {}
	for other in _sim.villagers:
		if other != villager and is_clearing(other):
			taken[other.work_cell] = true
	if taken.size() >= maxi(roundi(_sim.villagers.size() * MAX_SHARE), LEAST):
		return false
	var best := Town.NOWHERE
	var least := INF
	for cell in _cells:
		var far := villager.position.distance_to(cell) + HEART_PULL * Vector2(cell).distance_to(_sim.world.heart) - (1000.0 if _cells[cell] else 0.0)
		if far < least and not taken.has(cell) and _sim.pathfinder.is_reachable(villager.cell(), cell):
			least = far
			best = cell
	if best == Town.NOWHERE:
		return false
	villager.task = Villager.Task.GO_TO_WORK
	villager.reason = Villager.Reason.CLEARING
	villager.work_kind = Goods.Kind.WOOD if is_tree(best) else Goods.Kind.STONE
	villager.work_cell = best
	villager.work_building = 0
	villager.rest_time = 0.0
	villager.walk_to(best, _sim.pathfinder)
	return true


func is_clearing(villager: Villager) -> bool:
	return villager.work_building == 0 and villager.task in [Villager.Task.GO_TO_WORK, Villager.Task.GATHER] and has(villager.work_cell)


func is_tree(cell: Vector2i) -> bool:
	return _sim.world.terrain_at(cell) == WorldMap.Terrain.FOREST


## เก็บออกหมดช่อง คืนไม้หรือหินที่แบกกลับ คลังเต็มก็ทิ้งไว้ ไม่ต้องยืนรอ ทางเดินรื้อแล้วไม่ได้ของ
func fell(cell: Vector2i) -> int:
	var kind := Goods.Kind.WOOD if is_tree(cell) else Goods.Kind.STONE
	var got := _sim.world.take(cell, _sim.world.remaining_at(cell))
	if _sim.town.needs_clearing(cell):
		_sim.town.lift_road(cell)
	return mini(mini(got, LOAD), _sim.town.stock.free_space(kind))
