class_name OrderBar
extends GridContainer
## ธงคำสั่งมุมขวาล่าง: เลือกแล้วคลิกที่จะปัก ชาวบ้านที่แข็งแรงมารวมตัวที่ธง ถอยไม่ต้องเลือกที่

const SIZE := 46.0
const FLAGS: Array[Array] = [
	[&"flag_red", BuildController.Tool.FLAG_ATTACK, KEY_Z, "ธงบุก (Z)\nคนที่แข็งแรงไปรวมที่ธงแล้วไล่ตามผู้บุกรุก"],
	[&"flag_blue", BuildController.Tool.FLAG_DEFEND, KEY_X, "ธงป้องกัน (X)\nคนที่แข็งแรงมายืนเฝ้ารอบธง ไม่ไล่ตามไปไกล"],
	[&"flag_gold", BuildController.Tool.FLAG_POST, KEY_V, "ธงเฝ้าย่าน (V)\nฮีโร่แบ่งกันลาดตระเวนรอบธงนี้ ปักได้ 4 ที่"],
]

var _controller: BuildController
var _buttons: Array[Button] = []
var _retreat := Button.new()
var _clear := Button.new()


func setup(controller: BuildController) -> void:
	_controller = controller
	for flag: Array in FLAGS:
		var button := _add(Button.new(), flag[0], flag[3])
		button.toggle_mode = true
		button.pressed.connect(_choose.bind(flag[1]))
		_buttons.append(button)
	_add(_retreat, &"retreat", "ถอย (C)\nทุกคนหลบเข้าบ้าน ไม่มีใครสู้").pressed.connect(_call_retreat)
	_add(_clear, &"undo", "เก็บธง\nให้แต่ละคนตัดสินใจเอง ธงเก็บเองเมื่อสงบแล้ว").pressed.connect(controller.sim.battle.clear_flag)
	controller.tool_changed.connect(_refresh)
	controller.sim.battle.flag_changed.connect(_refresh)
	for change: Signal in [controller.sim.heroes.risen, controller.sim.villager_joined, controller.sim.villager_died, controller.sim.villager_left]:
		change.connect(func(_who: Villager) -> void: _refresh.call_deferred())
	_refresh()


func _add(button: Button, symbol: StringName, tip: String) -> Button:
	Kit.dress_round(button, symbol, tip, SIZE)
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
