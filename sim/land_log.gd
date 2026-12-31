class_name LandLog
extends RefCounted
## จำที่ดินก่อนที่ผู้เล่นปรับ: ย้อนและทำซ้ำได้ทีละครั้ง และรู้ว่าแต่ละช่องเดิมเป็นอย่างไร ยางลบจึงคืนให้ได้
## ประวัติย้อนอยู่แค่ในการเล่นครั้งนี้ ส่วนที่ดินเดิมบันทึกไปกับเมือง

signal changed

## ย้อนได้กี่ครั้ง
const MOST := 30

## แต่ละครั้งคือ {cost, before, after, brooks} before กับ after คือ ช่อง -> (ชนิด, ระดับ, ของที่เหลือ)
var _done: Array[Dictionary] = []
var _undone: Array[Dictionary] = []
## (ชนิด, ระดับ) ก่อนผู้เล่นแตะครั้งแรก
var _natural: Dictionary[Vector2i, Vector2i] = {}


func can_undo() -> bool:
	return not _done.is_empty()


func can_redo() -> bool:
	return not _undone.is_empty()


func latest(is_redo: bool) -> Dictionary:
	return _undone[-1] if is_redo else _done[-1]


## จดงานที่เพิ่งทำ snapshot คือที่ดินก่อนทำ
func add(world: WorldMap, snapshot: Array, cells: Array[Vector2i], cost: Dictionary[int, int], brooks: Array[Brooks.Brook], can_step_back := true) -> void:
	var entry := {"cost": cost, "before": {}, "after": {}, "brooks": brooks}
	for cell in cells:
		var index := cell.y * world.size.x + cell.x
		entry.before[cell] = Vector3i(snapshot[0][index], snapshot[2][index], snapshot[1][index])
		entry.after[cell] = Vector3i(world.terrain_at(cell), world.level_at(cell), world.remaining_at(cell))
		if not _natural.has(cell):
			_natural[cell] = Vector2i(snapshot[0][index], snapshot[2][index])
	if not can_step_back:
		return
	_done.append(entry)
	if _done.size() > MOST:
		_done.pop_front()
	_undone.clear()
	changed.emit()


## ย้ายครั้งล่าสุดไปอีกฝั่ง เรียกหลังคืนที่ดินสำเร็จ
func move(is_redo: bool) -> void:
	if is_redo:
		_done.append(_undone.pop_back())
	else:
		_undone.append(_done.pop_back())
	changed.emit()


## สิ่งที่อยู่บนที่ดินเปลี่ยนไปแล้ว ย้อนต่อไม่ได้
func forget() -> void:
	_done.clear()
	_undone.clear()
	changed.emit()


## ช่องนี้ต่างจากเดิมไหม ดูเฉพาะระดับกับความเป็นน้ำ
func is_shaped(world: WorldMap, cell: Vector2i) -> bool:
	if not _natural.has(cell):
		return false
	return world.level_at(cell) != _natural[cell].y or world.is_water(cell) != (_natural[cell].x == WorldMap.Terrain.WATER)


## งานที่พาช่องนี้กลับไปใกล้ของเดิมหนึ่งขั้น ใช้เมื่อ is_shaped
func way_back(world: WorldMap, cell: Vector2i) -> Earthworks.Work:
	var was := _natural[cell]
	if world.is_water(cell) and was.x != WorldMap.Terrain.WATER:
		return Earthworks.Work.FILL
	if world.level_at(cell) > was.y:
		return Earthworks.Work.LOWER
	if world.level_at(cell) < was.y:
		return Earthworks.Work.RAISE
	return Earthworks.Work.DIG


func to_data() -> Dictionary:
	return {"cells": _natural.keys(), "natural": _natural.values()}


## เมืองที่บันทึกก่อนมีระบบนี้ไม่รู้ที่ดินเดิม
func load_data(data: Dictionary) -> void:
	_natural.clear()
	var cells: Array = data.get("cells", [])
	for i in cells.size():
		_natural[cells[i]] = data.natural[i]
	forget()
