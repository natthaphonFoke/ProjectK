class_name Iso
extends RefCounted
## แปลงพิกัดช่องตาราง <-> พิกัดภาพมุมเฉียง 2:1 (ผลลัพธ์คือจุดกึ่งกลางช่อง)

const HALF := Vector2(32, 16)


static func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2(cell.x - cell.y, cell.x + cell.y) * HALF


static func world_to_cell(point: Vector2) -> Vector2i:
	var p := point / HALF
	return Vector2i(roundi((p.x + p.y) / 2.0), roundi((p.y - p.x) / 2.0))
