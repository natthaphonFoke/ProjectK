class_name NearWindow
extends RefCounted
## ส่วนของแผนที่ที่ภาพละเอียดกว่าหนึ่งจุดต่อช่องครอบอยู่ (ทาง ลำธาร รอยฐาน รอยเท้า)
## แผนที่ธรรมดาครอบทั้งแผ่น โลกใบใหญ่ครอบเฉพาะรอบกล้องและเลื่อนตามกล้อง shader อ่านผ่าน near_uv()

## กว้างกี่ช่อง ต้องกว้างกว่าที่กล้องเห็นตอนซูมออกสุด และเลื่อนทีละกี่ช่อง
const WIDE := 176
const STEP := 16

## ช่องมุมซ้ายบนและขนาด รวมขอบนอกแผนที่
var from: Vector2i
var size: Vector2i
var _is_whole: bool


func _init(map_size: Vector2i, pad: int, middle := Vector2i.ZERO) -> void:
	_is_whole = not WorldMap.is_wide(map_size)
	from = -Vector2i(pad, pad) if _is_whole else _around(middle)
	size = map_size + Vector2i(pad, pad) * 2 if _is_whole else Vector2i(WIDE, WIDE)


func is_whole() -> bool:
	return _is_whole


static func _around(cell: Vector2i) -> Vector2i:
	return Vector2i((Vector2(cell) / STEP).round()) * STEP - Vector2i(WIDE, WIDE) / 2


## เลื่อนตามช่องที่กล้องมอง คืนจริงเมื่อเลื่อน ภาพทุกภาพที่ใช้กรอบนี้ต้องเรียก moved()
func follow(cell: Vector2i) -> bool:
	var off := (cell - from - size / 2).abs()
	if _is_whole or maxi(off.x, off.y) <= STEP:
		return false
	from = _around(cell)
	return true


## ภาพที่กว้าง size ช่อง ช่องละ dots จุด จุดละ depth ไบต์ เลื่อนจากกรอบที่เริ่ม before มากรอบปัจจุบัน ส่วนที่เพิ่งเข้ามาเป็นศูนย์
func shifted(data: PackedByteArray, before: Vector2i, dots: int, depth: int) -> PackedByteArray:
	var format := Image.FORMAT_RGBA8 if depth == 4 else Image.FORMAT_L8
	var all := size * dots
	var made := Image.create_empty(all.x, all.y, false, format)
	var shift := (from - before) * dots
	var kept := Rect2i(Vector2i.ZERO, all).intersection(Rect2i(shift, all))
	if kept.has_area():
		made.blit_rect(Image.create_from_data(all.x, all.y, false, format, data), kept, kept.position - shift)
	return made.get_data()


## ส่วนของกรอบปัจจุบันที่กรอบก่อนหน้าไม่ครอบ หน่วยเป็นช่อง
func news(before: Vector2i) -> Array[Rect2i]:
	var now := Rect2i(from, size)
	var kept := now.intersection(Rect2i(before, size))
	if not kept.has_area():
		return [now]
	var found: Array[Rect2i] = []
	for part: Rect2i in [Rect2i(now.position.x, now.position.y, now.size.x, kept.position.y - now.position.y), Rect2i(now.position.x, kept.end.y, now.size.x, now.end.y - kept.end.y),
			Rect2i(now.position.x, kept.position.y, kept.position.x - now.position.x, kept.size.y), Rect2i(kept.end.x, kept.position.y, now.end.x - kept.end.x, kept.size.y)]:
		if part.has_area():
			found.append(part)
	return found


## บอก shader ทุกตัวที่ใช้ near_uv()
func tell(materials: Array[ShaderMaterial]) -> void:
	for material in materials:
		material.set_shader_parameter(&"near_from", Vector2(from))
		material.set_shader_parameter(&"near_size", Vector2(size))
