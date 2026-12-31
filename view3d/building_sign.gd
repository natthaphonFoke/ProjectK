class_name BuildingSign
extends TextureRect
## ตรากลมเหนืออาคารที่ไม่ใช่บ้าน บอกว่าหลังนี้คืออาคารอะไร (T120) พื้นขาว รูปกับขอบเป็นสีของหมวด ภาพจาก tools/ui/signs.py
## ป้ายแจ้งสิ่งที่ขาด (NeedMark) ไม่มีขอบสีและมีจุดแดง จึงไม่ปนกัน

const SIZE := Vector2(40, 48)
const FOLDER := "res://assets/ui/signs/%s.png"
## ของที่เห็นรูปแล้วรู้อยู่แล้ว
const PLAIN: Array[StringName] = [BuildingTypes.COTTAGE, BuildingTypes.FOUNTAIN, BuildingTypes.RAMPART]

## ปิดได้ในหน้าตั้งค่า
static var is_shown := true

## เลื่อนออกข้างเท่านี้เพื่อไม่ทับป้ายอื่น
var aside := 0.0


func _init(type: StringName) -> void:
	texture = load(FOLDER % type)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	size = SIZE
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y)
	# คลิกทะลุไปถึงอาคารข้างใต้
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func has(type: StringName) -> bool:
	return type not in PLAIN


func is_under(point: Vector2) -> bool:
	return visible and point.distance_to(position + pivot_offset - Vector2(0, SIZE.y * 0.6) * scale) < SIZE.x * 0.42 * scale.x
