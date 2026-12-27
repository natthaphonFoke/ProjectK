class_name ClockPanel
extends Control
## นาฬิกามุมซ้ายบน: วงกลมขาวมีท้องฟ้าข้างใน ดวงอาทิตย์หรือดวงจันทร์เคลื่อนตามเวลา ข้างๆ คือวัน ฤดู และเวลา

const DIAL := 74.0
## สีฟ้าบนและล่างตามชั่วโมง
const SKY: Array[Array] = [
	[0.0, Color("1d2b5a"), Color("35508c")], [4.5, Color("2a3b72"), Color("6c78ae")], [6.5, Color("6f9fdc"), Color("ffc48c")], [9.0, Color("55b4ee"), Color("bfe8fb")],
	[16.0, Color("55b4ee"), Color("c6ebfa")], [18.0, Color("6a83cc"), Color("ff9f6a")], [20.0, Color("2a3b72"), Color("77679f")], [24.0, Color("1d2b5a"), Color("35508c")]]
const HILL := Color("83c05a")
const SUNRISE := 5.5
const SUNSET := 18.5

var _dial := Control.new()
var _season := Kit.image(null, 22.0)
var _day := Kit.label("", 15)
var _time := Kit.label("", 15)
var _night := Kit.image(Kit.glyph(&"night"), 16.0)
var _hour := 12.0
## เก็บไว้ที่นี่ เพราะภาพที่วาดเองจะหายถ้าไม่มีใครถือไว้
var _sun := Kit.picture(&"season_1")
var _moon := Kit.glyph(&"night")
var _shown_season := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	var note := PanelContainer.new()
	note.theme_type_variation = &"BarPanel"
	note.position = Vector2(DIAL - 16.0, 2.0)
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
	_dial.size = Vector2(DIAL, DIAL)
	_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dial.draw.connect(_draw_dial)
	add_child(_dial)


func _draw_dial() -> void:
	var middle := Vector2.ONE * DIAL / 2.0
	for ring in 4:
		_dial.draw_circle(middle + Vector2(0, 1.6), DIAL / 2.0 + 0.6 + ring * 1.3, Color(0.04, 0.08, 0.12, 0.055), true, -1.0, true)
	_dial.draw_circle(middle, DIAL / 2.0, Kit.PAPER, true, -1.0, true)
	var radius := DIAL / 2.0 - 5.0
	var top := SKY[0]
	var next := SKY[-1]
	for i in SKY.size() - 1:
		if _hour >= SKY[i][0] and _hour <= SKY[i + 1][0]:
			top = SKY[i]
			next = SKY[i + 1]
	var part := inverse_lerp(top[0], next[0], _hour)
	var high := (top[1] as Color).lerp(next[1], part)
	var low := (top[2] as Color).lerp(next[2], part)
	# ท้องฟ้าไล่สีเป็นรูปวงกลม
	var points := PackedVector2Array()
	var colors := PackedColorArray()
	for i in 48:
		var spot := Vector2.from_angle(TAU * i / 48.0)
		points.append(middle + spot * radius)
		colors.append(high.lerp(low, clampf(spot.y * 0.8 + 0.55, 0.0, 1.0)))
	_dial.draw_polygon(points, colors)
	# กลางวันดวงอาทิตย์ข้ามจากซ้ายไปขวา กลางคืนเป็นดวงจันทร์
	var is_day := _hour >= SUNRISE and _hour <= SUNSET
	var way := inverse_lerp(SUNRISE, SUNSET, _hour) if is_day else fposmod(_hour - SUNSET, 24.0) / (24.0 - SUNSET + SUNRISE)
	var spot := middle + Vector2(-cos(way * PI) * radius * 0.72, radius * 0.38 - sin(way * PI) * radius * 0.86)
	var size := 25.0 if is_day else 20.0
	_dial.draw_texture_rect(_sun if is_day else _moon, Rect2(spot - Vector2.ONE * size / 2.0, Vector2.ONE * size), false)
	var hill := PackedVector2Array()
	for i in 25:
		var x := lerpf(-0.86, 0.86, i / 24.0)
		hill.append(middle + Vector2(x, 0.46 - 0.09 * cos(x * 4.2)) * radius)
	for i in 23:
		hill.append(middle + Vector2.from_angle(lerpf(0.60, PI - 0.60, i / 22.0)) * radius)
	_dial.draw_colored_polygon(hill, HILL.darkened(0.0 if is_day else 0.42))
	_dial.draw_circle(middle, radius, Kit.PAPER, false, 2.0, true)


## asleep คือจำนวนคนที่หลับอยู่ skipping คือกำลังเร่งข้ามคืน
func show_time(day: int, hour: float, season: Seasons.Kind, asleep: int, skipping: bool, note: String) -> void:
	if absf(hour - _hour) > 0.05:
		_hour = hour
		_dial.queue_redraw()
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
