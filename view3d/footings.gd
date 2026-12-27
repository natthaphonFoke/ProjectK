class_name Footings
extends RefCounted
## รอยฐานของบ้านและของทุกชิ้นที่ตั้งบนพื้น: 1 คือใต้ฐาน ลดลงหนึ่งเมื่อห่างหนึ่งช่อง
## พื้นกับหญ้าอ่านภาพนี้ ดิน กรวด และเงาจึงไล่ขึ้นมาชนผนังจริง ไม่ใช่ขอบช่อง

const DOTS := 4
## ไกลกว่านี้ (ช่อง) ไม่มีรอย
const REACH := 0.7
## ส่วนของโมเดลที่ต่ำกว่านี้ถือว่าแตะพื้น
const LOW := 0.45
## ผนังอาคารดูที่ความสูงช่วงนี้ เหนือรั้ว ลัง และขั้นบันได
const WALL := Vector2(0.95, 1.5)
## ตัดจุดที่ยื่นออกไปเดี่ยวๆ เช่น ปลายเชือก ออกข้างละเท่านี้
const TRIM := 0.03
const THINNEST := 0.02

static var _bases: Dictionary[Mesh, Rect2] = {}

var texture: ImageTexture
var _size: Vector2i
var _pad: int
var _dots := PackedByteArray()
## แกนคือครึ่งความกว้างและครึ่งความลึก หน่วยเป็นช่อง
var _feet: Dictionary[Transform2D, bool] = {}


func _init(map_size: Vector2i, pad: int) -> void:
	_pad = pad
	_size = (map_size + Vector2i(pad, pad) * 2) * DOTS
	_dots.resize(_size.x * _size.y)
	texture = ImageTexture.create_from_image(_image())


func _image() -> Image:
	return Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, _dots)


## รอยของกรอบ base ในพิกัดของโมเดลที่ตั้งอยู่ที่ place
static func patch(base: Rect2, place: Transform3D) -> Transform2D:
	var middle := base.get_center()
	var at := place * Vector3(middle.x, 0, middle.y)
	var half := (base.size / 2.0).max(Vector2.ONE * THINNEST)
	var side := place.basis.x * half.x
	var front := place.basis.z * half.y
	return Transform2D(Vector2(side.x, side.z) / Grid3D.CELL, Vector2(front.x, front.z) / Grid3D.CELL, Vector2(at.x, at.z) / Grid3D.CELL)


static func under(mesh: Mesh, place: Transform3D, band := Vector2(-1.0, LOW)) -> Transform2D:
	return patch(base_of(mesh, band), place)


## กรอบของส่วนที่อยู่ในช่วงความสูง band
static func base_of(mesh: Mesh, band := Vector2(-1.0, LOW)) -> Rect2:
	if not _bases.has(mesh):
		var wide := PackedFloat32Array()
		var deep := PackedFloat32Array()
		for surface in mesh.get_surface_count():
			for point: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				if point.y > band.x and point.y < band.y:
					wide.append(point.x)
					deep.append(point.z)
		var base := Rect2()
		if not wide.is_empty():
			wide.sort()
			deep.sort()
			var low := int(wide.size() * TRIM)
			var high := wide.size() - 1 - low
			base = Rect2(wide[low], deep[low], wide[high] - wide[low], deep[high] - deep[low])
		_bases[mesh] = base
	return _bases[mesh]


## วาดใหม่เฉพาะแถวที่มีของมาตั้งหรือหายไป คืนจริงเมื่อมีอะไรเปลี่ยน
func refresh(feet: Array[Transform2D]) -> bool:
	var now: Dictionary[Transform2D, bool] = {}
	for foot in feet:
		now[foot] = true
	var boxes: Array[Rect2i] = []
	for foot in now:
		if not _feet.has(foot):
			_join(boxes, _box(foot))
	for foot in _feet:
		if not now.has(foot):
			_join(boxes, _box(foot))
	_feet = now
	if boxes.is_empty():
		return false
	for box in boxes:
		for y in range(box.position.y, box.end.y):
			for x in range(box.position.x, box.end.x):
				_dots[y * _size.x + x] = 0
		for foot in _feet:
			var part := _box(foot).intersection(box)
			if part.has_area():
				_stamp(foot, part)
	texture.update(_image())
	return true


## กรอบที่ซ้อนกันรวมเป็นกรอบเดียว
static func _join(boxes: Array[Rect2i], box: Rect2i) -> void:
	var i := 0
	while i < boxes.size():
		if boxes[i].intersects(box):
			box = box.merge(boxes[i])
			boxes.remove_at(i)
			i = 0
		else:
			i += 1
	boxes.append(box)


func _box(foot: Transform2D) -> Rect2i:
	var half := foot.x.abs() + foot.y.abs() + Vector2.ONE * REACH
	var from := Vector2i(((foot.origin - half + Vector2.ONE * (0.5 + _pad)) * DOTS).floor())
	var to := Vector2i(((foot.origin + half + Vector2.ONE * (0.5 + _pad)) * DOTS).ceil())
	return Rect2i(from, to - from).intersection(Rect2i(Vector2i.ZERO, _size))


func _stamp(foot: Transform2D, part: Rect2i) -> void:
	var half := Vector2(foot.x.length(), foot.y.length())
	var side := foot.x / half.x
	var front := foot.y / half.y
	for y in range(part.position.y, part.end.y):
		for x in range(part.position.x, part.end.x):
			var off := Vector2(x + 0.5, y + 0.5) / DOTS - Vector2.ONE * (0.5 + _pad) - foot.origin
			var past := (Vector2(off.dot(side), off.dot(front)).abs() - half).max(Vector2.ZERO).length()
			if past < REACH:
				var value := int((1.0 - past) * 255.0)
				if value > _dots[y * _size.x + x]:
					_dots[y * _size.x + x] = value


## ค่าที่จุดนี้ของแผนที่ หน่วยเป็นช่อง
func at(spot: Vector2) -> float:
	var dot := Vector2i(((spot + Vector2.ONE * (0.5 + _pad)) * DOTS).floor())
	return _dots[dot.y * _size.x + dot.x] / 255.0 if Rect2i(Vector2i.ZERO, _size).has_point(dot) else 0.0
