class_name Traveler
extends RefCounted
## สิ่งที่เดินบนแผนที่: ชาวบ้าน ผู้บุกรุก และพ่อค้า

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
	path = pathfinder.redirect(path, cell(), goal) if is_chasing else pathfinder.find_path(cell(), goal)
	var reachable := not path.is_empty()
	# อยู่กลางช่องเริ่มแล้วไม่ต้องเดินซ้ำ แต่ถ้าอยู่ระหว่างช่องให้กลับเข้ากลางช่องก่อน กันเดินตัดมุมอาคาร
	if reachable and position == Vector2(path[0]):
		path.pop_front()
	return reachable


func walk(delta: float, pathfinder: Pathfinder) -> void:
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
