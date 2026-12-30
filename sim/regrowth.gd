class_name Regrowth
extends RefCounted
## ป่าที่ถูกตัดค่อยๆ กลับมาจากชายป่า ช่องที่มีสิ่งก่อสร้างหรืออยู่กลางลานโล่งไม่งอก

const DAYS := 4.0
## ต้องมีป่ารอบช่องอย่างน้อยเท่านี้จากแปดช่อง
const MIN_NEIGHBORS := 3
const CHECK_TICKS := 100

## ไม่งอกตรงที่คนเดินบ่อยหรือชิดอาคาร เปิดในเกมจริง
var avoids_people := false
var _world: WorldMap
var _town: Town
## ช่องที่ถูกตัด และ tick ที่ตัด
var _cut: Dictionary[Vector2i, int] = {}


func _init(world: WorldMap, town: Town) -> void:
	_world = world
	_town = town


func note_cut(cell: Vector2i, now: int) -> void:
	_cut[cell] = now


## ช่องนี้ไม่ต้องรอป่ากลับมาแล้ว
func forget(cell: Vector2i) -> void:
	_cut.erase(cell)


## เรียกทุก CHECK_TICKS
func update(now: int) -> void:
	var wait := roundi(DAYS * Simulation.DAY_SECONDS / Simulation.STEP)
	for cell: Vector2i in _cut.keys():
		if now - _cut[cell] < wait:
			continue
		if not _is_wild(cell) or not _is_by_forest(cell):
			# ลองใหม่อีกครึ่งวัน เผื่อป่าข้างๆ กลับมาก่อน
			_cut[cell] = now - wait + roundi(0.5 * Simulation.DAY_SECONDS / Simulation.STEP)
			continue
		_cut.erase(cell)
		_world.grow(cell)


func count() -> int:
	return _cut.size()


## ป่ากลับมาทันทีไม่เกิน most ช่อง ช่องที่มีสิ่งก่อสร้างไม่งอก
func bless(most: int) -> void:
	for cell: Vector2i in _cut.keys():
		if most <= 0:
			return
		if _is_wild(cell):
			_cut.erase(cell)
			_world.grow(cell)
			most -= 1


func to_data() -> Dictionary:
	return _cut.duplicate()


func load_data(data: Dictionary) -> void:
	_cut.assign(data)


## ไม่งอกบนที่ที่ใช้อยู่หรือที่ผู้เล่นกันไว้ให้บ้าน
func _is_wild(cell: Vector2i) -> bool:
	return _town.check_cell(cell) == Town.BuildError.OK and not _town.is_yard(cell) and not _town.quarter.has(cell) \
		and not (avoids_people and Saplings.is_busy(_town, cell))


func _is_by_forest(cell: Vector2i) -> bool:
	return Neighborhoods.around(cell).filter(func(near: Vector2i) -> bool:
		return _world.terrain_at(near) == WorldMap.Terrain.FOREST).size() >= MIN_NEIGHBORS
