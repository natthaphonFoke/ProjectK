class_name ToolCard
extends Button
## วงกลมขาวหนึ่งวงในแถบก่อสร้าง: ภาพล้นขอบบนได้ มีเลขปุ่มลัดมุมซ้ายล่าง ที่เลือกอยู่เป็นวงทองใหญ่ขึ้น
## ตัวเลือกย่อยมีชื่อและราคาใต้วง ตัวหมวดมีจุดทองใต้วงแทน

const GROWN := 1.13
const NAME_SPACE := 19.0
const PRICE_SPACE := 21.0
const DOT_SPACE := 11.0

var tool: BuildController.Tool
var type: StringName
## ลำดับทางเดินใน BuildController.ROADS เฉพาะการ์ดทาง
var choice := -1
var price := HBoxContainer.new()
## ความคืบหน้าของสิ่งที่ปลดล็อกด้วยไมตรี
var progress := Kit.bar(&"red", 7.0)
## วงกลมกว้างเท่านี้
var across: float
## หมวดที่เปิดอยู่หรือมีของที่กำลังใช้
var is_picked := false:
	set(on):
		is_picked = on
		queue_redraw()
var is_pointed := false:
	set(on):
		is_pointed = on
		queue_redraw()
var _key: String
## มีเรื่องรออยู่ในนี้ เห็นเป็นจุดแดงมุมขวาบน
var has_news := false:
	set(on):
		if has_news != on:
			has_news = on
			_mark.queue_redraw()
var _mark := Control.new()
## วงกลมกับภาพ ขยายได้โดยไม่ดันของข้างๆ
var _disc := Control.new()
var _picture := TextureRect.new()
var _lock := Kit.image(Kit.glyph(&"lock"), 26.0)
var _name := Label.new()
var _pill := PanelContainer.new()


## title ว่างคือปุ่มหมวดหรือเครื่องมือ มีชื่อคือตัวเลือกย่อย
func _init(texture: Texture2D, width: float, key := "", title := "") -> void:
	across = width
	_key = key
	theme_type_variation = &"PlainButton"
	toggle_mode = true
	# ไม่รับโฟกัส เพื่อให้ปุ่มลูกศรใช้เลื่อนกล้องได้เสมอ
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(width, width + (NAME_SPACE + PRICE_SPACE if title else DOT_SPACE))
	_disc.size = Vector2(width, width)
	_disc.pivot_offset = Vector2(width / 2.0, width * 0.62)
	_disc.draw.connect(_draw_disc)
	add_child(_disc)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_disc.add_child(_picture)
	show_picture(texture)
	_lock.size = Vector2(26.0, 26.0)
	_lock.position = Vector2(width / 2.0 - 13.0, width / 2.0 - 10.0)
	_lock.hide()
	_disc.add_child(_lock)
	var badge := Control.new()
	badge.draw.connect(_draw_badge.bind(badge))
	_disc.add_child(badge)
	_mark.draw.connect(_draw_mark)
	_disc.add_child(_mark)
	for part: Control in [_disc, _picture, _lock, badge, _mark, _name, _pill, price, progress]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if title.is_empty():
		return
	_name.text = title
	_name.add_theme_font_size_override(&"font_size", 13)
	_name.add_theme_color_override(&"font_color", Kit.LIGHT)
	_name.add_theme_color_override(&"font_outline_color", Color(0.05, 0.09, 0.12, 0.72))
	_name.add_theme_constant_override(&"outline_size", 6)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_name)
	_pill.theme_type_variation = &"PillPanel"
	price.add_theme_constant_override(&"separation", 1)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	_pill.add_child(price)
	add_child(_pill)
	progress.size = Vector2(width * 0.8, 7.0)
	progress.hide()
	add_child(progress)
	fit()


## การ์ดไม่มีชื่อไม่ได้ใช้ส่วนพวกนี้ ต้องคืนเอง
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _name.get_parent() == null:
		for part: Control in [_name, _pill, price, progress]:
			part.free()


func show_picture(texture: Texture2D) -> void:
	_picture.texture = texture
	if texture.get_height() > texture.get_width():
		# ส่วนล่างของภาพคือวงกลม ส่วนที่เกินโผล่พ้นขอบบน
		var high := across * texture.get_height() / texture.get_width()
		_picture.size = Vector2(across, high)
		_picture.position = Vector2(0.0, across - high)
	else:
		_picture.size = Vector2.ONE * across * 0.66
		_picture.position = Vector2.ONE * across * 0.17


## หน้าคนเต็มวง
func show_face(villager: Villager) -> void:
	if _picture.material == null:
		_picture.material = Kit.face_paint()
		_picture.size = Vector2.ONE * across * 0.94
		_picture.position = Vector2.ONE * across * 0.03
	_picture.texture = Portraits.of(villager)
	(_picture.material as ShaderMaterial).set_shader_parameter(&"health", villager.health)


## เปลี่ยนชื่อใต้วง ใช้กับการ์ดที่มีชื่ออยู่แล้ว
func rename(title: String) -> void:
	if _name.text != title:
		_name.text = title
		fit()


## ชื่อหรือราคายาวทำให้การ์ดกว้างขึ้น ไม่ชนการ์ดข้างๆ
func fit() -> void:
	_pill.visible = price.get_child_count() > 0 and not disabled
	_pill.reset_size()
	var wide := maxf(across + 10.0, _name.get_combined_minimum_size().x + 8.0)
	if _pill.visible:
		wide = maxf(wide, _pill.size.x + 4.0)
	custom_minimum_size.x = wide
	_disc.position.x = (wide - across) / 2.0
	_name.position = Vector2(0.0, across + 1.0)
	_name.size = Vector2(wide, NAME_SPACE)
	_pill.position = Vector2((wide - _pill.size.x) / 2.0, across + NAME_SPACE + 4.0)
	progress.position = Vector2((wide - progress.size.x) / 2.0, across + NAME_SPACE + 7.0)


## ปิดไว้เพราะยังไม่ถึงยุคหรือไมตรีไม่พอ
func set_locked(on: bool) -> void:
	disabled = on
	_lock.visible = on
	_picture.modulate = Color(1, 1, 1, 0.38) if on else Color.WHITE
	_disc.queue_redraw()


func _process(delta: float) -> void:
	var is_on := button_pressed or is_picked
	var want := GROWN if is_on else 1.07 if is_hovered() and not disabled else 1.0
	if is_pointed:
		want = 1.08 + 0.08 * sin(Time.get_ticks_msec() / 180.0)
		_disc.queue_redraw()
	if absf(_disc.scale.x - want) > 0.001:
		_disc.scale = _disc.scale.lerp(Vector2.ONE * want, minf(delta * 16.0, 1.0))
		# เส้นขอบและเงาอยู่ในวงเดียวกัน วาดใหม่ตอนเปลี่ยนสถานะเท่านั้น
		_disc.queue_redraw()


## จุดทองใต้หมวดที่เลือก
func _draw() -> void:
	_disc.queue_redraw()
	if is_picked and _name.text.is_empty():
		draw_circle(Vector2(size.x / 2.0, across * 1.05 + 8.0), 3.6, Kit.RING, true, -1.0, true)


func _draw_disc() -> void:
	var middle := Vector2.ONE * across / 2.0
	var is_on := button_pressed or is_picked
	for ring in 4:
		_disc.draw_circle(middle + Vector2(0, 1.6), across / 2.0 + 0.6 + ring * 1.3, Color(0.04, 0.08, 0.12, 0.055), true, -1.0, true)
	var fill := Kit.PICKED if is_on else Color("fff8e2") if is_hovered() and not disabled else Kit.PAPER
	_disc.draw_circle(middle, across / 2.0, fill, true, -1.0, true)
	var strength := 1.0 if is_on else 0.0
	if is_pointed:
		strength = 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
	if strength > 0.0:
		_disc.draw_circle(middle, across / 2.0 - 1.2, Color(Kit.RING, strength), false, 3.4, true)


func _draw_mark() -> void:
	if not has_news:
		return
	var middle := Vector2(across * 0.86, across * 0.14)
	_mark.draw_circle(middle, 8.0, Kit.PAPER, true, -1.0, true)
	_mark.draw_circle(middle, 6.0, Kit.BAD, true, -1.0, true)


func _draw_badge(badge: Control) -> void:
	if _key.is_empty():
		return
	var middle := Vector2(across * 0.15, across * 0.86)
	badge.draw_circle(middle, 8.6, Kit.BADGE, true, -1.0, true)
	var font := get_theme_font(&"font")
	var wide := font.get_string_size(_key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	badge.draw_string(font, middle + Vector2(-wide / 2.0, 4.4), _key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
