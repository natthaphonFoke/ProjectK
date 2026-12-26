class_name VillagerView
extends Node2D
## วาดชาวบ้านหนึ่งคนเป็นรูปทรงชั่วคราว ตำแหน่งโหนดคือจุดที่เท้าแตะพื้น

## กึ่งกลางตัวเทียบกับเท้า
const CENTER := Vector2(0, -11)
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
var _drawn_load := 0


func _init(target: Villager) -> void:
	villager = target


func show_at(fraction: float) -> void:
	position = Iso.point_to_world(villager.previous_position.lerp(villager.position, fraction))
	# ขยับตัวไปมาขณะเก็บของ
	var gathering := villager.task == Villager.Task.GATHER
	rotation = sin(villager.work_left * 9.0) * 0.22 if gathering else 0.0
	if villager.carried != _drawn_load:
		_drawn_load = villager.carried
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, 7.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	var outline := Color("2b2320")
	draw_rect(Rect2(-5, -15, 10, 15), outline)
	draw_rect(Rect2(-4, -14, 8, 9), SHIRTS[villager.id % SHIRTS.size()])
	draw_rect(Rect2(-4, -5, 8, 4), Color("5a4636"))
	draw_circle(Vector2(0, -18), 5.0, outline)
	draw_circle(Vector2(0, -18), 4.0, Color("e8b88a"))
	if villager.carried > 0:
		draw_rect(Rect2(-8, -29, 16, 7), outline)
		draw_rect(Rect2(-7, -28, 14, 5), LOAD_COLORS[villager.carried_kind])
