class_name Grid3D
extends RefCounted
## แปลงช่องตาราง <-> พิกัด 3D ช่อง (x, y) อยู่ที่ (x, สูง, y) คูณ CELL จุดที่ได้คือกึ่งกลางช่องบนพื้น

const CELL := 2.0
## ก้าวของเส้นสายตาตอนหาจุดที่เมาส์ชี้บนเนิน
const RAY_STEP := 0.6

## ความสูงของแผนที่ที่เปิดอยู่ null คือที่ราบทั้งแผนที่ ตั้งโดย GroundView
static var relief: Relief
## พื้นสะพานที่ลากเองซึ่งผ่านแต่ละช่อง ตั้งโดย BridgesView
static var decks: Dictionary[Vector2i, Array] = {}
## บันไดของทางดินซึ่งผ่านแต่ละช่อง ตั้งโดย PavingView
static var flights: Dictionary[Vector2i, Array] = {}


static func to_world(point: Vector2) -> Vector3:
	return Vector3(point.x * CELL, height_at(point), point.y * CELL)


## point หน่วยเป็นช่อง
static func height_at(point: Vector2) -> float:
	return relief.height_at(point) if relief else 0.0


## จุดที่คนยืน บนสะพานหรือขั้นบันไดถ้ามี
static func stand(point: Vector2) -> Vector3:
	var place := to_world(point)
	for deck: BridgesView.Deck in decks.get(Vector2i(point.round()), []):
		place.y = maxf(place.y, deck.height_at(Vector2(place.x, place.z)))
	for flight: PathStairs.Flight in flights.get(Vector2i(point.round()), []):
		place.y = maxf(place.y, flight.height_at(point))
	return place


## ผิวน้ำที่จุดนี้ ท้องน้ำริมหาดต่ำกว่าระดับทะเล แต่ผิวน้ำไม่ต่ำตาม
static func to_water(point: Vector2) -> Vector3:
	return Vector3(point.x * CELL, maxf(height_at(point), 0.0) + GroundView.WATER_HEIGHT, point.y * CELL)


## พื้นใต้จุดนี้ในฉาก
static func floor_under(place: Vector3) -> float:
	return relief.height_at(Vector2(place.x, place.z) / CELL) if relief else 0.0


static func to_cell(point: Vector3) -> Vector2i:
	return Vector2i(roundi(point.x / CELL), roundi(point.z / CELL))


static func rect_center(rect: Rect2i) -> Vector3:
	return to_world(Vector2(rect.position) + Vector2(rect.size - Vector2i.ONE) / 2.0)


## จุดบนพื้นที่เส้นสายตาชี้ถึง ถ้าชี้ขึ้นฟ้าคืนจุดไกลมากซึ่งอยู่นอกแผนที่
static func ground_point(origin: Vector3, direction: Vector3) -> Vector3:
	if direction.y > -0.001:
		return Vector3(-1e6, 0, -1e6)
	if relief == null or relief.top <= 0.0:
		return origin - direction * (origin.y / direction.y)
	var far := origin.y / -direction.y
	var near := maxf(0.0, (origin.y - relief.top - 0.1) / -direction.y)
	while near < far:
		var next := minf(near + RAY_STEP, far)
		var point := origin + direction * next
		if point.y <= floor_under(point):
			for i in 8:
				var middle := (near + next) / 2.0
				var there := origin + direction * middle
				if there.y <= floor_under(there):
					next = middle
				else:
					near = middle
			return origin + direction * next
		near = next
	return origin + direction * far
