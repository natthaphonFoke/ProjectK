class_name RoadPaint
extends RefCounted
## ภาพทางเดินละเอียดกว่าหนึ่งพิกเซลต่อช่อง ถนนที่ลากโค้งจึงเห็นโค้งจริง
## r คือความกว้างที่กลางทาง ลดลงหนึ่งเมื่อห่างหนึ่งช่อง shader ตัดขอบเองพร้อมรอยพู่กัน g คือปูหิน b คือหินฝังหญ้า
## a คือทางที่ยังไม่ได้วาง วาดจางกว่าทางจริง

const DOTS := 6
## ทางยื่นเข้าหาหัวสะพานถึงกี่ช่องจากกลางช่อง
const TO_BRIDGE := 0.72

var texture: ImageTexture
var _size: Vector2i
## ส่วนของแผนที่ที่ภาพครอบอยู่
var window: NearWindow
var _dots := PackedByteArray()
var _walks: Dictionary[Vector2i, Vector2] = {}
var _spots: Dictionary[Vector2i, Vector2] = {}
## สะพานที่ต่อจากแต่ละช่อง
var _decks: Dictionary[Vector2i, Array] = {}
var _lines: Array[RoadLine] = []
var _shape: RoadShape
var _is_wet := Callable()
## ช่องที่ยังไม่ได้วาง
var _planned: Dictionary[Vector2i, bool] = {}
## จุดภาพของทางที่เพิ่งรื้อ ทางแคบลงจนหาย แต่ละชุดคือ {left 1 ถึง 0, spots, dots (ภาพเดิม)}
var _leaving: Array[Dictionary] = []
## วาดครั้งหน้าที่มีอะไรเปลี่ยน ส่วนที่หายไปค่อยๆ หาย
var lets_go := false


func _init(map_size: Vector2i, pad: int, near: NearWindow = null) -> void:
	window = near if near else NearWindow.new(map_size, pad)
	_size = window.size * DOTS
	_dots.resize(_size.x * _size.y * 4)
	texture = ImageTexture.create_from_image(_image())


func _image() -> Image:
	# มุมแรกคือค่าที่ shader อ่านเมื่ออยู่นอกกรอบ ต้องไม่ใช่ทาง
	if not window.is_whole():
		_dots[0] = 0
		_dots[3] = 0
	var shown := _dots
	if not _leaving.is_empty():
		shown = _dots.duplicate()
		for part in _leaving:
			var left: float = part.left
			var was: PackedByteArray = part.dots
			var at := 0
			for index: int in part.spots:
				var value := int(was[at] * left)
				if value > shown[index]:
					shown[index] = value
					for i in range(1, 4):
						shown[index + i] = was[at + i]
				at += 4
	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, shown)


## ทางที่เพิ่งรื้อแคบลงอีก คืน false ถ้าหายหมดแล้ว
func step(part: float) -> bool:
	if _leaving.is_empty():
		return false
	for one in _leaving:
		one.left -= part
	_leaving.assign(_leaving.filter(func(one: Dictionary) -> bool: return one.left > 0.0))
	texture.update(_image())
	return true


## walks คือความกว้าง (x) และผิวทาง (y) ของแต่ละช่อง lines คือทางที่ลากเอง วาดใหม่เฉพาะส่วนที่เปลี่ยน
## is_wet(ช่อง) คือช่องที่ทางเป็นสะพาน ไม่มีผิวบนดิน
func refresh(walks: Dictionary[Vector2i, Vector2], shape: RoadShape, lines: Array[RoadLine], is_wet: Callable, planned: Dictionary[Vector2i, bool] = {}) -> void:
	var dirty: Array[Vector2i] = []
	for line in lines:
		if line not in _lines:
			dirty.append_array(line.cells())
	for line in _lines:
		if line not in lines:
			dirty.append_array(line.cells())
	_lines = lines.duplicate()
	_is_wet = is_wet
	_shape = shape
	var spots: Dictionary[Vector2i, Vector2] = {}
	var decks: Dictionary[Vector2i, Array] = {}
	for cell in walks:
		spots[cell] = shape.spot(cell)
		var beside := Town.NEIGHBORS.filter(func(step: Vector2i) -> bool: return shape.has(cell + step) and is_wet.call(cell + step))
		if not beside.is_empty():
			decks[cell] = beside
		if _decks.get(cell, []) != decks.get(cell, []) or _walks.get(cell, Vector2.ZERO) != walks[cell] or _spots[cell] != spots[cell] or _planned.has(cell) != planned.has(cell):
			dirty.append(cell)
	for cell in _walks:
		if not walks.has(cell):
			dirty.append(cell)
	_walks = walks
	_planned = planned.duplicate()
	_spots = spots
	_decks = decks
	if dirty.is_empty():
		return
	var boxes := _boxes(dirty)
	var was := _dots.duplicate() if lets_go else PackedByteArray()
	for box in boxes:
		_paint(box)
	if lets_go:
		lets_go = false
		_keep(was, boxes)
	texture.update(_image())


## กรอบเลื่อนจาก before แล้ว เลื่อนภาพเดิมและวาดเฉพาะแถบที่เพิ่งเข้ามา
func moved(before: Vector2i) -> void:
	_leaving.clear()
	_dots = window.shifted(_dots, before, DOTS, 4)
	for box in window.news(before):
		_paint(box, false)
	texture.update(_image())


## จำจุดที่ทางหายไปหรือแคบลง
func _keep(was: PackedByteArray, boxes: Array[Rect2i]) -> void:
	var spots := PackedInt32Array()
	var dots := PackedByteArray()
	for box in boxes:
		var area := _dots_of(box)
		for y in range(area.position.y, area.end.y):
			for x in range(area.position.x, area.end.x):
				var index := (y * _size.x + x) * 4
				if was[index] > _dots[index]:
					spots.append(index)
					for i in 4:
						dots.append(was[index + i])
	if not spots.is_empty():
		_leaving.append({"left": 1.0, "spots": spots, "dots": dots})


func _dots_of(box: Rect2i) -> Rect2i:
	return Rect2i((box.position - window.from) * DOTS, box.size * DOTS).intersection(Rect2i(Vector2i.ZERO, _size))


## กรอบรอบช่องที่เปลี่ยน ช่องที่อยู่ไกลกันแยกกรอบ
func _boxes(dirty: Array[Vector2i]) -> Array[Rect2i]:
	var boxes: Array[Rect2i] = []
	for cell in dirty:
		var box := Rect2i(cell, Vector2i.ONE).grow(2)
		var i := 0
		while i < boxes.size():
			if boxes[i].intersects(box):
				box = box.merge(boxes[i])
				boxes.remove_at(i)
				i = 0
			else:
				i += 1
		boxes.append(box)
	return boxes


func _paint(box: Rect2i, clears := true) -> void:
	var dots := _dots_of(box)
	for y in range(dots.position.y, dots.end.y if clears else dots.position.y):
		for x in range(dots.position.x, dots.end.x):
			var idx := (y * _size.x + x) * 4
			_dots[idx] = 0
			_dots[idx + 1] = 0
			_dots[idx + 2] = 0
			_dots[idx + 3] = 0
	for cell in Town.cells_in(box.grow(2)):
		if not _walks.has(cell):
			continue
		var here := _spots[cell]
		var is_lone := true
		var faint := int(_planned.has(cell)) * 255
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if _walks.has(cell + step):
				is_lone = false
				_join(cell, cell + step, step, dots)
		var bow := _shape.turn(cell)
		for i in range(1, bow.size()):
			_line(bow[i - 1], bow[i], _walks[cell], _walks[cell], dots, faint, faint)
		if is_lone and bow.is_empty():
			_line(here, here, _walks[cell], _walks[cell], dots, faint, faint)
		for step: Vector2i in _decks.get(cell, []):
			_line(here if bow.is_empty() else Vector2(cell) + Vector2(step) * 0.5, Vector2(cell) + Vector2(step) * TO_BRIDGE, _walks[cell], _walks[cell], dots, faint, faint)
		var others: Array[Vector2i] = [cell + Vector2i.RIGHT, cell + Vector2i.ONE, cell + Vector2i.DOWN]
		if _walks.has(others[0]) and _walks.has(others[1]) and _walks.has(others[2]):
			var width_avg := (_walks[cell].x + _walks[others[0]].x + _walks[others[1]].x + _walks[others[2]].x) / 4.0
			var kind_y := _walks[cell].y if _walks[cell].y >= 1.5 else (_walks[cell].y + _walks[others[0]].y + _walks[others[1]].y + _walks[others[2]].y) / 4.0
			_fill([here, _spots[others[0]], _spots[others[1]], _spots[others[2]]], Vector2(width_avg, kind_y), dots, cell)
	for line in _lines:
		if not line.box.grow(1.0).intersects(Rect2(box)):
			continue
		var way := GroundView.WAYS[line.way as Streets.Way] + Vector2((line.width - 1.0) / 2.0, 0.0)
		for i in range(1, line.points.size()):
			var a := line.points[i - 1]
			var b := line.points[i]
			if not (_is_wet.call(Vector2i(a.round())) and _is_wet.call(Vector2i(b.round()))) and Rect2(box).grow(way.x + 0.5).has_point((a + b) / 2.0):
				_line(a, b, way, way, dots)


## ทางระหว่างสองช่องที่ติดกัน ฝั่งที่เป็นหัวมุมเริ่มจากขอบช่อง เพราะในช่องเป็นเส้นโค้ง
func _join(cell: Vector2i, other: Vector2i, step: Vector2i, clip: Rect2i) -> void:
	var edge := Vector2(cell) + Vector2(step) * 0.5
	var a := _spots[cell] if _shape.turn(cell).is_empty() else edge
	var b := _spots[other] if _shape.turn(other).is_empty() else edge
	if a != b:
		_line(a, b, _walks[cell], _walks[other], clip, int(_planned.has(cell)) * 255, int(_planned.has(other)) * 255)


## จุดภาพของพิกัดช่องนี้
func _dot(at: Vector2) -> Vector2:
	return (at + Vector2(0.5, 0.5) - Vector2(window.from)) * DOTS - Vector2.ONE * 0.5


func _write_kind(index: int, kind_y: float, faint: int) -> void:
	_dots[index + 3] = faint
	if kind_y >= 1.5:
		_dots[index + 1] = 0
		_dots[index + 2] = 255
	else:
		_dots[index + 1] = int(clampf(kind_y, 0.0, 1.0) * 255.0)
		_dots[index + 2] = 0


func _line(from: Vector2, to: Vector2, from_way: Vector2, to_way: Vector2, clip: Rect2i, from_faint := 0, to_faint := 0) -> void:
	var a := _dot(from)
	var way := _dot(to) - a
	var long := way.length_squared()
	var reach := Vector2.ONE * DOTS * maxf(maxf(from_way.x, to_way.x), 1.0)
	var first := Vector2i((a.min(a + way) - reach).ceil())
	var last := Vector2i((a.max(a + way) + reach).floor())
	first = first.max(clip.position)
	last = last.min(clip.end - Vector2i.ONE)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var off := Vector2(x, y) - a
			var part := clampf(off.dot(way) / long, 0.0, 1.0) if long > 0.0 else 0.0
			var value := mini(int((lerpf(from_way.x, to_way.x, part) - (off - way * part).length() / DOTS) * 255.0), 255)
			var index := (y * _size.x + x) * 4
			if value > _dots[index]:
				_dots[index] = value
				_write_kind(index, from_way.y if part < 0.5 else to_way.y, from_faint if part < 0.5 else to_faint)


## ลานที่ทุกมุมเป็นทางเดิน corner_cell คือช่องมุมแรก จุดไหนใกล้ช่องใดจางตามช่องนั้น
func _fill(corners: Array[Vector2], way: Vector2, clip: Rect2i, corner_cell: Vector2i) -> void:
	var shape := PackedVector2Array()
	for corner in corners:
		shape.append(_dot(corner))
	var first := Vector2i(shape[0].min(shape[3]).min(shape[1]).ceil()).max(clip.position)
	var last := Vector2i(shape[2].max(shape[3]).max(shape[1]).floor()).min(clip.end - Vector2i.ONE)
	var value := int(way.x * 255.0)
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var index := (y * _size.x + x) * 4
			if value > _dots[index] and Geometry2D.is_point_in_polygon(Vector2(x, y), shape):
				_dots[index] = value
				var near := corner_cell + Vector2i(((Vector2(x, y) - _dot(Vector2(corner_cell))) / DOTS).round())
				_write_kind(index, way.y, int(_planned.has(near)) * 255)
