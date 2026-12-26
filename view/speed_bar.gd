class_name SpeedBar
extends HBoxContainer
## ปุ่มหยุดและเร่งเวลา: เว้นวรรคหยุด/เดินต่อ, 1 2 3 เลือกความเร็ว

const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const LABELS: Array[String] = ["หยุด", "1x", "2x", "4x"]
const KEYS: Dictionary[int, int] = {KEY_1: 1, KEY_2: 2, KEY_3: 3}

## ความเร็วตอนกลางคืนที่ทุกคนหลับ และตอนที่เหลือแค่คนนอนดึกหรือคนตื่นก่อน
const NIGHT_SPEED := 10.0
const LATE_SPEED := 3.0

## เปิดไว้แล้วเกมเร่งเองเมื่อทุกคนหลับ
var skips_nights := true
## ตัวคูณเวลาในเกม 0 คือหยุด ยังสร้างและสั่งงานได้
var speed: float:
	get:
		return SPEEDS[_selected]
var _selected := 1
var _before_pause := 1
var _buttons: Array[Button] = []


func _ready() -> void:
	var group := ButtonGroup.new()
	for i in SPEEDS.size():
		var button := Button.new()
		button.text = LABELS[i]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.x = 48
		button.tooltip_text = "เว้นวรรค" if i == 0 else "ปุ่ม %d" % i
		button.pressed.connect(_select.bind(i))
		add_child(button)
		_buttons.append(button)
	_select(_selected)
	skips_nights = Settings.read("game", "skip_nights", true)
	var skip := Button.new()
	skip.text = "ข้ามคืน"
	skip.tooltip_text = "เร่งเวลาเองเมื่อทุกคนหลับ เหลือแต่ยาม"
	skip.toggle_mode = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.button_pressed = skips_nights
	skip.toggled.connect(func(on: bool) -> void:
		skips_nights = on
		Settings.write("game", "skip_nights", on))
	add_child(skip)


func pause() -> void:
	_select(0)


## มีเรื่องด่วน กลับมาความเร็วปกติให้ผู้เล่นตั้งตัวทัน
func slow_down() -> void:
	if _selected > 1:
		_select(1)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_SPACE:
		_select(_before_pause if _selected == 0 else 0)
	elif KEYS.has(key.physical_keycode):
		_select(KEYS[key.physical_keycode])


func _select(index: int) -> void:
	if index != 0:
		_before_pause = index
	_selected = index
	_buttons[index].button_pressed = true
	_buttons[0].modulate = Color("ffd24a") if index == 0 else Color.WHITE
