class_name WorkZones
extends RefCounted
## ช่องป่าและหินที่ผู้เล่นสั่งให้ชาวบ้านไปเก็บ

signal changed

var _world: WorldMap
var _cells: Dictionary[Vector2i, bool] = {}


func _init(world: WorldMap) -> void:
	_world = world


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


## ช่องในกรอบที่มีของชนิดนั้นให้เก็บ
func harvestable_in(rect: Rect2i, kind: Goods.Kind) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for cell in Town.cells_in(rect.intersection(Rect2i(Vector2i.ZERO, _world.size))):
		if _world.remaining_at(cell) > 0 and _world.goods_at(cell) == kind:
			found.append(cell)
	return found


func mark(rect: Rect2i, kind: Goods.Kind) -> void:
	for cell in harvestable_in(rect, kind):
		_cells[cell] = true
	changed.emit()


func clear(rect: Rect2i) -> void:
	for cell: Vector2i in _cells.keys():
		if rect.has_point(cell):
			_cells.erase(cell)
	changed.emit()


func load_cells(saved: Array) -> void:
	_cells.clear()
	for cell: Vector2i in saved:
		_cells[cell] = true
	changed.emit()
