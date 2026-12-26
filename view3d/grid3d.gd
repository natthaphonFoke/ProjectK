class_name Grid3D
extends RefCounted
## แปลงช่องตาราง <-> พิกัด 3D ช่อง (x, y) อยู่ที่ (x, 0, y) คูณ CELL จุดที่ได้คือกึ่งกลางช่อง

const CELL := 2.0


static func to_world(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y) * CELL


static func to_cell(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))


static func rect_center(rect: Rect2i) -> Vector3:
	return to_world(Vector2(rect.position) + Vector2(rect.size - Vector2i.ONE) / 2.0)


## จุดบนพื้นที่เส้นสายตาชี้ถึง ถ้าชี้ขึ้นฟ้าคืนจุดไกลมากซึ่งอยู่นอกแผนที่
static func ground_point(origin: Vector3, direction: Vector3) -> Vector3:
	if direction.y > -0.001:
		return Vector3(-1e6, 0, -1e6)
	return origin - direction * (origin.y / direction.y)
