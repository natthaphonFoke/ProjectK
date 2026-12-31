class_name EdgePings
extends Control
## เหตุร้ายที่อยู่นอกจอ: วงเล็กที่ขอบจอชี้ไปทางนั้น กดแล้วกล้องไปหา

signal chosen(villager: Villager)

const SIZE := 40.0
const MOST := 4
## ที่ว่างจากขอบจอ ไม่ทับนาฬิกา วงแจ้งเตือน และแถวปุ่มล่าง: ซ้าย บน ขวา ล่าง
const ROOM: Array[float] = [84.0, 74.0, 60.0, 124.0]
## ถูกตีแล้วยังชี้อยู่นานเท่านี้
const HIT_MSEC := 4000

var _sim: Simulation
var _camera: Camera3D
var _hits: Dictionary[int, int] = {}
var _buttons: Array[Button] = []


func setup(sim: Simulation, camera: Camera3D) -> void:
	_sim = sim
	_camera = camera
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	sim.raids.struck.connect(func(_enemy: Foe, victim: Villager) -> void: _hits[victim.id] = Time.get_ticks_msec())
	for i in MOST:
		var button := Button.new()
		button.theme_type_variation = &"PlainButton"
		button.focus_mode = Control.FOCUS_NONE
		button.size = Vector2(SIZE, SIZE)
		button.pivot_offset = button.size / 2.0
		button.expand_icon = true
		button.pressed.connect(func() -> void: chosen.emit(button.get_meta(&"who")))
		button.hide()
		add_child(button)
		_buttons.append(button)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var shown := 0
	for who in _sim.villagers:
		var is_down := who.task == Villager.Task.DOWN and who.partner == 0
		if shown == MOST or not is_down and now - _hits.get(who.id, -HIT_MSEC) >= HIT_MSEC:
			continue
		var at := Grid3D.to_world(who.position) + Vector3.UP
		var spot := _camera.unproject_position(at)
		var is_behind := _camera.is_position_behind(at)
		if not is_behind and Rect2(Vector2.ZERO, size).has_point(spot):
			continue
		var button := _buttons[shown]
		shown += 1
		button.set_meta(&"who", who)
		button.icon = CallSign.WOUNDED if is_down else CallSign.ATTACKED
		button.tooltip_text = "%s %s" % [who.name, "ล้มอยู่ รอคนไปช่วย" if is_down else "ถูกทำร้าย"]
		var place := edge_spot(spot, size, is_behind)
		button.position = place - button.size / 2.0
		button.set_meta(&"way", (place - size / 2.0).normalized())
	for i in MOST:
		_buttons[i].visible = i < shown
	queue_redraw()


## จุดที่เส้นจากกลางจอไปหาเหตุตัดขอบด้านใน
static func edge_spot(spot: Vector2, screen: Vector2, is_behind := false) -> Vector2:
	var middle := screen / 2.0
	var way := (spot - middle) * (-1.0 if is_behind else 1.0)
	if way.is_zero_approx():
		way = Vector2.DOWN
	var far := INF
	if way.x != 0.0:
		far = minf(far, ((screen.x - ROOM[2] if way.x > 0.0 else ROOM[0]) - middle.x) / way.x)
	if way.y != 0.0:
		far = minf(far, ((screen.y - ROOM[3] if way.y > 0.0 else ROOM[1]) - middle.y) / way.y)
	return middle + way * far


func _draw() -> void:
	for button in _buttons:
		if button.visible:
			var way: Vector2 = button.get_meta(&"way")
			var tip := button.position + button.size / 2.0 + way * (SIZE * 0.5 + 13.0)
			var side := way.orthogonal() * 8.0
			var shape := PackedVector2Array([tip, tip - way * 12.0 + side, tip - way * 12.0 - side])
			draw_colored_polygon(shape, Color("d63a2b"))
			shape.append(tip)
			draw_polyline(shape, Color("fff7ea"), 2.0, true)
