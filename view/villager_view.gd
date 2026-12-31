class_name VillagerView
extends Node2D
## วาดชาวบ้านหนึ่งคน ตำแหน่งโหนดคือจุดที่เท้าแตะพื้น
## หน้าตามาจากทักษะที่เก่งที่สุด คนเดิมจึงหน้าเดิมแม้เปลี่ยนงานชั่วคราว
## ท่าที่ยังไม่มีภาพหลายเฟรมใช้ภาพยืนแล้วโยกตัวเป็นจังหวะแทน

enum Pose { IDLE, WALK, WORK, EAT }

const FRAMES := 4
const FRAMES_PER_SECOND: Dictionary[int, float] = {
	Pose.IDLE: 1.5,
	Pose.WALK: 7.0,
	Pose.WORK: 5.0,
	Pose.EAT: 4.0,
}
## กึ่งกลางตัวเทียบกับเท้า
const CENTER := Vector2(0, -18)
const HEAD_TOP := -40.0
const FOLDER := "res://assets/villagers/"

const IDLE_ART: Dictionary[int, Texture2D] = {
	Skills.Kind.AXE: preload(FOLDER + "woodcutter_idle.png"),
	Skills.Kind.PICK: preload(FOLDER + "miner_idle.png"),
	Skills.Kind.SICKLE: preload(FOLDER + "farmer_idle.png"),
	Skills.Kind.BOW: preload(FOLDER + "hunter_idle.png"),
}
## ภาพทีละเฟรม ทักษะที่ไม่มีในนี้จะใช้ภาพยืนแล้วโยกตัว
const WALK_ART: Dictionary[int, Array] = {
	Skills.Kind.AXE: [
		preload(FOLDER + "woodcutter_walk_0.png"), preload(FOLDER + "woodcutter_walk_1.png"),
		preload(FOLDER + "woodcutter_walk_2.png"), preload(FOLDER + "woodcutter_walk_1.png"),
	],
}
const WORK_ART: Dictionary[int, Array] = {
	Skills.Kind.AXE: [
		preload(FOLDER + "woodcutter_work_0.png"), preload(FOLDER + "woodcutter_work_1.png"),
		preload(FOLDER + "woodcutter_work_2.png"), preload(FOLDER + "woodcutter_work_3.png"),
	],
}
const WALK_LEAN: Array[float] = [0.05, 0.0, -0.05, 0.0]
const WALK_LIFT: Array[float] = [0.0, 1.5, 0.0, 1.5]
const WORK_LEAN: Array[float] = [-0.06, -0.14, 0.2, 0.14]
const OUTLINE := Color("2b2320")
const LOAD_COLORS: Dictionary[int, Color] = {
	Goods.Kind.WOOD: Color("8a5a2e"),
	Goods.Kind.STONE: Color("b9b6b0"),
	Goods.Kind.CROPS: Color("e6c84f"),
	Goods.Kind.MEAT: Color("b0403a"),
	Goods.Kind.ORE: Color("a8593c"),
	Goods.Kind.TOOLS: Color("8f9aa8"),
	Goods.Kind.FISH: Color("4f84a3"),
	Goods.Kind.FRUIT: Color("cc5a4a"),
	Goods.Kind.PELT: Color("8a6a4c"),
}

var villager: Villager
var _pose := Pose.IDLE
var _frame := 0
var _time := 0.0
var _drawn_load := 0
var _look := -1


func _init(target: Villager) -> void:
	villager = target
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# เริ่มไม่พร้อมกัน คนที่ยืนใกล้กันจะได้ไม่ขยับเป็นจังหวะเดียว
	_time = villager.id * 0.37


## delta คือเวลาในเกม ท่าทางจึงหยุดและเร็วตามความเร็วเกม
func show_at(fraction: float, delta: float) -> void:
	visible = not villager.indoors
	position = Iso.point_to_world(villager.previous_position.lerp(villager.position, fraction))
	var pose := _current_pose()
	_time += delta * villager.pace()
	var frame := int(_time * FRAMES_PER_SECOND[pose]) % FRAMES
	var look := villager.best_skill()
	if look == -1:
		look = posmod(villager.id, Skills.Kind.size())
	_face_direction()
	if pose != _pose or frame != _frame or look != _look or villager.carried != _drawn_load:
		_pose = pose
		_frame = frame
		_look = look
		_drawn_load = villager.carried
		queue_redraw()


func _current_pose() -> Pose:
	if villager.is_walking():
		return Pose.WALK
	match villager.task:
		Villager.Task.GATHER, Villager.Task.BUILD, Villager.Task.DIG, Villager.Task.GARDEN:
			return Pose.WORK
		Villager.Task.EAT:
			return Pose.EAT
	return Pose.IDLE


## ภาพหันขวาเสมอ เดินไปทางซ้ายใช้การกลับด้าน
func _face_direction() -> void:
	var step := Iso.point_to_world(villager.position - villager.previous_position).x
	if absf(step) > 0.01:
		scale.x = signf(step)


func _draw() -> void:
	if _look == -1:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 9.0, Color(0, 0, 0, 0.3))
	var texture := IDLE_ART[_look]
	var lift := 0.0
	var lean := 0.0
	match _pose:
		Pose.WALK:
			if WALK_ART.has(_look):
				texture = WALK_ART[_look][_frame]
			else:
				lift = WALK_LIFT[_frame]
				lean = WALK_LEAN[_frame]
		Pose.WORK:
			if WORK_ART.has(_look):
				texture = WORK_ART[_look][_frame]
			else:
				lean = WORK_LEAN[_frame]
	# เอียงรอบเท้า ตัวจึงไม่ลอยจากพื้น
	draw_set_transform(Vector2(0, -lift), lean)
	var size := texture.get_size() / BuildingView.ART_SCALE
	draw_texture_rect(texture, Rect2(-size.x / 2.0, -size.y, size.x, size.y), false)
	if _pose == Pose.EAT:
		var bread := Vector2(4, -27) if _frame % 2 else Vector2(8, -20)
		draw_circle(bread, 3.0, OUTLINE)
		draw_circle(bread, 2.0, Color("d9a050"))
	if villager.carried > 0:
		var bundle := Rect2(-7, HEAD_TOP - 5, 14, 6)
		draw_rect(bundle.grow(1.0), OUTLINE)
		draw_rect(bundle, LOAD_COLORS[villager.carried_kind])
	draw_set_transform(Vector2.ZERO)
