class_name Building
extends RefCounted

var id: int
var type: StringName
## ช่องที่ x และ y น้อยที่สุดของฐาน
var origin: Vector2i
var size: int
## ติดถนนที่เชื่อมไปถึงศาลากลางหรือไม่ ถ้าไม่ อาคารใช้งานไม่ได้
var connected := false
## ติดถนนแล้วแต่อาจยังสร้างไม่เสร็จ
var on_road := false
## แรงงานที่เหลือกว่าจะสร้างเสร็จ หน่วยเป็นวินาทีของหนึ่งคน
var labor_left := 0.0
## แบบบ้าน 0 ถึง BuildingTypes.COTTAGE_VARIANTS - 1
var variant := 0
## ทิศที่ผู้เล่นหมุนไว้ -1 คือหันหาถนนเอง
var turned := -1
## ทิศหน้าบ้านจริง 0 ใต้ (y มากขึ้น) 1 ตะวันออก 2 เหนือ 3 ตะวันตก
var facing := 0
## พื้นที่บ้านใหญ่ที่รวมจากบ้าน 4 หลัง ขนาดเป็นศูนย์ถ้ายังเป็นบ้านเดี่ยว
var block := Rect2i()
## 0 บ้านธรรมดา 1 บ้านที่ยกระดับแล้ว
var tier := 0
## ของที่พร้อมให้มาเก็บ ใช้กับไร่ กระท่อมพราน และคอกแกะ
var ready := 0.0
## 0 ถึง 1 กระท่อมพรานที่มีป่ารอบน้อยจะได้น้อยลง
var efficiency := 1.0


func is_done() -> bool:
	return labor_left <= 0.0


## 0 เพิ่งวาง, 1 เสร็จแล้ว
func progress() -> float:
	return clampf(1.0 - labor_left / BuildingTypes.LABOR.get(type, 1.0), 0.0, 1.0)


func footprint() -> Rect2i:
	return Rect2i(origin, Vector2i(size, size))


func is_merged() -> bool:
	return block.has_area()


## บ้านหลังบนสุดเป็นตัวแทนของบ้านใหญ่
func is_block_anchor() -> bool:
	return is_merged() and block.position == origin
