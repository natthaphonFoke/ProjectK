class_name Yard
extends RefCounted
## ลานกองไฟของกลุ่มเพื่อนบ้าน เป็นพื้นว่างหนึ่งช่อง ที่นั่งคือช่องรอบๆ

var cell: Vector2i
## หมายเลขบ้านที่ใช้ลานนี้
var homes: Array[int] = []
## อาหารที่ทำเสร็จในหม้อ หน่วยเป็นที่
var portions := 0


func seats() -> Array[Vector2i]:
	return Neighborhoods.around(cell)


## ที่ยืนล้อมวงนอก ใช้เมื่อที่นั่งเต็ม
func standing() -> Array[Vector2i]:
	return Town.cells_in(Rect2i(cell, Vector2i.ONE).grow(2)).filter(func(near: Vector2i) -> bool: return Neighborhoods._spacing(near, cell) == 2)


func is_standing(place: Vector2i) -> bool:
	return Neighborhoods._spacing(place, cell) == 2


func to_data() -> Dictionary:
	return {"cell": cell, "homes": homes.duplicate(), "portions": portions}


static func from_data(data: Dictionary) -> Yard:
	var yard := Yard.new()
	yard.cell = data.cell
	yard.homes.assign(data.homes)
	yard.portions = data.portions
	return yard
