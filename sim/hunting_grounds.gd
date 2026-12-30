class_name HuntingGrounds
extends RefCounted
## เขตล่าสัตว์ที่ผู้เล่นระบายบนป่า พรานทุกกระท่อมที่เดินถึงใช้ร่วมกันและแบ่งสัตว์กัน
## กระท่อมที่ไม่มีเขตในระยะใช้ป่ารอบตัวเองแบบเดิม (Production.forest_cells)

signal changed

## เดินไปล่าไกลสุดกี่ช่องจากขอบกระท่อม
const REACH := 20

var _town: Town
var _cells: Dictionary[Vector2i, bool] = {}


func _init(town: Town) -> void:
	_town = town


func is_empty() -> bool:
	return _cells.is_empty()


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


## ระบายได้เฉพาะป่าที่เห็นแล้ว และใกล้กระท่อมพอถ้ามีกระท่อมอยู่
func can_paint(cell: Vector2i) -> bool:
	if not _town.world.in_bounds(cell) or _town.world.terrain_at(cell) != WorldMap.Terrain.FOREST or _town.is_hidden(cell):
		return false
	var huts := huts()
	return huts.is_empty() or huts.any(func(hut: Building) -> bool: return reaches(hut.footprint(), cell))


func paint(wanted: Array[Vector2i]) -> void:
	var before := _cells.size()
	for cell in wanted:
		if not _cells.has(cell) and can_paint(cell):
			_cells[cell] = true
	if _cells.size() != before:
		changed.emit()


func erase(wanted: Array[Vector2i]) -> void:
	var before := _cells.size()
	for cell in wanted:
		_cells.erase(cell)
	if _cells.size() != before:
		changed.emit()


func huts() -> Array[Building]:
	var found: Array[Building] = []
	for building: Building in _town.buildings.values():
		if building.type == BuildingTypes.HUNTER:
			found.append(building)
	return found


static func reaches(hut: Rect2i, cell: Vector2i) -> bool:
	return Vector2(cell - cell.clamp(hut.position, hut.end - Vector2i.ONE)).length() <= REACH


## ช่องในเขตที่ยังเป็นป่าและกระท่อมนี้เดินถึง ช่องที่โค่นแล้วไม่มีสัตว์จนกว่าป่าจะขึ้นใหม่
func cells_of(hut: Rect2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in _cells:
		if _town.world.terrain_at(cell) == WorldMap.Terrain.FOREST and reaches(hut, cell):
			found.append(cell)
	return found


## ป่าที่กระท่อมนี้ใช้จริง: เขตที่ระบาย หรือป่ารอบกระท่อมถ้าไม่มีเขตในระยะ
func woods_of(hut: Rect2i) -> Array[Vector2i]:
	var painted := cells_of(hut)
	return painted if not painted.is_empty() else Production.forest_cells(_town.world, hut)


## สัตว์ที่กระท่อมนี้ได้ 0-1 หลายกระท่อมในเขตเดียวกันแบ่งกัน กระท่อมที่ยังไม่ได้วางนับตัวเองเพิ่มด้วย
func efficiency(hut: Rect2i) -> float:
	var painted := cells_of(hut)
	if painted.is_empty():
		return Production.hunting_efficiency(_town.world, hut)
	var others: Array[Rect2i] = []
	for other in huts():
		if other.footprint() != hut:
			others.append(other.footprint())
	var game := 0.0
	for cell in painted:
		game += 1.0 / (1 + others.filter(func(rect: Rect2i) -> bool: return reaches(rect, cell)).size())
	return minf(game / Production.FULL_FOREST, 1.0)


func to_data() -> Array:
	return _cells.keys()


func load_data(data: Array) -> void:
	_cells.clear()
	for cell: Vector2i in data:
		if _town.world.in_bounds(cell):
			_cells[cell] = true
	changed.emit()
