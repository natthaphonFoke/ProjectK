class_name HoverPanel
extends PanelContainer
## บอกว่าใต้เมาส์คืออะไร มุมขวาล่าง หลบไปทางซ้ายเมื่อหน้าต่างด้านขวายาวลงมาถึง

## กว้างสุดเท่านี้ ข้อความสั้นได้แผ่นเล็ก
const WIDTH := 236.0
const GAP := 8.0
const MARGIN := 14.0
const LOW := 14.0
const ABOVE_BAR := 100.0
const RAISED := 164.0
const DWELL := 0.7

## คอลัมน์หน้าต่างด้านขวา
var side: Control
## ขอบล่างตอนนี้ แถวเครื่องมือหรือเข็มทิศอยู่ข้างใต้จะสูงขึ้น
var low := LOW
var _name := _create_label(Kit.INK)
var _line := Kit.divider(0.0, true)
var _what := _create_label(Kit.INK)
var _problem := _create_label(Kit.BAD)
## แถวเครื่องหมายถูกและเครื่องหมายระวัง
var _tips := VBoxContainer.new()
var _shown := ""
## ขึ้นข้างเมาส์แทนมุมจอ และรอให้เมาส์หยุดนิ่งก่อน
var is_near := false
## ขึ้นข้างเมาส์ทันที ไม่รอให้หยุดนิ่ง
var is_instant := false
var _mouse := Vector2.ZERO
var _still := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override(&"separation", 3)
	add_child(box)
	_name.add_theme_font_override(&"font", preload("res://assets/fonts/title.tres"))
	_name.add_theme_font_size_override(&"font_size", 15)
	box.add_child(_name)
	_line.size_flags_horizontal = Control.SIZE_FILL
	box.add_child(_line)
	_tips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tips.add_theme_constant_override(&"separation", 2)
	box.add_child(_tips)
	box.add_child(_what)
	box.add_child(_problem)


## problem คือเหตุที่วางตรงนี้ไม่ได้ ว่างถ้าไม่มี
func show_text(what: String, problem := "") -> void:
	visible = what != "" or problem != ""
	# บรรทัดแรกคือชื่อ ที่เหลือเป็นรายละเอียดใต้เส้น
	_name.text = what.get_slice("\n", 0)
	_fit(_name, 15)
	_name.visible = what != ""
	_what.text = what.substr(_name.text.length()).strip_edges()
	_fit(_what)
	_what.visible = _what.text != ""
	_line.visible = _what.visible or _tips.visible or (_name.visible and problem != "")
	_problem.text = problem
	_fit(_problem)
	_problem.visible = problem != ""


## ดีและควรเลี่ยงของสิ่งที่ชี้หรือกำลังจะวาง เรียกก่อน show_text
func show_tips(good: PackedStringArray, bad: PackedStringArray) -> void:
	var key := "|".join(good) + "#" + "|".join(bad)
	_tips.visible = key != "#"
	if key == _shown:
		return
	_shown = key
	for row in _tips.get_children():
		_tips.remove_child(row)
		row.queue_free()
	for i in good.size() + bad.size():
		var is_good := i < good.size()
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override(&"separation", 5)
		var icon := Kit.image(Kit.glyph(&"check" if is_good else &"alert"), 17.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(icon)
		var text := _create_label(Kit.GOOD if is_good else Kit.WARN)
		text.text = good[i] if is_good else bad[i - good.size()]
		_fit(text, 13, WIDTH - 22.0)
		row.add_child(text)
		_tips.add_child(row)


func _process(delta: float) -> void:
	var mouse := get_global_mouse_position()
	_still = _still + delta if mouse.distance_to(_mouse) < 2.0 else 0.0
	_mouse = mouse
	modulate.a = 1.0
	if not visible:
		return
	reset_size()
	if is_near:
		modulate.a = 1.0 if is_instant else clampf((_still - DWELL) / 0.15, 0.0, 1.0) if get_viewport().gui_get_hovered_control() == null else 0.0
		global_position = WindowGrip.fit(self, mouse + Vector2(18, 18))
		return
	var is_blocked := side != null and side.position.y + side.size.y > position.y - GAP
	var right := -MARGIN - (side.size.x + GAP if is_blocked else 0.0)
	# หลบขึ้นไปพ้นถาดก่อสร้างด้วย
	var bottom := -maxf(RAISED, low) if is_blocked else -low
	if offset_right != right or offset_bottom != bottom:
		offset_left = right - size.x
		offset_right = right
		offset_top = bottom - size.y
		offset_bottom = bottom


static func _fit(label: Label, size := 13, most := WIDTH) -> void:
	var font := label.get_theme_font(&"font")
	var wide := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 4.0
	label.custom_minimum_size.x = minf(wide, most)


static func _create_label(color: Color) -> Label:
	var label := Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	Kit.tint(label, color)
	label.add_theme_font_size_override(&"font_size", 13)
	return label
