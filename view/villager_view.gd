class_name VillagerView
extends Node2D
## วาดชาวบ้านหนึ่งคนเป็นรูปทรงชั่วคราว ตำแหน่งโหนดคือจุดที่เท้าแตะพื้น

## กึ่งกลางตัวเทียบกับเท้า
const CENTER := Vector2(0, -11)
const SHIRTS: Array[Color] = [
	Color("3f6fb5"), Color("b5503f"), Color("e3d9c3"), Color("7a4fa0"), Color("d6a53a"),
]

var villager: Villager


func _init(target: Villager) -> void:
	villager = target


func show_at(fraction: float) -> void:
	position = Iso.point_to_world(villager.previous_position.lerp(villager.position, fraction))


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
