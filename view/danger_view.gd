class_name DangerView
extends Node2D
## ผู้บุกรุก พ่อค้า ธง และคนเจ็บของเกม 2D วาดเป็นรูปง่ายๆ

const FOE_COLORS: Array[Color] = [Color("7c8496"), Color("7a3a34"), Color("4a3a56"), Color("7ba05b"), Color("b0785a")]
const FLAG_COLORS: Dictionary[int, Color] = {
	Battle.Order.DEFEND: Color("4f86c6"), Battle.Order.ATTACK: Color("d8483c"), Battle.Order.RETREAT: Color("f3ead2")}

var sim: Simulation


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for enemy in sim.raids.foes:
		var foot := Iso.point_to_world(enemy.position)
		draw_circle(foot + Vector2(0, -8), 8.0, FOE_COLORS[enemy.kind])
		draw_arc(foot + Vector2(0, -8), 8.0, 0.0, TAU, 20, Color("2b2320"), 1.5)
		_bar(foot + Vector2(0, -22), enemy.health / Foe.HEALTH[enemy.kind], Color("e0584a"))
	if sim.trade.state != Trade.State.AWAY:
		var foot := Iso.point_to_world(sim.trade.merchant.position)
		draw_circle(foot + Vector2(0, -10), 9.0, Color("e8c860"))
		draw_arc(foot + Vector2(0, -10), 9.0, 0.0, TAU, 20, Color("2b2320"), 1.5)
	for villager in sim.villagers:
		var head := Iso.point_to_world(villager.position) + Vector2(0, -46)
		if villager.task == Villager.Task.DOWN:
			_bar(head, villager.down_time / sim.battle.rescue_time(), Color("ffd24a"))
		if Heroes.is_hero(villager) and not villager.indoors:
			draw_circle(head + Vector2(0, -9), 4.0, Color("ffd75e"))
		if villager.health < 0.9 and villager.task != Villager.Task.DOWN and not villager.indoors:
			_bar(head, villager.health, Color("7fce6a"))
	for post in sim.heroes.posts:
		var foot := Iso.cell_to_world(post)
		draw_line(foot, foot + Vector2(0, -34), Color("5d4c40"), 2.5)
		draw_colored_polygon([foot + Vector2(0, -34), foot + Vector2(18, -28), foot + Vector2(0, -21)], Color("e0a83c"))
	if sim.battle.order != Battle.Order.NONE:
		var foot := Iso.cell_to_world(sim.battle.flag)
		draw_line(foot, foot + Vector2(0, -46), Color("5d4c40"), 3.0)
		draw_colored_polygon([foot + Vector2(0, -46), foot + Vector2(26, -38), foot + Vector2(0, -28)], FLAG_COLORS[sim.battle.order])


func _bar(middle: Vector2, part: float, color: Color) -> void:
	draw_rect(Rect2(middle - Vector2(13, 3), Vector2(26, 5)), Color("2b2320"))
	draw_rect(Rect2(middle - Vector2(12, 2), Vector2(24.0 * clampf(part, 0.0, 1.0), 3)), color)
