class_name SpeedBar
extends HBoxContainer
## ปุ่มหยุดและเร่งเวลา: เว้นวรรคหยุดหรือเดินต่อ < ช้าลง > เร็วขึ้น เลข 1 ถึง 9 เป็นของแถบก่อสร้าง

const SPEEDS: Array[float] = [0.0, 1.0, 2.0, 4.0]
const GLYPHS: Array[StringName] = [&"pause", &"play", &"fast", &"faster"]
const TIPS: Array[String] = ["หยุดหรือเดินเวลาต่อ (เว้นวรรค)", "ความเร็วปกติ", "เร็ว 2 เท่า (< > ปรับช้าเร็ว)", "เร็ว 4 เท่า (< > ปรับช้าเร็ว)"]
const BUTTON := 32.0
## ที่มุมซ้ายบนของ SimpleTown (T170) ซึ่งไม่มีนาฬิกา
const CORNER := Vector2(16.0, 12.0)
const KEYS: Dictionary[int, int] = {KEY_COMMA: -1, KEY_PERIOD: 1}

## ตัวคูณเวลาในเกม 0 คือหยุด ยังสร้างและสั่งงานได้
var speed: float:
	get:
		return SPEEDS[_selected]
var _selected := 1
var _before_pause := 1
var _buttons: Array[Button] = []
## ที่ว่างรอบนาฬิกา เมาส์เข้ามาแล้วปุ่มทั้งแถวจึงออกมา ปกติเหลือปุ่มของความเร็วที่ใช้อยู่
var nook: Control:
	set(to):
		nook = to
		_unfold(to == null)
var _is_open := true
## บอกความเร็วที่ไม่ปกติ มีเฉพาะเมื่อเรียก stand_alone()
var _news: PanelContainer
var _words := Kit.label("", 14)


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


## อยู่มุมซ้ายบนโดยไม่มีนาฬิกา ทุกปุ่มเห็นตลอด และบอกเมื่อหยุดหรือเร่งอยู่
func stand_alone() -> void:
	nook = null
	position = CORNER
	_news = PanelContainer.new()
	_news.theme_type_variation = &"NotePanel"
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_child(_words)
	add_child(_news)
	_tell()


func _tell() -> void:
	if _news == null:
		return
	_news.visible = speed != 1.0
	_words.text = "หยุดเวลาอยู่" if speed == 0.0 else "เร็ว %d เท่า" % roundi(speed)
	Kit.tint(_words, Kit.BAD if speed == 0.0 else Kit.GOOD)
	reset_size()


func _process(_delta: float) -> void:
	if nook == null:
		return
	var is_near := nook.get_global_rect().merge(get_global_rect()).grow(4.0).has_point(get_global_mouse_position())
	if is_near != _is_open:
		_unfold(is_near)


func _unfold(on: bool) -> void:
	_is_open = on
	for i in _buttons.size():
		_buttons[i].visible = on or i == _selected
	reset_size()


func pause() -> void:
	_select(0)


func resume() -> void:
	if _selected == 0:
		_select(_before_pause)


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
	_tell()
	if not _is_open:
		_unfold(false)
