class_name StrikeBanner
extends PanelContainer
## แถบแดงใต้แถบบนระหว่างที่ชาวบ้านหยุดงานเพราะเช็คเกินกำหนด (T167) ไม่บังการเล่น กดแล้วเปิดหน้ารับซื้อ

signal pressed

const TEXT := "ชาวบ้านหยุดงาน! มีเช็คเกินกำหนดจ่าย"
const TOP := 54.0


func setup(cheques: ChequeManager) -> void:
	var paper := Kit.patch(Kit.LINE_RED, 12, 14.0, 4.0)
	paper.shadow_size = 5
	paper.shadow_color = Color(0, 0, 0, 0.25)
	add_theme_stylebox_override(&"panel", paper)
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = TOP
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 8)
	add_child(row)
	for part: Control in [Kit.image(Kit.glyph(&"alert"), 20.0), Kit.label(TEXT, 16, Kit.LIGHT)]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(part)
	tooltip_text = "กดเพื่อไปจ่ายเช็ค จ่ายใบที่เกินกำหนดครบแล้วกลับมาทำงานทันที"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cheques.strike_changed.connect(func(is_on: bool) -> void: visible = is_on)
	visible = cheques.is_on_strike


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
