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


func to_data() -> Dictionary:
	return {"cell": cell, "homes": homes.duplicate(), "portions": portions}


static func from_data(data: Dictionary) -> Yard:
	var yard := Yard.new()
	yard.cell = data.cell
	yard.homes.assign(data.homes)
	yard.portions = data.portions
	return yard
