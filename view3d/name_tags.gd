class_name NameTags
extends CanvasLayer
## ป้ายชื่อเล็กเหนือหัวแบบเกมออนไลน์ วาดบนจอโดยตรงจึงคมเท่ากันทุกระยะ อยู่ใต้หน้าจอเมนู
## ฮีโร่มีวงระดับสีประจำสาย ชาวบ้านเห็นชื่อเมื่อซูมเข้าใกล้ ชี้เมาส์ที่ใครเห็นชื่อคนนั้นเสมอ ไกลแล้วจางไปเอง

enum Show { NONE, HEROES, EVERYONE }

const HERO_SIZE := 13
const SIZE := 12
const SMALL := 10
const BADGE := 7.5
## ระยะจากกล้องที่เริ่มจาง และระยะที่หายไป
const HERO_REACH := Vector2(44.0, 60.0)
const REACH := Vector2(20.0, 28.0)
## โหมดผจญภัยเห็นฮีโร่ไกลขึ้น โหมดพูดคุยเห็นทุกคนไกลขึ้น
const FAR_REACH := Vector2(62.0, 82.0)
const TALK_REACH := Vector2(42.0, 56.0)
## ใกล้กว่านี้เห็นอาชีพใต้ชื่อด้วย
const TRADE_REACH := Vector2(13.0, 18.0)
const OUTLINE := Color(0.05, 0.09, 0.12)
const HERO_NAME := Color("fff3cf")
const NAME := Color("ffffff")
const TRADE := Color("d6e6ea")
const FOE_NAME := Color("ff9d8c")
const CALL := Color("ffd24a")
## ป้ายที่ชนกันเลื่อนขึ้นได้กี่ชั้น เกินนั้นคนที่อยู่ไกลกว่าไม่ขึ้นชื่อ
const STACK := 2
const CHECK_SECONDS := 1.0

## ผู้เล่นเลือกในหน้าตั้งค่า
static var show_who := Show.EVERYONE
## กำลังสร้างเมือง เห็นเฉพาะคนที่ชี้
static var is_quiet := false
static var is_adventure := false
static var is_talking := false

var _sim: Simulation
var _people: Array[VillagerView3D]
var _foes: Dictionary
var _pointed: Callable
var _sheet := Control.new()
var _bold: Font = preload("res://assets/fonts/title.tres")
## คนที่มีเรื่องอยากคุย มีเครื่องหมาย ! หน้าชื่อในโหมดพูดคุย
var _callers: Dictionary[int, bool] = {}
var _until_check := 0.0


func _init(sim: Simulation, people: Array[VillagerView3D], foes: Dictionary, pointed: Callable) -> void:
	_sim = sim
	_people = people
	_foes = foes
	_pointed = pointed
	layer = 0
	_sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.draw.connect(_draw_tags)
	add_child(_sheet)


func _process(delta: float) -> void:
	_until_check -= delta
	if is_talking and _until_check <= 0.0:
		_until_check = CHECK_SECONDS
		_callers.clear()
		for who in _sim.villagers:
			if _sim.talks.urgency(who) >= Talks.PRESSING:
				_callers[who.id] = true
	_sheet.queue_redraw()


## เห็นชื่อชัดแค่ไหนที่ระยะนี้ 0 คือไม่เห็น
static func strength(is_hero: bool, far: float) -> float:
	if show_who == Show.NONE or is_quiet or (show_who == Show.HEROES and not is_hero and not is_talking):
		return 0.0
	var reach := TALK_REACH if is_talking else (FAR_REACH if is_adventure else HERO_REACH) if is_hero else REACH
	return 1.0 - smoothstep(reach.x, reach.y, far)


func _draw_tags() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var tags: Array[Dictionary] = []
	var screen := _sheet.get_rect().grow(20.0)
	var pointed: Villager = _pointed.call() if get_viewport().gui_get_hovered_control() == null else null
	for view in _people:
		var who := view.villager
		if not view.visible or who.indoors or who.task == Villager.Task.DOWN:
			continue
		var far := camera.global_position.distance_to(view.global_position)
		var is_hero := Heroes.is_hero(who)
		# คนที่มีข่าวด่วนเห็นชื่อเสมอ
		var has_news := who.task == Villager.Task.REPORT
		var wants_talk := is_talking and _callers.has(who.id) or has_news
		var alpha := 1.0 if who == pointed or has_news else strength(is_hero, far)
		if alpha < 0.03:
			continue
		var top := view.global_position + Vector3(0, view.tag_height(), 0)
		if camera.is_position_behind(top):
			continue
		var tag := {"at": camera.unproject_position(top), "far": 0.0 if who == pointed else far, "alpha": alpha, "text": who.name,
			"badge": "!" if wants_talk else str(Heroes.level_of(who)) if is_hero else "",
			"tint": CALL if wants_talk else SkillEffect.COLORS[who.hero] if is_hero else NAME, "color": HERO_NAME if is_hero else NAME, "is_hero": is_hero,
			"trade": "มีข่าวมาแจ้ง" if has_news else "หัวหน้าหมู่บ้าน" if _sim.elder.is_head(who) else VillagerPanel.trade_name(who), "trade_alpha": alpha * (1.0 if who == pointed or has_news else 1.0 - smoothstep(TRADE_REACH.x, TRADE_REACH.y, far))}
		if screen.has_point(tag.at):
			tags.append(tag)
	for view: FoeView3D in _foes.values():
		var in_fog := _sim.fog.enabled and not _sim.fog.is_explored(view.foe.cell())
		var far := camera.global_position.distance_to(view.global_position)
		var alpha := strength(true, far) if view.foe.spotted and view.visible and not in_fog else 0.0
		var top := view.global_position + Vector3(0, view.tag_height(), 0)
		if alpha >= 0.03 and not camera.is_position_behind(top) and screen.has_point(camera.unproject_position(top)):
			tags.append({"at": camera.unproject_position(top), "far": far, "alpha": alpha, "text": Foe.NAMES[view.foe.kind], "badge": "", "tint": FOE_NAME,
				"color": FOE_NAME, "is_hero": false, "trade": "", "trade_alpha": 0.0})
	tags.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far < b.far)
	var taken: Array[Rect2] = []
	for tag in tags:
		var place := _find_place(tag, taken)
		if place.size.x > 0.0 and HudRoom.is_free(place):
			taken.append(place)
			_draw_tag(tag, place)


## คนใกล้กล้องได้ที่ก่อน คนไกลเลื่อนขึ้นไปซ้อนข้างบน
func _find_place(tag: Dictionary, taken: Array[Rect2]) -> Rect2:
	var font: Font = _bold if tag.is_hero else _sheet.get_theme_default_font()
	var size: int = HERO_SIZE if tag.is_hero else SIZE
	var wide := font.get_string_size(tag.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + (BADGE * 2.0 + 4.0 if tag.badge else 0.0)
	var high := size + 4.0 + (SMALL + 2.0 if tag.trade_alpha > 0.03 and tag.trade else 0.0)
	var place := Rect2((tag.at as Vector2) - Vector2(wide / 2.0, high), Vector2(wide, high))
	for step in STACK + 1:
		if not taken.any(func(other: Rect2) -> bool: return other.intersects(place)):
			return place
		place.position.y -= high
	return Rect2()


func _draw_tag(tag: Dictionary, place: Rect2) -> void:
	var font: Font = _bold if tag.is_hero else _sheet.get_theme_default_font()
	var size: int = HERO_SIZE if tag.is_hero else SIZE
	var pen := place.position.round() + Vector2(0, size)
	if tag.badge:
		var middle := pen + Vector2(BADGE, -size * 0.36)
		_sheet.draw_circle(middle, BADGE + 1.2, Color(OUTLINE, 0.8 * tag.alpha), true, -1.0, true)
		_sheet.draw_circle(middle, BADGE, Color(tag.tint, tag.alpha), true, -1.0, true)
		var wide := _bold.get_string_size(tag.badge, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
		_sheet.draw_string(_bold, middle + Vector2(-wide / 2.0, SMALL * 0.36), tag.badge, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, Color(OUTLINE, tag.alpha))
		pen.x += BADGE * 2.0 + 4.0
	_write(font, pen, tag.text, size, Color(tag.color, tag.alpha))
	if tag.trade_alpha > 0.03 and tag.trade:
		var plain := _sheet.get_theme_default_font()
		var wide := plain.get_string_size(tag.trade, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL).x
		_write(plain, Vector2(place.get_center().x - wide / 2.0, pen.y + SMALL + 3.0).round(), tag.trade, SMALL, Color((tag.tint as Color).lightened(0.5) if tag.is_hero else TRADE, tag.trade_alpha))


func _write(font: Font, at: Vector2, text: String, size: int, color: Color) -> void:
	_sheet.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 5, Color(OUTLINE, 0.62 * color.a))
	_sheet.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
