class_name Siting
extends RefCounted
## หาที่ลงให้อาคารที่วางอิสระ: หันหน้าเข้าหาถนนที่ใกล้ที่สุด ชิดขอบถนนตามแนวโค้ง และเลื่อนหลบหลังข้างๆ

## ถนนกว้างข้างละเท่านี้จากแนวกลาง และดูดเข้าหาถนนเมื่อหน้าอาคารห่างขอบถนนไม่เกิน MAGNET
const HALF_ROAD := 0.5
const MAGNET := 1.2
## เลื่อนไปตามถนนหาที่ว่างได้ไกลเท่านี้ ทีละเท่านี้
const SLIDE := 1.6
const STEP := 0.1
## ถนนที่ตรงกับช่อง วางเลื่อนตามถนนทีละครึ่งช่อง เมืองจึงยังเป็นระเบียบ
const EVEN := 0.5


## กำแพงหน้าเมืองตรงจุดนี้ ไม่ได้หมุนเองก็หันหลังให้เมือง aim เป็น NAN คือหันเอง
static func wall_at(town: Town, point: Vector2, aim: float) -> Building:
	var away := point - Vector2(town.world.heart)
	return town.plan_free(BuildingTypes.RAMPART, point, Plot.heading_to(away) if is_nan(aim) else aim)


## กำแพงจากจุดที่กดถึงจุดที่ปล่อย ยาวเต็มช่อง ปลายที่กดอยู่ที่เดิม
static func wall_between(town: Town, from: Vector2, to: Vector2, is_flipped: bool) -> Building:
	var way := (to - from).normalized()
	var length := clampi(roundi(from.distance_to(to)), BuildingTypes.WALL_LENGTHS.x, BuildingTypes.WALL_LENGTHS.y)
	var middle := from + way * length / 2.0
	var out := way.orthogonal()
	if (out.dot(middle - Vector2(town.world.heart)) < 0.0) != is_flipped:
		out = -out
	return town.plan_free(BuildingTypes.RAMPART, middle, Plot.heading_to(out), length)


## กำแพงตรงตามช่องเสมอ: ขนานแกนที่ลากยาวกว่า และขอบทับเส้นช่องพอดี
static func wall_on_grid(town: Town, from: Vector2, to: Vector2, is_flipped: bool) -> Building:
	var off := to - from
	var way := Vector2(signf(off.x), 0) if absf(off.x) >= absf(off.y) else Vector2(0, signf(off.y))
	var plan := wall_between(town, from, from + way * absf(off.dot(way)), is_flipped)
	return _to_grid(town, plan)


static func wall_on_grid_at(town: Town, point: Vector2, aim: float) -> Building:
	return _to_grid(town, wall_at(town, point, aim))


static func _to_grid(town: Town, plan: Building) -> Building:
	var turn := roundf(plan.yaw() / (PI / 2.0))
	var wide := Vector2(plan.extent) if int(turn) % 2 == 0 else Vector2(plan.extent.y, plan.extent.x)
	var corner := (plan.middle() - wide / 2.0 + Vector2(0.5, 0.5)).round() - Vector2(0.5, 0.5)
	return town.plan_free(BuildingTypes.RAMPART, corner + wide / 2.0, turn * PI / 2.0, plan.extent.x)


## จุดบนแนวกลางถนนที่ใกล้ที่สุด {at, along} ว่างถ้าไม่มีในระยะ
static func nearest_road(town: Town, point: Vector2, reach: float) -> Dictionary:
	var shape := town.road_shape()
	var best := {}
	var gap := reach
	for line in town.lines:
		if not line.box.grow(reach).has_point(point):
			continue
		for i in range(1, line.points.size()):
			var at := Geometry2D.get_closest_point_to_segment(point, line.points[i - 1], line.points[i])
			# ทางกว้างวัดจากแนวที่ห่างขอบเท่าถนนกว้างหนึ่งช่อง
			var wide := maxf(line.width / 2.0 - HALF_ROAD, 0.0)
			at += (point - at).limit_length(wide)
			if at.distance_to(point) <= gap:
				gap = at.distance_to(point)
				best = {"at": at, "along": (line.points[i] - line.points[i - 1]).normalized()}
	for cell in Town.cells_in(Rect2i(Vector2i(point.round()), Vector2i.ONE).grow(ceili(reach) + 1)):
		if not shape.has(cell) or town.is_drawn(cell):
			continue
		var from := shape.spot(cell)
		if best.is_empty() and from.distance_to(point) <= gap:
			gap = from.distance_to(point)
			best = {"at": from, "along": shape.along(cell)}
		for step: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not shape.has(cell + step):
				continue
			var to := shape.spot(cell + step)
			var at := Geometry2D.get_closest_point_to_segment(point, from, to)
			if at.distance_to(point) <= gap:
				gap = at.distance_to(point)
				best = {"at": at, "along": (to - from).normalized()}
	return best


## อาคารที่จะได้ถ้าคลิกตรงนี้
static func snug(town: Town, type: StringName, point: Vector2) -> Building:
	var plan := _beside_road(town, type, point)
	if plan == null:
		return town.plan_free(type, point, 0.0)
	var is_open := func(other: Building) -> bool: return town.room_for(other) == Town.BuildError.OK and town.roads_under(other).is_empty()
	if is_open.call(plan):
		return plan
	var along := Plot.side_of(plan.yaw())
	for i in range(1, roundi(SLIDE / STEP) + 1):
		for way: float in [1.0, -1.0]:
			var other := _beside_road(town, type, point + along * way * i * STEP)
			if other and is_open.call(other):
				return other
	return plan


static func _beside_road(town: Town, type: StringName, point: Vector2) -> Building:
	var size := float(BuildingTypes.SIZES[type])
	var reach := size / 2.0 + HALF_ROAD + MAGNET
	var road := nearest_road(town, point, reach)
	if road.is_empty():
		return null
	var at: Vector2 = road.at
	var out := point - at
	if out.length() < 0.05:
		out = (road.along as Vector2).orthogonal() if road.along else Vector2.UP
	out = out.normalized()
	# เอียงตามแนวถนนตลอดหน้ากว้างของอาคาร ไม่ใช่แค่จุดเดียว
	var side := out.orthogonal() * size * 0.4
	var left := nearest_road(town, at + side, HALF_ROAD + 0.4)
	var right := nearest_road(town, at - side, HALF_ROAD + 0.4)
	if not left.is_empty() and not right.is_empty() and (left.at as Vector2).distance_to(right.at) > size * 0.4:
		var chord := ((left.at - right.at) as Vector2).orthogonal().normalized()
		out = chord if chord.dot(out) > 0.0 else -chord
	if minf(absf(out.x), absf(out.y)) < 0.02:
		out = Vector2(signf(out.x), 0) if absf(out.x) > absf(out.y) else Vector2(0, signf(out.y))
		at = Vector2(at.x, snappedf(at.y, EVEN)) if out.x else Vector2(snappedf(at.x, EVEN), at.y)
	# โค้งที่ป่องเข้าหาอาคาร ถอยออกให้พ้นขอบถนนทั้งหน้ากว้าง
	var pushed := 0.0
	for i in 5:
		var edge := at + out * HALF_ROAD + out.orthogonal() * size * (i / 4.0 - 0.5) * 0.9
		var near := nearest_road(town, edge, HALF_ROAD)
		if not near.is_empty():
			pushed = maxf(pushed, HALF_ROAD - edge.distance_to(near.at))
	return town.plan_free(type, at + out * (HALF_ROAD + pushed + size / 2.0), Plot.heading_to(-out))


## ของตกแต่งหันหน้าเข้าหาถนนใกล้ๆ คืน NAN ถ้าไม่มีถนน
static func toward_road(town: Town, point: Vector2) -> float:
	var road := nearest_road(town, point, 1.6)
	if road.is_empty() or point.distance_to(road.at) < 0.05:
		return NAN
	return Plot.heading_to(road.at - point)
