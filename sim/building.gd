class_name Building
extends RefCounted

var id: int
var type: StringName
## ช่องที่ x และ y น้อยที่สุดของฐาน
var origin: Vector2i
var size: int
## ติดถนนที่เชื่อมไปถึงศาลากลางหรือไม่ ถ้าไม่ อาคารใช้งานไม่ได้
var connected := false


func footprint() -> Rect2i:
	return Rect2i(origin, Vector2i(size, size))
