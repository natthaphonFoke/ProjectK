class_name TrailsPaint
extends RefCounted
## ภาพรอยเท้าดินของ Trails ให้พื้นกับหญ้าอ่าน 0 หญ้าเต็ม 1 ดินล้วน

## วาดใหม่ไม่ถี่กว่านี้ รอยค่อยๆ ชัดขึ้นอยู่แล้ว
const UPDATE_SECONDS := 1.5
const FINER := 2

var texture: ImageTexture
var _trails: Trails
var _size: Vector2i
var _seen := -1
var _until_update := 0.0


func _init(trails: Trails, map_size: Vector2i) -> void:
	_trails = trails
	_size = map_size * Trails.PER_CELL
	texture = ImageTexture.create_from_image(_image())


func update(delta: float) -> void:
	_until_update -= delta
	if _until_update > 0.0 or _seen == _trails.version:
		return
	_until_update = UPDATE_SECONDS
	texture.update(_image())


func _image() -> Image:
	_seen = _trails.version
	var dots := PackedByteArray()
	dots.resize(_size.x * _size.y)
	for spot in _trails.worn:
		if spot.x >= 0 and spot.y >= 0 and spot.x < _size.x and spot.y < _size.y:
			dots[spot.y * _size.x + spot.x] = _trails.worn[spot]
	var image := Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_R8, dots)
	# ละเอียดขึ้นสองเท่าแบบเกลี่ย ขอบรอยจึงไม่หยักตามจุด
	if _trails.is_soft_edged:
		image.resize(_size.x * FINER, _size.y * FINER, Image.INTERPOLATE_CUBIC)
	return image
