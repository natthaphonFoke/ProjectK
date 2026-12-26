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
	_add_button("เขตตัดไม้", BuildController.Tool.ZONE_WOOD)
	_add_button("เขตขุดหิน", BuildController.Tool.ZONE_STONE)
	_add_button("ยกเลิกเขต", BuildController.Tool.ZONE_CLEAR)
	controller.tool_changed.connect(_refresh)
	controller.town.stock.changed.connect(_refresh)
	_refresh()


func _add_button(text: String, tool: BuildController.Tool, type: StringName = &"") -> void:
	var button := Button.new()
	button.text = text
	if type:
		button.text += "\n" + Goods.describe(BuildingTypes.cost_of(type))
	button.add_theme_font_size_override(&"font_size", 14)
	button.toggle_mode = true
	# ไม่รับโฟกัส เพื่อให้ปุ่มลูกศรใช้เลื่อนกล้องได้เสมอ
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(96, 52)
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
		var type: StringName = button.get_meta(&"type")
		var affordable := type.is_empty() \
			or _controller.town.stock.missing(BuildingTypes.cost_of(type)).is_empty()
		button.modulate = Color.WHITE if affordable else Color(1.0, 0.55, 0.5)
