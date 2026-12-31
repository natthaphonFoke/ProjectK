class_name Traveler
extends RefCounted
## สิ่งที่เดินบนแผนที่: ชาวบ้าน ผู้บุกรุก และพ่อค้า

## เริ่มเอนเข้าโค้งก่อนถึงมุมเท่านี้ ถือว่าผ่านมุมแล้วเมื่อใกล้เท่านี้ และก้าวละเท่านี้ (ช่อง)
const TURN_FROM := 1.3
const TURN_DONE := 0.45
const STRIDE := 0.15

## หน่วยเป็นช่อง จำนวนเต็มคือกึ่งกลางช่อง
var position: Vector2
## ตำแหน่งก่อน tick ล่าสุด ให้ส่วนแสดงผลใช้เกลี่ยการเคลื่อนไหว
var previous_position: Vector2
var path: Array[Vector2i] = []


## ช่องต่อวินาทีบนทุ่งหญ้า
func speed() -> float:
	return 2.0


func cell() -> Vector2i:
	return Vector2i(position.round())


## ยังต้องเดินอีกกี่ช่อง
func way_left() -> float:
	var left := 0.0
	var from := position
	for step in path:
		left += from.distance_to(Vector2(step))
		from = Vector2(step)
	return left


func is_walking() -> bool:
	return not path.is_empty()


## คืน false ถ้าไปไม่ถึง และจะหยุดเดิน
func walk_to(goal: Vector2i, pathfinder: Pathfinder, is_chasing := false) -> bool:
	path = pathfinder.redirect(path, cell(), goal) if is_chasing and not pathfinder.walks_free else pathfinder.find_path(cell(), goal)
	var reachable := not path.is_empty()
	# อยู่กลางช่องเริ่มแล้วไม่ต้องเดินซ้ำ แต่ถ้าอยู่ระหว่างช่องให้กลับเข้ากลางช่องก่อน กันเดินตัดมุมอาคาร
	if reachable and position == Vector2(path[0]):
		path.pop_front()
	return reachable


## แต่ละคนเหยียบเยื้องกลางช่องไม่เท่ากัน จึงไม่เดินเรียงเส้นเดียว
func drift(_cell: Vector2i) -> Vector2:
	return Vector2.ZERO


## จุดที่กำลังเดินไป ปลายทางอยู่กลางช่องเสมอ
func _aim(i: int) -> Vector2:
	return Vector2(path[i]) + (drift(path[i]) if i < path.size() - 1 else Vector2.ZERO)


## ข้ามจุดที่เดินตรงไปจุดถัดไปได้โดยไม่ช้าลงและไม่ชนอะไร ทำทุกก้าวจึงค่อยๆ เลี้ยวเป็นโค้ง
func _cut_corners(pathfinder: Pathfinder) -> void:
	while path.size() > 1:
		var near := _aim(0)
		var far := _aim(1)
		if position.distance_to(far) > Pathfinder.SIGHT:
			return
		var straight := pathfinder.straight_cost(position, far)
		if straight > (pathfinder.straight_cost(position, near) + pathfinder.straight_cost(near, far)) * 1.04 + 0.06:
			return
		if straight == INF:
			return
		path.pop_front()


func _walk_free(delta: float, pathfinder: Pathfinder) -> void:
	var time := delta
	_cut_corners(pathfinder)
	while time > 0.0 and is_walking():
		var near := _aim(0)
		if path.size() > 1 and position.distance_to(near) < TURN_DONE and pathfinder.straight_cost(position, _aim(1)) < INF:
			path.pop_front()
			_cut_corners(pathfinder)
			continue
		var fwd := position.direction_to(_lean(near, pathfinder))
		var gap := position.distance_to(near)
		var pace_here := speed() / pathfinder.cost_at(cell())
		# ทีละไม่ไกล ความเร็วและทิศจึงเปลี่ยนตามที่ที่เหยียบ
		var step := minf(minf(gap, STRIDE), pace_here * time)
		time -= step / pace_here
		if step >= gap:
			position = near
			path.pop_front()
			_cut_corners(pathfinder)
		else:
			position += fwd * step


## ใกล้มุมแล้วเริ่มเอนไปทางถัดไปก่อนถึง จึงเลี้ยวเป็นโค้ง ไม่หักตรงมุม
func _lean(near: Vector2, pathfinder: Pathfinder) -> Vector2:
	var gap := position.distance_to(near)
	if path.size() < 2 or gap >= TURN_FROM:
		return near
	var onward := near + (_aim(1) - near).limit_length(TURN_FROM)
	# ข้างมุมมีของขวางก็เอนน้อยลง
	for much: float in [0.9, 0.6, 0.35, 0.15]:
		var target := near.lerp(onward, (1.0 - gap / TURN_FROM) * much)
		if position.distance_to(target) > 0.05 and pathfinder.straight_cost(position, target) < INF:
			return target
	return near


func walk(delta: float, pathfinder: Pathfinder) -> void:
	if pathfinder.walks_free:
		_walk_free(delta, pathfinder)
		return
	var time := delta
	while time > 0.0 and is_walking():
		var target := Vector2(path[0])
		var pace_here := speed() / pathfinder.cost_at(path[0])
		var needed := position.distance_to(target) / pace_here
		if needed > time:
			position = position.move_toward(target, pace_here * time)
			return
		position = target
		path.pop_front()
		time -= needed


## เรียกเมื่อถนนหรืออาคารเปลี่ยน
func map_changed(pathfinder: Pathfinder) -> void:
	if not pathfinder.is_walkable(cell()):
		# มีอาคารมาสร้างทับ ย้ายออกมาที่ช่องว่างใกล้สุด
		position = Vector2(pathfinder.nearest_walkable(cell())[0])
		previous_position = position
	if is_walking():
		walk_to(path[-1], pathfinder)
