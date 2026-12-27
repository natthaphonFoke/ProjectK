class_name Announcer
extends Control
## ประกาศกลางจอด้านบนเมื่อเกิดเรื่องใหญ่ ผืนผ้าคลี่ออก มีวงตราขาวอยู่บนกลาง บรรทัดเล็กบอกว่าเกิดอะไร บรรทัดใหญ่คือใจความ
## แต่ละเหตุการณ์มีผ้าคนละแบบ (tools/ui/banners.py) และเคลื่อนไหวต่างกัน เรื่องอันตรายแซงคิวเสมอ

enum Kind { DANGER, SUCCESS, ERA, HERO, FESTIVAL, LOSS }

const CLOTHS: Dictionary[Kind, Texture2D] = {
	Kind.DANGER: preload("res://assets/ui/banners/danger.png"), Kind.SUCCESS: preload("res://assets/ui/banners/success.png"),
	Kind.ERA: preload("res://assets/ui/banners/era.png"), Kind.HERO: preload("res://assets/ui/banners/hero.png"),
	Kind.FESTIVAL: preload("res://assets/ui/banners/festival.png"), Kind.LOSS: preload("res://assets/ui/banners/loss.png")}
const EMBLEMS: Dictionary[Kind, StringName] = {
	Kind.DANGER: &"swords", Kind.SUCCESS: &"shield", Kind.ERA: &"tower", Kind.HERO: &"star", Kind.FESTIVAL: &"festival", Kind.LOSS: &"heart"}
## สีของบรรทัดเล็กและเส้นขอบตัวอักษร
const SMALL: Dictionary[Kind, Color] = {
	Kind.DANGER: Color("ffd9a0"), Kind.SUCCESS: Color("ffe9a8"), Kind.ERA: Color("ffe39a"), Kind.HERO: Color("ffe39a"), Kind.FESTIVAL: Color("fff0c8"), Kind.LOSS: Color("d4deea")}
const EDGES: Dictionary[Kind, Color] = {
	Kind.DANGER: Color("5c0f14"), Kind.SUCCESS: Color("0f4a2e"), Kind.ERA: Color("142e63"), Kind.HERO: Color("3a1a5c"), Kind.FESTIVAL: Color("84203c"), Kind.LOSS: Color("26303f")}
## เศษกระดาษและกลีบดอกที่โปรยลงมา
const FALLING: Dictionary[Kind, Array] = {
	Kind.SUCCESS: [Color("ffd24a"), Color("fff3c4"), Color("7fd089")], Kind.ERA: [Color("ffd24a"), Color("ffffff"), Color("6fa4ee")],
	Kind.HERO: [Color("ffe08a"), Color("fff8dc")], Kind.FESTIVAL: [Color("ff9db4"), Color("ffe3c2"), Color("ffc857"), Color("ff7f7f")]}
const SECONDS: Dictionary[Kind, float] = {Kind.DANGER: 4.2, Kind.SUCCESS: 3.8, Kind.ERA: 5.0, Kind.HERO: 4.6, Kind.FESTIVAL: 4.2, Kind.LOSS: 4.6}
const MOST_WAITING := 3
## ตำแหน่งในผืนผ้า หน่วยเป็นจุดบนจอ วัดจากกลางผ้า
const CLOTH := Vector2(580, 220)
const CLOTH_MIDDLE := Vector2(290, 144)
const EMBLEM := Vector2(0, -60)
const EMBLEM_RADIUS := 33.0
const TEXT_WIDTH := 340.0
const BIG := 27
const OPEN_SECONDS := 0.42
const CLOSE_SECONDS := 0.30
## กลางผ้าอยู่สูงจากขอบบนของจอเท่านี้ และปลายหอกอยู่เหนือกลางผ้าเท่านี้
const TOP := 196.0
const REACH_UP := 122.0

## แถบที่ผ้าต้องหลบลงไปอยู่ข้างใต้เมื่อแถบนั้นแสดงอยู่
var below: Control

var _top := TOP
var _waiting: Array[Dictionary] = []
var _shown: Dictionary = {}
var _age := 0.0
var _bits: Array[Dictionary] = []
var _big_font: Font = preload("res://assets/fonts/title.tres")
## ถือไว้ตลอดที่วาด ไม่งั้นภาพถูกปล่อยก่อนขึ้นจอ
var _emblem: Texture2D
var _portrait := Kit.portrait(null, EMBLEM_RADIUS * 2.0)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.hide()
	add_child(_portrait)


## small บอกว่าเกิดอะไร big คือใจความ who คือคนที่ขึ้นหน้าในวงตรา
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


## พับผืนที่กำลังแสดงอยู่ทันที หน้าต่างกลางจอที่เพิ่งเปิดจะได้ไม่ถูกบัง
func fold() -> void:
	if not _shown.is_empty():
		_age = maxf(_age, OPEN_SECONDS + SECONDS[_shown.kind])


func is_showing() -> bool:
	return not _shown.is_empty()


func _process(delta: float) -> void:
	if _shown.is_empty():
		if _waiting.is_empty():
			return
		_shown = _waiting.pop_front()
		_age = 0.0
		_top = _lowest()
		_scatter()
		_emblem = Kit.glyph(EMBLEMS[_shown.kind])
		_portrait.visible = _shown.who != null
		if _shown.who:
			_portrait.texture = Portraits.of(_shown.who)
	_age += delta
	_top = move_toward(_top, _lowest(), 260.0 * delta)
	for bit in _bits:
		bit.speed.y += 150.0 * delta
		bit.speed *= 1.0 - 1.1 * delta
		bit.spot += bit.speed * delta + Vector2(sin(_age * 3.0 + bit.turn) * 22.0 * delta, 0)
	if _age > OPEN_SECONDS + SECONDS[_shown.kind] + CLOSE_SECONDS:
		_shown = {}
		_bits.clear()
		_portrait.hide()
	queue_redraw()


func _scatter() -> void:
	_bits.clear()
	var colors: Array = FALLING.get(_shown.kind, [])
	if colors.is_empty():
		return
	for i in 70:
		var side := -1.0 if i % 2 else 1.0
		_bits.append({"spot": Vector2(side * randf_range(20, 190), randf_range(-70, -30)), "speed": Vector2(side * randf_range(20, 330), randf_range(-190, -30)),
			"turn": randf() * TAU, "spin": randf_range(-6, 6), "size": randf_range(3.2, 6.4), "color": colors[i % colors.size()]})


## กลางผ้าบนจอ อยู่ใต้แถบคลังและแถบเตือนภัย
func middle() -> Vector2:
	return Vector2(size.x / 2.0 + 42.0, _top)


func _lowest() -> float:
	return maxf(TOP, below.position.y + below.size.y + REACH_UP) if below and below.visible else TOP


func _draw() -> void:
	if _shown.is_empty():
		return
	var kind: Kind = _shown.kind
	var held := OPEN_SECONDS + SECONDS[kind]
	var opened := ease(clampf(_age / OPEN_SECONDS, 0.0, 1.0), 0.28)
	var gone := clampf((_age - held) / CLOSE_SECONDS, 0.0, 1.0)
	var alpha := minf(clampf(_age / 0.16, 0.0, 1.0), 1.0 - gone)
	var at := middle()
	if kind == Kind.DANGER:
		_draw_warning_edges(alpha)
		at += Vector2(sin(_age * 46.0), cos(_age * 39.0)) * 5.0 * maxf(0.0, 1.0 - _age / 0.65)
	elif kind == Kind.LOSS:
		at.y -= 10.0 * (1.0 - opened)
	at.y -= 26.0 * gone * gone
	if kind in [Kind.ERA, Kind.HERO, Kind.SUCCESS]:
		_draw_rays(at + EMBLEM, alpha * opened, SMALL[kind])
	# ผ้าคลี่ออกจากตรงกลางไปสองข้าง
	var wide := lerpf(0.12, 1.0, opened)
	draw_set_transform(at, 0.0, Vector2(wide, 1.0 + 0.10 * sin(opened * PI)))
	draw_texture_rect(CLOTHS[kind], Rect2(-CLOTH_MIDDLE, CLOTH), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)
	_draw_text(at, kind, alpha * clampf((_age - 0.22) / 0.22, 0.0, 1.0))
	_draw_emblem(at + EMBLEM, kind, alpha)
	for bit in _bits:
		var fade: float = alpha * clampf(1.0 - (_age - 2.0) / 1.4, 0.0, 1.0)
		draw_set_transform(at + bit.spot, bit.turn + bit.spin * _age, Vector2(1.0, absf(cos(_age * 5.0 + bit.turn)) * 0.8 + 0.2))
		draw_rect(Rect2(-bit.size, -bit.size * 0.6, bit.size * 2.0, bit.size * 1.2), Color(bit.color, fade))
	draw_set_transform(Vector2.ZERO)


func _draw_text(at: Vector2, kind: Kind, alpha: float) -> void:
	if alpha <= 0.0:
		return
	var small_font := get_theme_default_font()
	var edge := Color(EDGES[kind], alpha)
	var big := BIG
	while big > 15 and _big_font.get_string_size(_shown.big, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > TEXT_WIDTH:
		big -= 1
	var from := at + Vector2(-TEXT_WIDTH / 2.0, -9.0)
	draw_string_outline(small_font, from, _shown.small, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, 13, 5, edge)
	draw_string(small_font, from, _shown.small, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, 13, Color(SMALL[kind], alpha))
	from.y += 28.0 - (BIG - big) * 0.4
	draw_string_outline(_big_font, from, _shown.big, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, big, 8, edge)
	draw_string(_big_font, from, _shown.big, HORIZONTAL_ALIGNMENT_CENTER, TEXT_WIDTH, big, Color(1, 1, 1, alpha))


## วงขาวเด้งขึ้นมาหลังผ้าเริ่มคลี่ เรื่องอันตรายเต้นเป็นจังหวะ
func _draw_emblem(at: Vector2, kind: Kind, alpha: float) -> void:
	var grown := clampf((_age - 0.08) / 0.34, 0.0, 1.0)
	var pop := 1.0 + 1.9 * pow(grown - 1.0, 3.0) + 0.9 * pow(grown - 1.0, 2.0) if grown > 0.0 else 0.0
	if kind == Kind.DANGER:
		pop *= 1.0 + 0.05 * maxf(0.0, sin(_age * 7.0))
	if pop <= 0.0:
		return
	var radius := EMBLEM_RADIUS * pop
	for ring in 3:
		draw_circle(at + Vector2(0, 2), radius + 1.0 + ring * 1.6, Color(0.04, 0.05, 0.10, 0.09 * alpha), true, -1.0, true)
	draw_circle(at, radius, Color(Kit.PAPER, alpha), true, -1.0, true)
	draw_arc(at, radius - 1.8, 0.0, TAU, 56, Color(EDGES[kind].lerp(SMALL[kind], 0.45), alpha), 2.4, true)
	if _shown.who:
		_portrait.scale = Vector2.ONE * pop
		_portrait.position = at - Vector2.ONE * radius
		_portrait.modulate.a = alpha
		return
	var room := radius * 1.36
	draw_texture_rect(_emblem, Rect2(at - Vector2.ONE * room / 2.0, Vector2.ONE * room), false, Color(1, 1, 1, alpha))


func _draw_rays(at: Vector2, alpha: float, color: Color) -> void:
	for i in 12:
		var turn := i * TAU / 12.0 + _age * 0.35
		var reach := 96.0 + 14.0 * sin(i * 2.4 + _age * 2.0)
		var side := Vector2.from_angle(turn + 0.10) * reach
		var other := Vector2.from_angle(turn - 0.10) * reach
		var fade := Color(color, 0.0)
		draw_polygon(PackedVector2Array([at, at + side, at + other]), PackedColorArray([Color(color, 0.85 * alpha), fade, fade]))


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
