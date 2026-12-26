class_name TownView
extends Node2D
## สร้างโหนดของอาคารและชาวบ้านให้ตรงกับสถานะเกม และเรียงหน้าหลังด้วย y-sort

var _sim: Simulation
var _buildings: Dictionary[int, BuildingView] = {}
var _villagers: Array[VillagerView] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	y_sort_enabled = true
	var forest := ForestView.new()
	add_child(forest)
	forest.setup(sim.world, sim.zones)
	for villager in sim.villagers:
		_add_villager(villager)
	sim.villager_joined.connect(_add_villager)
	sim.villager_died.connect(_remove_villager)
	sim.villager_left.connect(_remove_villager)
	sim.villager_set_out.connect(_remove_villager)
	sim.villager_returned.connect(_add_villager)
	sim.town.changed.connect(_sync_buildings)
	_sync_buildings()


## fraction คือสัดส่วนเวลาที่ผ่านไปนับจาก tick ล่าสุด (0 ถึง 1) และ delta คือเวลาในเกมของเฟรมนี้
func show_villagers(fraction: float, delta: float) -> void:
	for view in _villagers:
		view.show_at(fraction, delta)


## ชาวบ้านที่อยู่ใกล้จุดนั้นที่สุด คืน null ถ้าไม่มีใครอยู่ใกล้พอ
func villager_near(point: Vector2) -> Villager:
	var nearest: Villager = null
	var best := 18.0
	for view in _villagers:
		var distance := point.distance_to(view.position + VillagerView.CENTER)
		if view.visible and distance < best:
			best = distance
			nearest = view.villager
	return nearest


func _add_villager(villager: Villager) -> void:
	var view := VillagerView.new(villager)
	_villagers.append(view)
	add_child(view)


func _remove_villager(villager: Villager) -> void:
	for view: VillagerView in _villagers.filter(func(v: VillagerView) -> bool: return v.villager == villager):
		_villagers.erase(view)
		view.queue_free()


func _sync_buildings() -> void:
	for id: int in _buildings.keys():
		if not _sim.town.buildings.has(id):
			_buildings[id].queue_free()
			_buildings.erase(id)
	for id in _sim.town.buildings:
		if not _buildings.has(id):
			_buildings[id] = BuildingView.new(_sim.town.buildings[id])
			add_child(_buildings[id])
		_buildings[id].refresh()
