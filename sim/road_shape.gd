class_name RoadShape
extends RefCounted
## แนวถนนที่เห็นและที่คนเดินจริง: ช่องถนนที่ลากเฉียงหรือโค้งเป็นขั้นบันได ถูกเกลี่ยให้เป็นเส้นโค้ง
## คิดจากช่องถนนอย่างเดียว จึงไม่ต้องบันทึก ถนนตรงและลานอยู่กลางช่องเหมือนเดิม

const ROUNDS := 4
const EASE := 0.55
## เลื่อนจากกลางช่องได้ไม่เกินนี้ คนที่เดินกลางช่องจึงยังอยู่บนถนน
const MOST := 0.38

var _spots: Dictionary[Vector2i, Vector2] = {}


## fixed คือช่องที่ต้องอยู่กลางช่อง เช่น สะพาน ท่าเรือ และขอบน้ำ
func _init(cells: Array[Vector2i], fixed: Dictionary[Vector2i, bool] = {}) -> void:
	var beside: Dictionary[Vector2i, Array] = {}
	for cell in cells:
		_spots[cell] = Vector2(cell)
	for cell in cells:
		if fixed.has(cell):
			continue
		var pulls := _pulls(cell)
		if not pulls.is_empty():
			beside[cell] = pulls
	for i in ROUNDS:
		var next: Dictionary[Vector2i, Vector2] = {}
		for cell in beside:
			var sum := Vector2.ZERO
			for other: Vector2i in beside[cell]:
				sum += _spots[other]
			next[cell] = Vector2(cell) + (_spots[cell].lerp(sum / beside[cell].size(), EASE) - Vector2(cell)).limit_length(MOST)
		_spots.merge(next, true)


## ช่องข้างๆ ที่ดึงช่องนี้ให้โค้งตาม ปลายถนนไม่ขยับ ทางแยกตามแนวที่ตรงผ่าน
func _pulls(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for step in Town.NEIGHBORS:
		if _spots.has(cell + step):
			found.append(cell + step)
	if found.size() == 3:
		found = found.filter(func(other: Vector2i) -> bool: return _spots.has(cell * 2 - other))
	if found.size() < 2:
		found.clear()
	return found


func has(cell: Vector2i) -> bool:
	return _spots.has(cell)


## จุดบนแนวถนนของช่องนี้ ช่องที่ไม่มีถนนคืนกลางช่อง
func spot(cell: Vector2i) -> Vector2:
	return _spots.get(cell, Vector2(cell))


func is_same(other: RoadShape) -> bool:
	return other != null and _spots == other._spots


func cells() -> Array[Vector2i]:
	return _spots.keys()


## จุดที่เห็นจริงของตำแหน่งนี้ คนที่เดินผ่านกลางช่องจึงเดินไปตามเส้นโค้ง
func bend(at: Vector2) -> Vector2:
	var corner := Vector2i(at.floor())
	var part := at - Vector2(corner)
	var moved := Vector2.ZERO
	for step: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var cell := corner + step
		if _spots.has(cell):
			var share := (part.x if step.x else 1.0 - part.x) * (part.y if step.y else 1.0 - part.y)
			moved += (_spots[cell] - Vector2(cell)) * share
	return at + moved


## ทิศที่ถนนวิ่งผ่านช่องนี้ ศูนย์ถ้าบอกไม่ได้ (ลานกว้างหรือช่องเดี่ยว)
func along(cell: Vector2i) -> Vector2:
	var ends: Array[Vector2] = []
	for step in Town.NEIGHBORS:
		if _spots.has(cell + step):
			ends.append(_spots[cell + step])
	if ends.size() == 1:
		return (_spots[cell] - ends[0]).normalized()
	if ends.size() == 3:
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if _spots.has(cell + step) and _spots.has(cell - step):
				return (_spots[cell + step] - _spots[cell - step]).normalized()
	return (ends[0] - ends[1]).normalized() if ends.size() == 2 else Vector2.ZERO
