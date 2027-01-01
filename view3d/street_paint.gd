class_name StreetPaint
extends RefCounted
## ทางหินเต็มช่องของเกมที่มีแต่ทาง: กลางเป็นก้อนหินเรียงแถวขวางทาง ริมนอกเป็นทางเท้าแผ่นหิน
## บอก ground.gdshader ว่าแต่ละช่องต่อกับช่องไหนและแถวหันทางใด ลวดลายวาดใน painted/street.gdshaderinc

## บิตของช่องข้างที่ทางต่อไป ตรงกับ street.gdshaderinc
const SIDES: Dictionary[Vector2i, int] = {
	Vector2i(1, 0): 1, Vector2i(-1, 0): 2, Vector2i(0, 1): 4, Vector2i(0, -1): 8,
	Vector2i(1, 1): 16, Vector2i(-1, 1): 32, Vector2i(1, -1): 64, Vector2i(-1, -1): 128,
}
## ทางไปตามแกน x แกน y หรือหัวโค้งรอบมุมช่อง (บวกทิศของมุม 0 ถึง 3)
enum Lay { NONE, ALONG_X, ALONG_Y, TURN }
## นับทางตรงยาวสุดกี่ช่องเพื่อเลือกว่าแถวหันทางใด
const FAR := 12

## ทางเท้ากว้างข้างละเท่านี้ของช่อง
static var walk_wide := 0.14

var texture: ImageTexture
var _dots: Image
var _pad: int


func _init(map_size: Vector2i, pad: int) -> void:
	_pad = pad
	_dots = Image.create_empty(map_size.x + pad * 2, map_size.y + pad * 2, false, Image.FORMAT_RGB8)
	texture = ImageTexture.create_from_image(_dots)


static func is_street(way: int) -> bool:
	return Streets.look_of(way as Streets.Way) == Streets.Way.COBBLE


## streets คือช่องของทางหิน shape คือแนวของทางทุกแบบ planned คือช่องที่ยังไม่ได้วาง
func refresh(streets: Dictionary[Vector2i, bool], shape: RoadShape, planned: Dictionary[Vector2i, bool]) -> void:
	var fresh := Image.create_empty(_dots.get_width(), _dots.get_height(), false, Image.FORMAT_RGB8)
	for cell in streets:
		fresh.set_pixelv(cell + Vector2i(_pad, _pad), Color8(sides_of(cell, shape.has), lay_of(cell, streets, shape), 255 if planned.has(cell) else 0))
	if fresh.get_data() != _dots.get_data():
		_dots = fresh
		texture.update(_dots)


static func sides_of(cell: Vector2i, has_road: Callable) -> int:
	var found := 0
	for step in SIDES:
		if has_road.call(cell + step):
			found |= SIDES[step]
	return found


## แถวหินขวางทางที่ยาวกว่า ผืนกว้างจึงหันทางเดียวกันทั้งผืน
static func lay_of(cell: Vector2i, streets: Dictionary[Vector2i, bool], shape: RoadShape) -> int:
	var bow := shape.turn(cell)
	if not bow.is_empty():
		var corner := bow[0] + bow[-1] - Vector2(cell) * 2.0
		return Lay.TURN + int(corner.x > 0.0) + int(corner.y > 0.0) * 2
	return Lay.ALONG_X if _run(cell, Vector2i.RIGHT, streets, shape.has) >= _run(cell, Vector2i.DOWN, streets, shape.has) else Lay.ALONG_Y


static func _run(cell: Vector2i, step: Vector2i, streets: Dictionary[Vector2i, bool], has_road: Callable) -> int:
	var long := 1
	for way: Vector2i in [step, -step]:
		for i in range(1, FAR):
			if not streets.has(cell + way * i):
				# ทางดินหรือสะพานที่ต่อออกไปนับเป็นแนวเดียวกัน
				long += int(has_road.call(cell + way * i))
				break
			long += 1
	return long
