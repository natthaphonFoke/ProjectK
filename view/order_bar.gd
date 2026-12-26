class_name OrderBar
extends HBoxContainer
## ธงคำสั่ง: เลือกแล้วคลิกที่จะปัก ชาวบ้านที่แข็งแรงมารวมตัวที่ธง ถอยไม่ต้องเลือกที่

const FLAGS: Array[Array] = [
	["ธงบุก (Z)", BuildController.Tool.FLAG_ATTACK, KEY_Z, "คนที่แข็งแรงไปรวมที่ธงแล้วไล่ตามผู้บุกรุก", Color("ff9a86")],
	["ธงป้องกัน (X)", BuildController.Tool.FLAG_DEFEND, KEY_X, "คนที่แข็งแรงมายืนเฝ้ารอบธง ไม่ไล่ตามไปไกล", Color("a8ccff")],
	["ธงเฝ้าย่าน (V)", BuildController.Tool.FLAG_POST, KEY_V, "ฮีโร่แบ่งกันลาดตระเวนรอบธงนี้ ปักได้ 4 ที่", Color("ffd98a")],
]

var _controller: BuildController
var _buttons: Array[Button] = []
var _retreat := Button.new()
var _clear := Button.new()


func setup(controller: BuildController) -> void:
	_controller = controller
	for flag: Array in FLAGS:
		var button := _add(Button.new(), flag[0], flag[3], flag[4])
		button.toggle_mode = true
		button.pressed.connect(_choose.bind(flag[1]))
		_buttons.append(button)
	_add(_retreat, "ถอย (C)", "ทุกคนหลบเข้าบ้าน ไม่มีใครสู้", Color.WHITE).pressed.connect(_call_retreat)
	_add(_clear, "เก็บธง", "ให้แต่ละคนตัดสินใจเอง ธงเก็บเองเมื่อสงบแล้ว", Color.WHITE).pressed.connect(controller.sim.battle.clear_flag)
	controller.tool_changed.connect(_refresh)
	controller.sim.battle.flag_changed.connect(_refresh)
	for change: Signal in [controller.sim.heroes.risen, controller.sim.villager_joined, controller.sim.villager_died, controller.sim.villager_left]:
		change.connect(func(_who: Villager) -> void: _refresh.call_deferred())
	_refresh()


func _add(button: Button, text: String, tip: String, color: Color) -> Button:
	button.text = text
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.self_modulate = color
	button.add_theme_font_size_override(&"font_size", 14)
	add_child(button)
	return button


func _choose(tool: BuildController.Tool) -> void:
	_controller.select_tool(BuildController.Tool.NONE if _controller.tool == tool else tool)


func _call_retreat() -> void:
	_controller.sim.battle.place_flag(Battle.Order.RETREAT, _controller.town.hall_cells()[0])


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed:
		return
	for flag: Array in FLAGS:
		if key.physical_keycode == flag[2] and (flag[1] != BuildController.Tool.FLAG_POST or _buttons[2].visible):
			_choose(flag[1])
	if key.physical_keycode == KEY_C:
		_call_retreat()


func _refresh() -> void:
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(_controller.tool == FLAGS[i][1])
	# ยังไม่มีฮีโร่ก็ยังไม่มีใครให้สั่งเฝ้า
	_buttons[2].visible = _controller.sim.heroes.count() > 0
	var order := _controller.sim.battle.order
	_clear.visible = order != Battle.Order.NONE
	_retreat.disabled = order == Battle.Order.RETREAT
