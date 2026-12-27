class_name HoverPanel
extends PanelContainer
## บอกว่าใต้เมาส์คืออะไร มุมขวาล่าง หลบไปทางซ้ายเมื่อหน้าต่างด้านขวายาวลงมาถึง

## กว้างสุดเท่านี้ ข้อความสั้นได้แผ่นเล็ก
const WIDTH := 236.0
const GAP := 8.0
const MARGIN := 14.0
const LOW := 116.0
const RAISED := 164.0

## คอลัมน์หน้าต่างด้านขวา
var side: Control
var _what := _create_label(Kit.INK)
var _problem := _create_label(Kit.BAD)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 2)
	add_child(box)
	box.add_child(_what)
	box.add_child(_problem)


## problem คือเหตุที่วางตรงนี้ไม่ได้ ว่างถ้าไม่มี
func show_text(what: String, problem := "") -> void:
	visible = what != "" or problem != ""
	_what.text = what
	_fit(_what)
	_what.visible = what != ""
	_problem.text = problem
	_fit(_problem)
	_problem.visible = problem != ""


func _process(_delta: float) -> void:
	if not visible:
		return
	reset_size()
	var is_blocked := side != null and side.position.y + side.size.y > position.y - GAP
	var right := -MARGIN - (side.size.x + GAP if is_blocked else 0.0)
	# หลบขึ้นไปพ้นถาดก่อสร้างด้วย
	var bottom := -RAISED if is_blocked else -LOW
	if offset_right != right or offset_bottom != bottom:
		offset_left = right - size.x
		offset_right = right
		offset_top = bottom - size.y
		offset_bottom = bottom


static func _fit(label: Label) -> void:
	var font := label.get_theme_font(&"font")
	var wide := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 4.0
	label.custom_minimum_size.x = minf(wide, WIDTH)


static func _create_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Kit.tint(label, color)
	label.add_theme_font_size_override(&"font_size", 14)
	return label
