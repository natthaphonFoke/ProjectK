class_name WorkZones
extends RefCounted
## ช่องป่าและหินที่ผู้เล่นสั่งให้ชาวบ้านไปเก็บ

signal changed

var _world: WorldMap
var _cells: Dictionary[Vector2i, bool] = {}
## ช่องแยกตามชนิดของ จัดใหม่เมื่อเขตเปลี่ยน คนหางานจึงไม่ต้องถามทีละช่อง
var _by_kind: Dictionary[int, Array] = {}
var _is_sorted := false


func _init(world: WorldMap) -> void:
	_world = world
	changed.connect(_on_changed)


func _on_changed() -> void:
	_is_sorted = false


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


## ช่องของแต่ละชนิด เรียงตามลำดับที่กำหนดเขต
func cells_by_kind() -> Dictionary[int, Array]:
	if not _is_sorted:
		_is_sorted = true
		_by_kind.clear()
		for cell in _cells:
			var kind := _world.goods_at(cell)
			if not _by_kind.has(kind):
				var list: Array[Vector2i] = []
				_by_kind[kind] = list
			_by_kind[kind].append(cell)
	return _by_kind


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


## เพิ่มช่องที่มีของให้เก็บ คืนจำนวนที่เพิ่ม
func mark_cells(wanted: Array[Vector2i]) -> int:
	var added := 0
	for cell in wanted:
		if not _cells.has(cell) and _world.remaining_at(cell) > 0:
			_cells[cell] = true
			added += 1
	if added > 0:
		changed.emit()
	return added


func clear(rect: Rect2i) -> void:
	for cell: Vector2i in _cells.keys():
		if rect.has_point(cell):
			_cells.erase(cell)
	changed.emit()


## ที่ดินเปลี่ยนรูป ช่องที่ไม่มีของให้เก็บแล้วออกจากเขต
func drop_spent(changed_cells: Array[Vector2i]) -> void:
	var is_fewer := false
	for cell in changed_cells:
		if _world.remaining_at(cell) == 0:
			is_fewer = _cells.erase(cell) or is_fewer
	if is_fewer:
		changed.emit()


func load_cells(saved: Array) -> void:
	_cells.clear()
	for cell: Vector2i in saved:
		_cells[cell] = true
	changed.emit()
