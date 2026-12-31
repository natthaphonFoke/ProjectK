class_name MessageLog
extends Control
## ข้อความสามระดับ: post เงียบ ลงข่าววันนี้อย่างเดียว / note ควรรู้ ขึ้นบรรทัดสั้นข้างวงข่าวด้วย / reply ตอบการกดของผู้เล่น ขึ้นใกล้เมาส์แล้วหาย
## เรื่องสีแดงขึ้นบรรทัดสั้นเสมอ เรื่องอันตรายจึงไม่เงียบ

const REPLY_SECONDS := 2.0
const WIDTH := 300.0
const LETTERS := 38
## สัญลักษณ์ตามสีของเรื่อง
const GLYPHS: Dictionary[Color, StringName] = {Kit.GOOD: &"check", Kit.BAD: &"alert", Kit.WARN: &"alert", Kit.TITLE: &"star", Kit.BLUE: &"night"}
## เลขของสีในเซฟ เพิ่มท้ายได้อย่างเดียว
const TONES: Array[Color] = [Kit.INK, Kit.GOOD, Kit.BAD, Kit.WARN, Kit.TITLE, Kit.BLUE, Kit.SOFT]

var _sim: Simulation
var _dock: NoticeDock
var _reply := PanelContainer.new()
var _text := Kit.label("", 14)
var _left := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reply.theme_type_variation = &"NotePanel"
	_reply.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reply.add_child(_text)
	_reply.hide()
	add_child(_reply)


func setup(sim: Simulation, dock: NoticeDock) -> void:
	_sim = sim
	_dock = dock


func post(text: String, color := Kit.INK, at := Town.NOWHERE, group := "", many := "") -> void:
	note("" if color != Kit.BAD else text, text, color, at, group, many)


## short คือบรรทัดสั้นที่ขึ้นข้างวง text คือเรื่องเต็มในข่าว
func note(short: String, text: String, color := Kit.WARN, at := Town.NOWHERE, group := "", many := "") -> void:
	_sim.news.add(_sim.ticks, text.trim_prefix("★ "), maxi(TONES.find(color), 0), at, group, many)
	if short and _dock:
		_dock.say(&"news", short if short.length() <= LETTERS else short.left(LETTERS - 1) + "…", color)


func reply(text: String, color := Kit.INK) -> void:
	_text.text = text
	Kit.tint(_text, color)
	var font := _text.get_theme_font(&"font")
	_text.custom_minimum_size.x = minf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 4.0, WIDTH)
	_left = REPLY_SECONDS + text.length() * 0.035
	_reply.show()
	_reply.reset_size()
	_place.call_deferred()


func _place() -> void:
	_reply.reset_size()
	_reply.global_position = WindowGrip.fit(_reply, get_global_mouse_position() + Vector2(16, -_reply.size.y - 10.0))


func _process(delta: float) -> void:
	if not _reply.visible:
		return
	_left -= delta
	_reply.modulate.a = clampf(_left / 0.3, 0.0, 1.0)
	_reply.visible = _left > 0.0
