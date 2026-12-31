class_name Announcer
extends Control
## ป้ายประกาศใต้แถบของเมื่อเกิดเรื่องใหญ่ เป็นแถบขาวแบบเดียวกับแถบเตือนภัย ช่องสีซ้ายมีตราหรือหน้าคน
## บรรทัดเล็กบอกว่าเกิดอะไร บรรทัดใหญ่คือใจความ เส้นบางขอบล่างบอกว่าป้ายจะอยู่อีกนานแค่ไหน เรื่องอันตรายแซงคิวเสมอ

enum Kind { DANGER, SUCCESS, ERA, HERO, FESTIVAL, LOSS }

## สีของช่องซ้าย
const CLOTHS: Dictionary[Kind, Color] = {
	Kind.DANGER: Kit.LINE_RED, Kind.SUCCESS: Kit.LINE_GREEN, Kind.ERA: Kit.LINE_BLUE,
	Kind.HERO: Color("7a57b0"), Kind.FESTIVAL: Color("d0607c"), Kind.LOSS: Kit.LINE_SLATE}
const EMBLEMS: Dictionary[Kind, StringName] = {
	Kind.DANGER: &"swords", Kind.SUCCESS: &"shield", Kind.ERA: &"tower", Kind.HERO: &"star", Kind.FESTIVAL: &"festival", Kind.LOSS: &"heart"}
## สีบรรทัดเล็ก เข้มพอให้อ่านบนพื้นขาว
const SMALL: Dictionary[Kind, Color] = {
	Kind.DANGER: Kit.LINE_RED, Kind.SUCCESS: Kit.LINE_GREEN, Kind.ERA: Kit.LINE_BLUE,
	Kind.HERO: Color("7a57b0"), Kind.FESTIVAL: Color("b8456a"), Kind.LOSS: Kit.LINE_SLATE}
## สีเส้นเวลาที่ขอบล่าง
const EDGES: Dictionary[Kind, Color] = {
	Kind.DANGER: Color("e0a19b"), Kind.SUCCESS: Color("93c0ab"), Kind.ERA: Color("93b2d5"),
	Kind.HERO: Color("bcaad6"), Kind.FESTIVAL: Color("e7aebc"), Kind.LOSS: Color("a2a9b3")}
const SECONDS: Dictionary[Kind, float] = {Kind.DANGER: 4.2, Kind.SUCCESS: 3.8, Kind.ERA: 5.0, Kind.HERO: 4.6, Kind.FESTIVAL: 4.2, Kind.LOSS: 4.6}
const MOST_WAITING := 3
const HEIGHT := 60.0
const DISC := 40.0
const TEXT_WIDTH := 340.0
const BIG := 20
const SMALL_SIZE := 13
const LINE_HEIGHT := 3.0
## มุมมนของป้าย เส้นเวลาหยุดก่อนถึงมุม
const ROUND := 12.0
const OPEN_SECONDS := 0.32
const CLOSE_SECONDS := 0.30
## เลื่อนลงมาจากใต้แถบของกี่จุด
const DROP := 22.0
## กลางป้ายอยู่ห่างขอบบนของจออย่างน้อยเท่านี้ และขอบบนของป้ายอยู่เหนือกลางป้ายเท่านี้
const TOP := 88.0
const REACH_UP := HEIGHT / 2.0
const GAP := 10.0

## แถบกลางจอด้านบนที่ป้ายต้องอยู่ข้างใต้เมื่อแถบนั้นแสดงอยู่
var below: Control
## แถวซ้ายที่แถบเตือนภัยอยู่ ป้ายอันตรายหดไปทางนั้นตอนหาย
var nook: Control

## มีหน้าต่างเปิดอยู่ไหม ถ้ามี เรื่องที่ไม่อันตรายรอจนปิด
var is_busy := Callable()

var _top := TOP
var _waiting: Array[Dictionary] = []
var _shown: Dictionary = {}
var _age := 0.0
var _card: PanelContainer
var _line: ColorRect


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## small บอกว่าเกิดอะไร big คือใจความ who คือคนที่ขึ้นหน้าในช่องสี
func announce(kind: Kind, small: String, big: String, who: Villager = null) -> void:
	var news := {"kind": kind, "small": small, "big": big, "who": who}
	if kind == Kind.DANGER:
		# เรื่องที่กำลังแสดงอยู่ถูกพับเก็บทันที
		_waiting.push_front(news)
		if not _shown.is_empty() and _shown.kind != Kind.DANGER:
			fold()
	else:
		_waiting.append(news)
	while _waiting.size() > MOST_WAITING:
		_waiting.pop_back()


## พับป้ายที่กำลังแสดงอยู่ทันที หน้าต่างกลางจอที่เพิ่งเปิดจะได้ไม่ถูกบัง
func fold() -> void:
	if not _shown.is_empty():
		_age = maxf(_age, OPEN_SECONDS + SECONDS[_shown.kind])


func is_showing() -> bool:
	return not _shown.is_empty()


## ป้ายอันตรายกำลังขึ้นหรือรอขึ้นอยู่
func is_warning() -> bool:
	return is_showing() and _shown.kind == Kind.DANGER or _waiting.any(func(news: Dictionary) -> bool: return news.kind == Kind.DANGER)


func _process(delta: float) -> void:
	if _shown.is_empty():
		if _waiting.is_empty() or _waiting[0].kind != Kind.DANGER and is_busy.is_valid() and is_busy.call():
			return
		_shown = _waiting.pop_front()
		_age = 0.0
		_top = _lowest()
		_raise_card()
	_age += delta
	_top = move_toward(_top, _lowest(), 260.0 * delta)
	if _age > OPEN_SECONDS + SECONDS[_shown.kind] + CLOSE_SECONDS:
		_shown = {}
		_card.queue_free()
		_card = null
	else:
		_place_card()
	queue_redraw()


func _raise_card() -> void:
	var kind: Kind = _shown.kind
	_card = PanelContainer.new()
	_card.theme_type_variation = &"TicketPanel"
	_card.custom_minimum_size.y = HEIGHT
	add_child(_card)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	_card.add_child(row)
	var face: TextureRect = Kit.portrait(_shown.who, DISC) if _shown.who else null
	row.add_child(Kit.stub(Kit.glyph(EMBLEMS[kind]), CLOTHS[kind], DISC, face))
	var room := MarginContainer.new()
	room.add_theme_constant_override(&"margin_left", 14)
	room.add_theme_constant_override(&"margin_right", 22)
	row.add_child(room)
	var lines := VBoxContainer.new()
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override(&"separation", -3)
	room.add_child(lines)
	lines.add_child(Kit.label(_shown.small, SMALL_SIZE, SMALL[kind]))
	var big := Kit.title(_shown.big, BIG)
	big.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	Kit.tint(big, Kit.INK)
	# ข้อความยาวย่อตัวหนังสือลงแทนการยืดป้าย
	var font := big.get_theme_font(&"font")
	var size_now := BIG
	while size_now > 15 and font.get_string_size(_shown.big, HORIZONTAL_ALIGNMENT_LEFT, -1, size_now).x > TEXT_WIDTH:
		size_now -= 1
	big.add_theme_font_size_override(&"font_size", size_now)
	lines.add_child(big)
	var over := Control.new()
	_card.add_child(over)
	_line = ColorRect.new()
	_line.color = EDGES[kind]
	over.add_child(_line)
	for part: Control in _card.find_children("*", "Control", true, false) + [_card]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _place_card() -> void:
	var held: float = OPEN_SECONDS + SECONDS[_shown.kind]
	var opened := ease(clampf(_age / OPEN_SECONDS, 0.0, 1.0), 0.28)
	var gone := clampf((_age - held) / CLOSE_SECONDS, 0.0, 1.0)
	_card.size = _card.get_combined_minimum_size()
	_card.modulate.a = minf(clampf(_age / 0.16, 0.0, 1.0), 1.0 - gone)
	var at := middle() - _card.size / 2.0 + Vector2(0, -DROP * (1.0 - opened))
	var small := 1.0
	if _shown.kind == Kind.DANGER and nook:
		at = at.lerp(nook.position, gone * gone)
		small = lerpf(1.0, 0.8, gone * gone)
	else:
		at.y -= DROP * gone * gone
	_card.position = at.round() if gone == 0.0 else at
	_card.scale = Vector2.ONE * small
	var start := HEIGHT - 2.0
	var left := clampf(1.0 - (_age - OPEN_SECONDS) / SECONDS[_shown.kind], 0.0, 1.0)
	_line.position = Vector2(start, _card.size.y - LINE_HEIGHT)
	_line.size = Vector2(maxf(_card.size.x - start - ROUND, 0.0) * left, LINE_HEIGHT)


## กลางป้ายบนจอ
func middle() -> Vector2:
	return Vector2(size.x / 2.0 + 42.0, _top)


func _lowest() -> float:
	if below and below.visible:
		return maxf(TOP, below.position.y + below.size.y + GAP + REACH_UP)
	return TOP


func _draw() -> void:
	if not _shown.is_empty() and _shown.kind == Kind.DANGER:
		_draw_warning_edges(_card.modulate.a)


## ขอบจอแดงวาบสองครั้ง
func _draw_warning_edges(alpha: float) -> void:
	var beat := maxf(0.0, sin(_age * 5.2)) * clampf(1.0 - _age / 1.25, 0.0, 1.0)
	var strong := Color(0.80, 0.08, 0.06, 0.42 * beat * alpha)
	var clear := Color(strong, 0.0)
	var deep := 120.0
	var full := size
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(full.x, 0), Vector2(full.x - deep, deep), Vector2(deep, deep)]), PackedColorArray([strong, strong, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2(0, full.y), full, full - Vector2(deep, deep), Vector2(deep, full.y - deep)]), PackedColorArray([strong, strong, clear, clear]))
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(deep, deep), Vector2(deep, full.y - deep), Vector2(0, full.y)]), PackedColorArray([strong, clear, clear, strong]))
	draw_polygon(PackedVector2Array([Vector2(full.x, 0), Vector2(full.x - deep, deep), full - Vector2(deep, deep), full]), PackedColorArray([strong, clear, clear, strong]))
