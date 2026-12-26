class_name MessageLog
extends VBoxContainer
## ข้อความแจ้งเหตุการณ์มุมซ้าย หายไปเองเมื่อครบเวลา

const SECONDS := 10.0
const MAX_LINES := 6


func post(text: String, color := Color.WHITE) -> void:
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.add_theme_constant_override(&"outline_size", 5)
	label.add_theme_color_override(&"font_outline_color", Color(0, 0, 0, 0.8))
	add_child(label)
	# เอาออกทันที เพราะข้อความอาจมาหลายเรื่องในเฟรมเดียว
	while get_child_count() > MAX_LINES:
		var oldest := get_child(0)
		remove_child(oldest)
		oldest.queue_free()
	var tween := label.create_tween()
	tween.tween_interval(SECONDS)
	tween.tween_callback(label.queue_free)
