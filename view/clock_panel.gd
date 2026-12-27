class_name ClockPanel
extends Control
## นาฬิกามุมซ้ายบน: หน้าปัดฟ้าหมุนตามเวลา เข็มชี้ด้านบน ข้างๆ คือวัน ฤดู และเวลา

const DIAL := 84.0

var _dial := Kit.image(Kit.picture(&"dial"), DIAL * 0.86)
var _season := Kit.image(null, 20.0)
var _day := Kit.label("", 15)
var _time := Kit.label("", 15)
var _night := Kit.image(Kit.glyph(&"night"), 14.0)
var _shown_season := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var note := PanelContainer.new()
	note.theme_type_variation = &"NotePanel"
	note.position = Vector2(DIAL - 6.0, 6.0)
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(note)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.x = 4.0
	row.add_child(gap)
	for part: Control in [_season, _day, _time, _night]:
		row.add_child(part)
	_time.custom_minimum_size.x = 42.0
	Kit.tint(_time, Kit.SOFT)
	var back := Kit.image(Kit.frame(&"round"), DIAL)
	add_child(back)
	back.size = Vector2(DIAL, DIAL)
	add_child(_dial)
	_dial.position = Vector2.ONE * DIAL * 0.07
	_dial.size = Vector2.ONE * DIAL * 0.86
	_dial.pivot_offset = _dial.size / 2.0
	var ring := Kit.image(Kit.picture(&"dial_ring"), DIAL)
	ring.position = Vector2(-1.0, -5.0)
	add_child(ring)
	ring.size = Vector2(DIAL + 2.0, DIAL + 7.0)
	for part: Control in [back, _dial, ring]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


## asleep คือจำนวนคนที่หลับอยู่ skipping คือกำลังเร่งข้ามคืน
func show_time(day: int, hour: float, season: Seasons.Kind, asleep: int, skipping: bool, note: String) -> void:
	_dial.rotation = (hour - 12.0) / 24.0 * TAU
	if _shown_season != season:
		_shown_season = season
		_season.texture = Kit.picture("season_%d" % season)
		_season.tooltip_text = Seasons.NAMES[season]
	# แสดงทีละ 10 นาที จะได้อ่านทันตอนเร่งเวลา
	var minutes := int(hour * 6.0) * 10
	_put(_day, "วันที่ %d" % day)
	_put(_time, "%02d:%02d" % [minutes / 60, minutes % 60])
	_night.visible = skipping
	var tip := "วันที่ %d %s" % [day, Seasons.NAMES[season]]
	if asleep > 0:
		tip += "\nหลับอยู่ %d คน" % asleep
	if skipping:
		tip += "\nกำลังข้ามคืน"
	if note:
		tip += "\n" + note
	tooltip_text = tip


## ป้ายจัดตัวอักษรใหม่ทุกครั้งที่ตั้งข้อความ จึงตั้งเมื่อเปลี่ยนเท่านั้น
static func _put(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text
