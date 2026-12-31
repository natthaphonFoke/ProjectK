class_name HudRoom
extends RefCounted
## ที่บนจอที่แผ่นของหน้าจอหลักวางอยู่ ป้ายที่ลอยตามของในฉากถามก่อนวาด จะได้ไม่ลอดใต้นาฬิกาหรือแถบของ

## ตั้งโดยหน้าจอหลัก
static var parts: Array[Control] = []
static var _rects: Array[Rect2] = []
static var _frame := -1


## ป้ายตรงนี้ไม่ทับแผ่นไหน
static func is_free(place: Rect2) -> bool:
	if _frame != Engine.get_process_frames():
		_frame = Engine.get_process_frames()
		_rects.clear()
		for part in parts:
			if is_instance_valid(part) and part.is_visible_in_tree() and part.modulate.a > 0.3:
				_rects.append(part.get_global_rect())
	return not _rects.any(func(rect: Rect2) -> bool: return rect.intersects(place))
