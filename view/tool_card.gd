class_name ToolCard
extends Button
## การ์ดเครื่องมือหนึ่งใบในแถบก่อสร้าง: ภาพกลมกับราคาเป็นภาพของ ชื่ออยู่ในคำอธิบายตอนชี้

const PICTURE := Vector2(66, 75)
const GLOW := Color("f2b83a")

var tool: BuildController.Tool
var type: StringName
var price := HBoxContainer.new()
## ความคืบหน้าของสิ่งที่ปลดล็อกด้วยไมตรี
var progress := Kit.bar(&"red", 8.0)
var is_pointed := false:
	set(on):
		is_pointed = on
		queue_redraw()
var _picture := TextureRect.new()
var _lock := Kit.image(Kit.glyph(&"lock"), 22.0)


func _init(picture: StringName) -> void:
	theme_type_variation = &"PlainButton"
	toggle_mode = true
	# ไม่รับโฟกัส เพื่อให้ปุ่มลูกศรใช้เลื่อนกล้องได้เสมอ
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(78.0, 97.0)
	_picture.texture = Kit.picture("card_" + picture)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.size = PICTURE
	_picture.position = Vector2((custom_minimum_size.x - PICTURE.x) / 2.0, 1.0)
	_picture.pivot_offset = PICTURE * Vector2(0.5, 0.9)
	price.add_theme_constant_override(&"separation", 1)
	price.alignment = BoxContainer.ALIGNMENT_CENTER
	price.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	price.offset_top = -21.0
	progress.position = Vector2(13.0, 82.0)
	progress.size = Vector2(52.0, 8.0)
	progress.hide()
	_lock.position = Vector2(28.0, 34.0)
	_lock.size = Vector2(22.0, 22.0)
	for part: Control in [_picture, price, progress, _lock]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


## ราคาหลายอย่างทำให้การ์ดกว้างขึ้น ไม่ชนการ์ดข้างๆ
func fit() -> void:
	custom_minimum_size.x = maxf(78.0, price.get_combined_minimum_size().x + 8.0) if price.visible else 78.0
	_picture.position.x = (custom_minimum_size.x - PICTURE.x) / 2.0


## ปิดไว้เพราะยังไม่ถึงยุคหรือไมตรีไม่พอ
func set_locked(on: bool) -> void:
	disabled = on
	_lock.visible = on
	price.visible = not on
	_picture.modulate = Color(0.86, 0.84, 0.8, 0.42) if on else Color.WHITE


func _process(delta: float) -> void:
	var want := 1.1 if button_pressed or is_hovered() and not disabled else 1.0
	if is_pointed:
		want = 1.06 + 0.06 * sin(Time.get_ticks_msec() / 180.0)
		queue_redraw()
	_picture.scale = _picture.scale.lerp(Vector2.ONE * want, minf(delta * 16.0, 1.0))


func _draw() -> void:
	if not (button_pressed or is_pointed):
		return
	var middle := Vector2(size.x / 2.0, 43.0)
	var strength := 1.0 if button_pressed else 0.6 + 0.4 * sin(Time.get_ticks_msec() / 180.0)
	for ring in 5:
		draw_circle(middle, 34.0 + ring * 2.4, Color(GLOW, strength * 0.24), true, -1.0, true)
	draw_circle(middle, 35.0, Color(GLOW, strength), false, 4.0, true)
