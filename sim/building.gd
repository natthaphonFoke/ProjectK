class_name Building
extends RefCounted

var id: int
var type: StringName
## ช่องที่ x และ y น้อยที่สุดของฐาน
var origin: Vector2i
var size: int
## ติดถนนที่เชื่อมไปถึงศาลากลางหรือไม่ ถ้าไม่ อาคารใช้งานไม่ได้
var connected := false
## อาหารที่พร้อมให้มาเก็บ ใช้กับไร่และกระท่อมพราน
var ready := 0.0
## 0 ถึง 1 กระท่อมพรานที่มีป่ารอบน้อยจะได้น้อยลง
var efficiency := 1.0


func footprint() -> Rect2i:
	return Rect2i(origin, Vector2i(size, size))
