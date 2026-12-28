class_name SpeedBar
extends HBoxContainer
## ปุ่มหยุดและเร่งเวลา: เว้นวรรคหยุดหรือเดินต่อ < ช้าลง > เร็วขึ้น เลข 1 ถึง 9 เป็นของแถบก่อสร้าง

const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const GLYPHS: Array[StringName] = [&"pause", &"play", &"fast", &"faster"]
const TIPS: Array[String] = ["หยุดหรือเดินเวลาต่อ (เว้นวรรค)", "ความเร็วปกติ", "เร็ว 2 เท่า (< > ปรับช้าเร็ว)", "เร็ว 4 เท่า (< > ปรับช้าเร็ว)"]
const BUTTON := 32.0
const KEYS: Dictionary[int, int] = {KEY_COMMA: -1, KEY_PERIOD: 1}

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
var _skip: Button
## ที่ว่างรอบนาฬิกา เมาส์เข้ามาแล้วปุ่มทั้งแถวจึงออกมา ปกติเหลือปุ่มของความเร็วที่ใช้อยู่
var nook: Control:
	set(to):
		nook = to
		_unfold(false)
var _is_open := true


func _ready() -> void:
	var group := ButtonGroup.new()
	for i in SPEEDS.size():
		var button := Kit.round_button(GLYPHS[i], TIPS[i], Callable(), BUTTON)
		button.toggle_mode = true
		button.button_group = group
		button.pressed.connect(_press.bind(i))
		add_child(button)
		_buttons.append(button)
	_select(_selected)
	skips_nights = Settings.read("game", "skip_nights", true)
	var skip := Kit.round_button(&"night", "ข้ามคืน: เร่งเวลาเองเมื่อทุกคนหลับ เหลือแต่ยาม", Callable(), BUTTON)
	skip.toggle_mode = true
	skip.button_pressed = skips_nights
	skip.toggled.connect(func(on: bool) -> void:
		skips_nights = on
		Settings.write("game", "skip_nights", on))
	add_child(skip)
	_skip = skip


func _process(_delta: float) -> void:
	if nook == null:
		return
	var is_near := nook.get_global_rect().merge(get_global_rect()).grow(4.0).has_point(get_global_mouse_position())
	if is_near != _is_open:
		_unfold(is_near)


func _unfold(on: bool) -> void:
	_is_open = on
	_skip.visible = on
	for i in _buttons.size():
		_buttons[i].visible = on or i == _selected
	reset_size()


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
		_select(clampi(_selected + KEYS[key.physical_keycode], 1, SPEEDS.size() - 1))


## กดหยุดซ้ำคือเดินต่อ
func _press(index: int) -> void:
	_select(_before_pause if index == 0 and _selected == 0 else index)


func _select(index: int) -> void:
	if index != 0:
		_before_pause = index
	_selected = index
	_buttons[index].button_pressed = true
	if not _is_open:
		_unfold(false)
