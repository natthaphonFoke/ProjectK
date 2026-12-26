class_name BuildBar
extends HBoxContainer
## แถบเลือกเครื่องมือก่อสร้าง กดปุ่มเดิมซ้ำเพื่อยกเลิก

var _controller: BuildController
var _buttons: Array[Button] = []


func setup(controller: BuildController) -> void:
	_controller = controller
	_add_button("ถนน", BuildController.Tool.ROAD)
	for type in BuildingTypes.BUILDABLE:
		_add_button(BuildingTypes.NAMES[type], BuildController.Tool.BUILDING, type)
	_add_button("รื้อ", BuildController.Tool.DEMOLISH)
	controller.tool_changed.connect(_refresh)


func _add_button(text: String, tool: BuildController.Tool, type: StringName = &"") -> void:
	var button := Button.new()
	button.text = text
	button.toggle_mode = true
	# ไม่รับโฟกัส เพื่อให้ปุ่มลูกศรใช้เลื่อนกล้องได้เสมอ
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(88, 40)
	button.set_meta(&"tool", tool)
	button.set_meta(&"type", type)
	button.pressed.connect(func() -> void:
		if _is_active(button):
			_controller.select_tool(BuildController.Tool.NONE)
		else:
			_controller.select_tool(tool, type))
	add_child(button)
	_buttons.append(button)


func _is_active(button: Button) -> bool:
	return button.get_meta(&"tool") == _controller.tool \
		and button.get_meta(&"type") == _controller.building_type


func _refresh() -> void:
	for button in _buttons:
		button.set_pressed_no_signal(_is_active(button))
