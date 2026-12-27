class_name LevelPicker
extends VBoxContainer
## เลือกระดับภัยของเมือง สามปุ่มพร้อมคำอธิบาย ใช้ตอนตั้งเมืองใหม่และในหน้าต่างบันทึก

signal chosen(level: Raids.Level)

const NAMES: Array[String] = ["สงบ", "ปกติ", "ท้าทาย"]
const HINTS: Array[String] = [
	"ไม่มีสัตว์ร้ายและโจร สร้างเมืองสบายๆ", "มีภัยเป็นพัก รับมือได้ถ้าช่วยกัน", "ภัยมาถี่และมากันเยอะ อาจเสียคนที่รัก",
]

var level := Raids.Level.NORMAL:
	set(value):
		level = value
		_show()
var buttons: Array[Button] = []
var _hint := Label.new()


func _init() -> void:
	add_theme_constant_override(&"separation", 4)
	var row := HBoxContainer.new()
	add_child(row)
	for i in NAMES.size():
		var button := Button.new()
		button.text = NAMES[i]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 32.0
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			level = i as Raids.Level
			chosen.emit(level))
		row.add_child(button)
		buttons.append(button)
	_hint.add_theme_font_size_override(&"font_size", 13)
	_hint.modulate = Color(1, 1, 1, 0.75)
	add_child(_hint)
	_show()


func _show() -> void:
	for i in buttons.size():
		buttons[i].set_pressed_no_signal(i == level)
	_hint.text = HINTS[level]
