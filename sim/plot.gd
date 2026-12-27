class_name Plot
extends RefCounted
## ที่ดินสี่เหลี่ยมที่วางตรงไหนและเอียงเท่าไรก็ได้ หน่วยเป็นช่อง heading เป็นเรเดียน 0 คือหันหน้าไปทาง y มากขึ้น

## กำแพงที่ล้ำเข้าไปในช่องเกินครึ่งนิดเดียวนับว่าใช้ช่องนั้น
const EDGE := 0.05
## อาคารสองหลังซ้อนกันได้เท่านี้ ชายคาและขอบโมเดลไม่ได้เต็มที่ดิน
const SLACK := 0.10


## ทิศหน้าบ้าน
static func front_of(heading: float) -> Vector2:
	return Vector2(sin(heading), cos(heading))


## ทิศขวามือเมื่อหันหน้าเข้าหาบ้านจากด้านหลัง
static func side_of(heading: float) -> Vector2:
	return Vector2(cos(heading), -sin(heading))


static func heading_to(way: Vector2) -> float:
	return atan2(way.x, way.y)


## จุดในกรอบของที่ดิน x ตามด้านข้าง y ไปทางหน้าบ้าน
static func inside(point: Vector2, spot: Vector2, heading: float) -> Vector2:
	var off := point - spot
	return Vector2(off.dot(side_of(heading)), off.dot(front_of(heading)))


## ช่องที่จุดกลางอยู่ในที่ดินเมื่อขยายออกไป grow รอบด้าน มีช่องที่ใกล้จุดกลางที่สุดเสมอ
static func cells_of(spot: Vector2, size: Vector2, heading: float, grow := EDGE) -> Array[Vector2i]:
	var half := size / 2.0 + Vector2.ONE * grow
	var reach := Vector2i.ONE * ceili(half.length())
	var middle := Vector2i(spot.round())
	var found: Array[Vector2i] = []
	for cell in Town.cells_in(Rect2i(middle - reach, reach * 2 + Vector2i.ONE)):
		var at := inside(Vector2(cell), spot, heading).abs()
		if cell == middle or (at.x <= half.x and at.y <= half.y):
			found.append(cell)
	return found


static func corners(spot: Vector2, size: Vector2, heading: float) -> PackedVector2Array:
	var side := side_of(heading) * size.x / 2.0
	var front := front_of(heading) * size.y / 2.0
	return PackedVector2Array([spot - side - front, spot + side - front, spot + side + front, spot - side + front])


## อาคารสองหลังล้ำกันเกิน SLACK ไหม ห่างกันในแนวใดแนวหนึ่งของสี่ด้านคือไม่ล้ำ
static func overlap(a: Building, b: Building, slack := SLACK) -> bool:
	return hits(a.middle(), Vector2(a.front()), a.yaw(), b.middle(), Vector2(b.front()), b.yaw(), slack)


static func hits(a: Vector2, a_size: Vector2, a_heading: float, b: Vector2, b_size: Vector2, b_heading: float, slack := SLACK) -> bool:
	var off := b - a
	for axis: Vector2 in [side_of(a_heading), front_of(a_heading), side_of(b_heading), front_of(b_heading)]:
		var room := _reach(a_size, a_heading, axis) + _reach(b_size, b_heading, axis) - slack
		if absf(off.dot(axis)) >= room:
			return false
	return true


static func _reach(size: Vector2, heading: float, axis: Vector2) -> float:
	return (absf(side_of(heading).dot(axis)) * size.x + absf(front_of(heading).dot(axis)) * size.y) / 2.0
