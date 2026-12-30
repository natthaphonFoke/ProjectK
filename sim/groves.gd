class_name Groves
extends RefCounted
## ต้นไม้ที่ผู้เล่นระบายเอง เป็นป่าจริงของแผนที่ ตัดได้เหมือนป่าเดิมแต่ได้ไม้น้อย เพราะปลูกได้ไม่เสียของ

## ไม้ที่ได้จากหนึ่งช่องที่ปลูกเอง ป่าเดิมได้ WorldMap.YIELDS
const YIELD := 4

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


## ทุ่งหญ้าว่างที่สำรวจแล้ว และไม่ใช่ที่ที่กันไว้ให้บ้านหรือร้าน
func can_plant(cell: Vector2i) -> bool:
	var town := _sim.town
	return town.check_cell(cell) == Town.BuildError.OK and not town.is_hidden(cell) and not town.is_yard(cell) \
		and not _sim.works.has(cell) and (not town.quarter.has(cell) or _is_garden(cell))


## ในย่านบ้านปลูกได้ตรงที่ไม่มีบ้านและไม่ใช่ซอยหรือลาน บ้านรอบๆ อยู่ที่เดิม
func _is_garden(cell: Vector2i) -> bool:
	return _sim.town.quarter.makes_room and not _sim.town.quarter.is_way(cell)


## ถอนได้เฉพาะต้นที่ปลูกเอง ป่าเดิมต้องให้คนไปตัด
func can_lift(cell: Vector2i) -> bool:
	var world := _sim.world
	return world.in_bounds(cell) and not _sim.town.is_hidden(cell) and world.terrain_at(cell) == WorldMap.Terrain.FOREST and world.remaining_at(cell) <= YIELD


## คืนจำนวนช่องที่ปลูก
func plant(cells: Array[Vector2i]) -> int:
	var planted := 0
	for cell in cells:
		if can_plant(cell):
			_sim.regrowth.forget(cell)
			if _sim.town.quarter.has(cell):
				_sim.town.quarter.keep_homes()
			_sim.world.grow(cell, YIELD)
			planted += 1
	return planted


## คืนจำนวนช่องที่ถอน ไม่ได้ไม้ และไม่งอกกลับมาเอง
func lift(cells: Array[Vector2i]) -> int:
	var lifted := 0
	for cell in cells:
		if can_lift(cell):
			if _sim.town.quarter.has(cell):
				_sim.town.quarter.keep_homes()
			_sim.world.take(cell, YIELD)
			_sim.regrowth.forget(cell)
			lifted += 1
	return lifted
