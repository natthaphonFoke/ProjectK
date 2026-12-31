class_name FlagView
extends Node3D
## จุดคำสั่งที่ผู้เล่นปัก เป็นโล่บนเสา สีบอกคำสั่ง

const COLORS: Dictionary[int, Color] = {
	Battle.Order.DEFEND: Color("4f86c6"), Battle.Order.ATTACK: Color("d8483c"), Battle.Order.RETREAT: Color("f3ead2")}
const SIZE := 1.0

var _cloth: MultiMeshInstance3D
var _ring := MarksView.new(0.05)


func _init() -> void:
	_cloth = Look.scatter(self, &"p_flag", [Transform3D(Basis.from_scale(Vector3.ONE * SIZE), Vector3.ZERO)] as Array[Transform3D],
		[Color.WHITE] as Array[Color], Look.body())
	_ring.top_level = true
	add_child(_ring)
	hide()


func refresh(battle: Battle) -> void:
	visible = battle.order != Battle.Order.NONE
	_ring.visible = visible
	if not visible:
		return
	position = Grid3D.to_world(Vector2(battle.flag))
	var color := COLORS[battle.order]
	_cloth.multimesh.set_instance_color(0, color)
	_ring.show_marks([{"rect": Rect2i(battle.flag, Vector2i.ONE).grow(1), "color": Color(color, 0.7), "filled": false}] as Array[Dictionary])
	scale = Vector3.ONE * 0.2
	create_tween().tween_property(self, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
