class_name VillagerView
extends Node2D
## วาดชาวบ้านหนึ่งคนเป็นรูปทรงชั่วคราว ตำแหน่งโหนดคือจุดที่เท้าแตะพื้น
## ท่าทางเปลี่ยนเป็นจังหวะแบบสต็อปโมชัน ภาพจริงจึงใช้แค่ไม่กี่เฟรมต่อท่าในตำแหน่งเดียวกันนี้ได้

enum Pose { IDLE, WALK, WORK, EAT }

const FRAMES := 4
const FRAMES_PER_SECOND: Dictionary[int, float] = {
	Pose.IDLE: 1.5,
	Pose.WALK: 8.0,
	Pose.WORK: 6.0,
	Pose.EAT: 4.0,
}
## กึ่งกลางตัวเทียบกับเท้า
const CENTER := Vector2(0, -11)
## มุมเครื่องมือแต่ละเฟรม (องศา) ง้าง ง้างสุด ฟาดลง ค้างไว้
const SWING: Array[float] = [-35.0, -70.0, 55.0, 45.0]
const OUTLINE := Color("2b2320")
const SKIN := Color("e8b88a")
const HANDLE := Color("8a5a2e")
const METAL := Color("d5dade")
const SHIRTS: Array[Color] = [
	Color("3f6fb5"), Color("b5503f"), Color("e3d9c3"), Color("7a4fa0"), Color("d6a53a"),
]
const LOAD_COLORS: Dictionary[int, Color] = {
	Goods.Kind.WOOD: Color("8a5a2e"),
	Goods.Kind.STONE: Color("b9b6b0"),
	Goods.Kind.CROPS: Color("e6c84f"),
	Goods.Kind.MEAT: Color("b0403a"),
}

var villager: Villager
var _pose := Pose.IDLE
var _frame := 0
var _time := 0.0
var _drawn_load := 0


func _init(target: Villager) -> void:
	villager = target
	# เริ่มไม่พร้อมกัน คนที่ยืนใกล้กันจะได้ไม่ขยับเป็นจังหวะเดียว
	_time = villager.id * 0.37


## delta คือเวลาในเกม ท่าทางจึงหยุดและเร็วตามความเร็วเกม
func show_at(fraction: float, delta: float) -> void:
	position = Iso.point_to_world(villager.previous_position.lerp(villager.position, fraction))
	var pose := _current_pose()
	_time += delta * villager.pace()
	var frame := int(_time * FRAMES_PER_SECOND[pose]) % FRAMES
	_face_direction()
	if pose != _pose or frame != _frame or villager.carried != _drawn_load:
		_pose = pose
		_frame = frame
		_drawn_load = villager.carried
		queue_redraw()


func _current_pose() -> Pose:
	if villager.is_walking():
		return Pose.WALK
	match villager.task:
		Villager.Task.GATHER:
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
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	# ระยะที่ขาแต่ละข้างห่างจากกึ่งกลางตัว ค่าลบคือสลับขาหน้าหลัง
	var stride := 2.5
	var lift := 0.0
	var lean := 0.0
	match _pose:
		Pose.IDLE:
			lift = 0.7 if _frame >= 2 else 0.0
		Pose.WALK:
			stride = [3.2, 0.8, -3.2, -0.8][_frame]
			lift = [0.0, 1.5, 0.0, 1.5][_frame]
			lean = 0.08
		Pose.WORK:
			if villager.work_kind != Goods.Kind.MEAT:
				lean = [-0.05, -0.12, 0.22, 0.18][_frame]
	_draw_box(Rect2(-1.5 - stride, -5, 3, 5), Color("463529"))
	_draw_box(Rect2(-1.5 + stride, -5, 3, 5), Color("5a4636"))
	# ลำตัวเอียงรอบเอว ขาจึงยังอยู่กับพื้น
	var waist := Vector2(0, -5 - lift)
	draw_set_transform(waist, lean)
	_draw_box(Rect2(-4, -9, 8, 9), SHIRTS[villager.id % SHIRTS.size()])
	draw_circle(Vector2(0, -13), 5.0, OUTLINE)
	draw_circle(Vector2(0, -13), 4.0, SKIN)
	if villager.carried > 0:
		_draw_line(Vector2(-4, -8), Vector2(-6, -18), SKIN, 2.0)
		_draw_line(Vector2(4, -8), Vector2(6, -18), SKIN, 2.0)
		_draw_box(Rect2(-7, -23, 14, 5), LOAD_COLORS[villager.carried_kind])
	elif _pose == Pose.WORK and villager.work_kind == Goods.Kind.MEAT:
		_draw_bow()
	elif _pose == Pose.WORK:
		_draw_tool(waist, lean)
	elif _pose == Pose.EAT:
		var mouth := _frame % 2 == 1
		_draw_line(Vector2(3, -6), Vector2(5, -11) if mouth else Vector2(8, -5), SKIN, 2.0)
		draw_circle(Vector2(5, -12) if mouth else Vector2(9, -6), 2.0, Color("c98a3c"))
	draw_set_transform(Vector2.ZERO)


## เครื่องมือหมุนรอบไหล่ตามจังหวะฟาด
func _draw_tool(waist: Vector2, lean: float) -> void:
	var shoulder := waist + Vector2(3, -7).rotated(lean)
	draw_set_transform(shoulder, deg_to_rad(SWING[_frame]))
	_draw_line(Vector2.ZERO, Vector2(6, 0), SKIN, 2.0)
	_draw_line(Vector2(4, 0), Vector2(16, 0), HANDLE, 2.0)
	match villager.work_kind:
		Goods.Kind.WOOD:
			_draw_box(Rect2(12, 0, 4, 6), METAL)
		Goods.Kind.STONE:
			_draw_line(Vector2(14, -6), Vector2(16, 0), METAL, 2.0)
			_draw_line(Vector2(16, 0), Vector2(14, 6), METAL, 2.0)
		Goods.Kind.CROPS:
			draw_arc(Vector2(12, 4), 5.0, -PI / 2, PI / 2, 8, OUTLINE, 3.5)
			draw_arc(Vector2(12, 4), 5.0, -PI / 2, PI / 2, 8, METAL, 1.8)


## น้าวสายสองเฟรม แล้วปล่อยลูกธนู
func _draw_bow() -> void:
	var pull: float = [2.0, 6.0, 0.0, 0.0][_frame]
	var grip := Vector2(9, -7)
	draw_arc(grip - Vector2(4, 0), 8.0, -1.1, 1.1, 10, OUTLINE, 3.5)
	draw_arc(grip - Vector2(4, 0), 8.0, -1.1, 1.1, 10, HANDLE, 2.0)
	var tip_top := grip - Vector2(4, 0) + Vector2.from_angle(-1.1) * 8.0
	var tip_bottom := grip - Vector2(4, 0) + Vector2.from_angle(1.1) * 8.0
	var nock := Vector2(tip_top.x - pull, grip.y)
	draw_polyline(PackedVector2Array([tip_top, nock, tip_bottom]), Color.WHITE, 1.0)
	_draw_line(Vector2(3, -7), grip, SKIN, 2.0)
	if _frame < 2:
		_draw_line(nock, nock + Vector2(12, 0), METAL, 1.0)
	elif _frame == 2:
		_draw_line(grip + Vector2(8, 0), grip + Vector2(20, 0), METAL, 1.0)


func _draw_box(rect: Rect2, color: Color) -> void:
	draw_rect(rect.grow(1.0), OUTLINE)
	draw_rect(rect, color)


func _draw_line(from: Vector2, to: Vector2, color: Color, width: float) -> void:
	draw_line(from, to, OUTLINE, width + 1.6)
	draw_line(from, to, color, width)
