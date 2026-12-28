class_name MessageLog
extends VBoxContainer
## ข้อความแจ้งเหตุการณ์มุมซ้ายล่าง เป็นแผ่นขาวเล็กมีสัญลักษณ์ หายไปเองเมื่อครบเวลา

const SECONDS := 10.0
const FADE_SECONDS := 0.6
const MAX_LINES := 6
## ขอบล่างปกติ ตอนแถวเครื่องมือสร้างออกมา และตอนที่ตัวเลือกย่อยลอยอยู่ข้างๆ
const LOW := 14.0
const ABOVE_BAR := 96.0
const RAISED := 220.0
## สัญลักษณ์ตามสีของเรื่อง
const GLYPHS: Dictionary[Color, StringName] = {Kit.GOOD: &"check", Kit.BAD: &"alert", Kit.WARN: &"alert", Kit.TITLE: &"star", Kit.BLUE: &"night"}


func _ready() -> void:
	add_theme_constant_override(&"separation", 4)


## หลบขึ้นไปเหนือตัวเลือกก่อสร้าง
func rise(gap: float) -> void:
	var bottom := -gap
	if offset_bottom != bottom:
		offset_top = bottom - size.y
		offset_bottom = bottom


func post(text: String, color := Kit.INK) -> void:
	var note := PanelContainer.new()
	note.theme_type_variation = &"NotePanel"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	note.add_child(row)
	var icon := Kit.image(Kit.glyph(GLYPHS.get(color, &"look")), 18.0)
	row.add_child(icon)
	row.add_child(Kit.label(text.trim_prefix("★ "), 14, color))
	for part: Control in [row, icon]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(note)
	# เอาออกทันที เพราะข้อความอาจมาหลายเรื่องในเฟรมเดียว
	while get_child_count() > MAX_LINES:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var tween := note.create_tween()
	tween.tween_interval(SECONDS)
	tween.tween_property(note, "modulate:a", 0.0, FADE_SECONDS)
	tween.tween_callback(note.queue_free)
