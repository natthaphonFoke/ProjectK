class_name Footprints
extends RefCounted
## รอยที่คนและสัตว์เดินผ่านหญ้า หญ้าลู่ลงแล้วดีดกลับแกว่งไปมาก่อนตั้งตรง

const PER_CELL := 4
const UPDATE_SECONDS := 0.05
## ดีดกลับเร็วแค่ไหนและแกว่งถี่แค่ไหน
const FADE := 1.9
const SWING := 6.0
const GONE := 2.6

var texture: ImageTexture
var _image: Image
var _size: Vector2i
## จุดในภาพกับเวลาที่ถูกเหยียบล่าสุด
var _touched: Dictionary[Vector2i, float] = {}
var _until_update := 0.0


func _init(map_size: Vector2i) -> void:
	_size = map_size * PER_CELL
	_image = Image.create_empty(_size.x, _size.y, false, Image.FORMAT_R8)
	_image.fill(Color(0.5, 0, 0))
	texture = ImageTexture.create_from_image(_image)


func is_due(delta: float) -> bool:
	_until_update -= delta
	if _until_update > 0.0:
		return false
	_until_update = UPDATE_SECONDS
	return true


## place เป็นพิกัดในฉาก
func step_on(place: Vector3) -> void:
	var spot := (Vector2(place.x, place.z) / Grid3D.CELL + Vector2(0.5, 0.5)) * PER_CELL - Vector2(0.5, 0.5)
	var corner := Vector2i(spot.floor())
	for offset: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
		var pixel := corner + offset
		if Rect2i(Vector2i.ZERO, _size).has_point(pixel):
			_touched[pixel] = Look.now


func refresh() -> void:
	if _touched.is_empty():
		return
	for pixel: Vector2i in _touched.keys():
		var since := Look.now - _touched[pixel]
		if since > GONE:
			_touched.erase(pixel)
			_image.set_pixelv(pixel, Color(0.5, 0, 0))
		else:
			_image.set_pixelv(pixel, Color(0.5 + 0.5 * exp(-FADE * since) * cos(SWING * since), 0, 0))
	texture.update(_image)
