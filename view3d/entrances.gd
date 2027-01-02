class_name Entrances
extends RefCounted
## ทางดินสั้นๆ จากทางเดินเข้าไปถึงปากทางเข้าของทุกแปลง มีไว้ดูอย่างเดียว คิดจากแปลงและทางที่มีอยู่ จึงไม่ต้องบันทึกและไม่มีใครต้องลาก
## GroundView วาดเนื้อดิน PavingView ทำขอบหญ้า ต่างคนต่างมีชุดของตัวเอง

## ปากทางเข้าห่างกลางแปลงไปทางขวาเท่าไรเมื่อมองเข้าไป (หน่วยของฉาก) ตรงกับแนวหินก้าวเดินใน tools/blender/homestead.py ที่ไม่อยู่ในนี้อยู่ตรงกลาง
const MOUTHS: Dictionary[String, float] = {"homestead_a": -0.35, "homestead_b": -0.35, "homestead_c": 0.62, "homestead_d": 0.42}
const WIDTH := 0.9
## เริ่มในแปลงลึกจากขอบเท่านี้ และหาทางที่อยู่ห่างหน้าแปลงไม่เกินเท่านี้ (ช่อง)
const INSIDE := 0.35
const FAR := 3
## ปลายที่ชนทางหินหรือทางไม้ซ้อนเข้าไปนิดเดียว ทางแบบนั้นมีผิวของตัวเอง
const LAP := 0.06

var _town: Town
## คีย์คือ (เลขแปลง, ด้าน) ด้าน 0 คือหน้าแปลง
var _made: Dictionary[Vector2i, RoadLine] = {}


func _init(town: Town) -> void:
	_town = town


## ทางเข้าทุกเส้นตอนนี้ เส้นที่ไม่เปลี่ยนเป็นตัวเดิม
func lines() -> Array[RoadLine]:
	var found: Array[RoadLine] = []
	var made: Dictionary[Vector2i, RoadLine] = {}
	for plot: Building in _town.buildings.values():
		if plot.type not in BuildingTypes.PLOTS:
			continue
		for side in Strollers.sides_of(plot).size():
			var points := way_in(_town, plot, side)
			if points.is_empty():
				continue
			var key := Vector2i(plot.id, side)
			var old: RoadLine = _made.get(key)
			made[key] = old if old and old.points == points else RoadLine.of(points, Streets.Way.PATH, WIDTH)
			found.append(made[key])
	_made = made
	return found


func has(plot: Building) -> bool:
	return range(Strollers.FRONTS.size()).any(func(side: int) -> bool: return _made.has(Vector2i(plot.id, side)))


## แนวจากในแปลงออกไปถึงทางที่ใกล้ปากทางเข้าที่สุด ว่างถ้าหน้าแปลงไม่มีทางหรือมีของขวาง turn คือด้านที่เท่าไรนับจากหน้าแปลง
static func way_in(town: Town, plot: Building, turn := 0) -> PackedVector2Array:
	var yaw := plot.yaw() + turn * PI / 2.0
	var out := Vector2(0, 1).rotated(-yaw)
	var side := Vector2(1, 0).rotated(-yaw)
	var half := plot.size / 2.0
	var aside: float = MOUTHS.get(HomesteadModel.file_of(plot), 0.0)
	var mouth := plot.middle() + out * half + side * aside / Grid3D.CELL
	var goal := _nearest_road(town, plot, mouth, out)
	if goal == Vector2.INF:
		return PackedVector2Array()
	var step := mouth + out * minf(0.5, (goal - mouth).dot(out))
	var points := PackedVector2Array([mouth - out * INSIDE, mouth])
	# ทางที่ไม่อยู่ตรงหน้าพอดี เดินออกตรงๆ ก่อนแล้วค่อยเลี้ยว
	points.append_array([step] if step.distance_to(goal) < 0.05 else [step, goal])
	var line := RoadLine.smooth(points) if points.size() > 3 else RoadLine.even(points, RoadLine.GAP)
	var kept := PackedVector2Array()
	for point in RoadLine.even(line, LAP):
		var cell := Vector2i(point.round())
		if town.building_at(cell) != plot and not _is_clear(town, cell):
			return PackedVector2Array()
		kept.append(point)
		if town.has_road(cell) and Streets.look_of(town.way_of(cell)) != Streets.Way.PATH:
			break
	return RoadLine.even(kept, RoadLine.GAP)


static func _is_clear(town: Town, cell: Vector2i) -> bool:
	if town.is_water(cell) or town.building_at(cell):
		return false
	return town.has_road(cell) or town.world.in_bounds(cell) and not town.world.is_barrier(cell) and town.world.terrain_at(cell) == WorldMap.Terrain.GRASS


static func _nearest_road(town: Town, plot: Building, mouth: Vector2, out: Vector2) -> Vector2:
	var best := Vector2.INF
	var nearest := FAR + 0.5
	var shape := town.road_shape()
	var ahead := Vector2i(out.round())
	var strip := plot.footprint()
	strip.position += ahead * (plot.size if ahead.x + ahead.y > 0 else FAR)
	if ahead.x:
		strip.size.x = FAR
	else:
		strip.size.y = FAR
	for cell in Town.cells_in(strip):
		if not town.has_road(cell) or town.is_water(cell):
			continue
		var bow := shape.turn(cell)
		if bow.is_empty():
			bow = PackedVector2Array([shape.spot(cell)])
			for step in Town.NEIGHBORS:
				if town.has_road(cell + step):
					bow.append_array([Vector2(cell) + Vector2(step) * 0.5, shape.spot(cell)])
		for i in bow.size():
			var at := Geometry2D.get_closest_point_to_segment(mouth, bow[maxi(i - 1, 0)], bow[i])
			if at.distance_to(mouth) < nearest:
				nearest = at.distance_to(mouth)
				best = at
	return best
