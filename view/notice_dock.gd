class_name NoticeDock
extends VBoxContainer
## แถววงกลมใต้นาฬิกา หนึ่งวงต่อหนึ่งประเภทเรื่อง เลขคือจำนวน ขอบวงคือเวลาที่เหลือ ไม่มีเรื่องก็ไม่มีวง
## เรื่องใหม่โผล่เป็นบรรทัดเดียวข้างวงแล้วหุบเอง กดวงจึงเปิดใบเต็มข้างๆ ทีละใบ

const SIZE := 48.0
const LINE_SECONDS := 4.0
const MOST_LINES := 3
const MOST_PINNED := 3
## เหลือเวลาน้อยกว่านี้วงกะพริบ
const LATE := 0.2
const REFRESH_SECONDS := 0.2
const GAP := 10.0
const TOP := 96.0
const EDGE := 12.0


## วงกลมหนึ่งวง
class Circle:
	extends Button
	var color := Kit.LINE_SLATE
	var left := -1.0
	var is_urgent := false
	var face := Kit.portrait(null, 38.0)
	var picture := Kit.image(null, 30.0)
	var count := Kit.title("", 12)
	var _drawn := []


	func _init() -> void:
		custom_minimum_size = Vector2(SIZE, SIZE)
		size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		focus_mode = Control.FOCUS_NONE
		for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			add_theme_stylebox_override(style, StyleBoxEmpty.new())
		for part: TextureRect in [face, picture]:
			add_child(part)
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
			part.position = (custom_minimum_size - part.custom_minimum_size) / 2.0
			part.size = part.custom_minimum_size
		count.add_theme_color_override(&"font_color", Color.WHITE)
		count.position = Vector2(33, -5)
		count.size = Vector2(20, 20)
		count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		count.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(count)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)


	func fill(told: Dictionary) -> void:
		var who: Villager = told.get("who")
		face.visible = who != null
		picture.visible = who == null
		if who:
			face.texture = Portraits.of(who)
		else:
			picture.texture = told.picture
		color = told.color
		left = told.get("left", -1.0)
		is_urgent = told.get("urgent", false)
		var many: int = told.get("count", 0)
		count.text = "!" if is_urgent else str(mini(many, 99)) if many > 0 else ""
		tooltip_text = told.line
		modulate.a = NoticeDock.blink(left)
		var now := [color, snappedf(left, 0.01), is_urgent, count.text]
		if now != _drawn:
			_drawn = now
			queue_redraw()


	func _draw() -> void:
		var middle := Vector2(SIZE, SIZE) / 2.0
		draw_circle(middle + Vector2(0, 2), 24.0, Color(0.05, 0.10, 0.14, 0.18), true, -1.0, true)
		draw_circle(middle, 24.0, Color("fffdf6") if is_hovered() else Kit.PAPER, true, -1.0, true)
		draw_circle(middle, 19.0, color if picture.visible else Color("e6ecef"), true, -1.0, true)
		if left >= 0.0:
			draw_arc(middle, 21.5, -PI / 2.0, -PI / 2.0 + TAU, 48, Color("d9dfe2"), 3.0, true)
			if left > 0.01:
				draw_arc(middle, 21.5, -PI / 2.0, -PI / 2.0 + TAU * minf(left, 1.0), 48, Kit.LINE_RED if left < LATE or is_urgent else Color("e9a22c"), 3.5, true)
		if count.text:
			draw_circle(count.position + count.size / 2.0, 9.5, Color.WHITE, true, -1.0, true)
			draw_circle(count.position + count.size / 2.0, 8.5, Kit.LINE_RED if is_urgent else Kit.LINE_SLATE, true, -1.0, true)


var _sim: Simulation
## แต่ละประเภท: sheet circle tell pace_topics
var _topics: Dictionary[StringName, Dictionary] = {}
var _seen: Dictionary[String, bool] = {}
var _lines: Array[Dictionary] = []
var _said := PanelContainer.new()
var _said_text := Kit.label("", 15)
var _said_left := 0.0
var _said_by: StringName
var _until_refresh := 0.0
var _is_first := true


func setup(sim: Simulation) -> void:
	_sim = sim
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	_said.theme_type_variation = &"BarPanel"
	_said.custom_minimum_size.y = 34.0
	_said.top_level = true
	_said.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_said_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_said.add_child(_said_text)
	_said.gui_input.connect(func(event: InputEvent) -> void:
		var click := event as InputEventMouseButton
		if click and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
			_said_left = 0.0
			open(_said_by))
	_said.hide()
	add_child(_said)


## tell คืนสิ่งที่วงต้องแสดง: line picture หรือ who color count left urgent และ key ที่เปลี่ยนเมื่อเป็นเรื่องใหม่
func add(sheet: NoticeSheet, tell: Callable, topics: Array[Attention.Topic] = []) -> void:
	var circle := Circle.new()
	circle.hide()
	circle.pressed.connect(toggle.bind(sheet.id))
	add_child(circle)
	_topics[sheet.id] = {"sheet": sheet, "circle": circle, "tell": tell, "topics": topics}


static func blink(left: float) -> float:
	return 0.62 + 0.38 * cos(Time.get_ticks_msec() / 130.0) if left >= 0.0 and left < LATE else 1.0


func toggle(id: StringName) -> void:
	var sheet: NoticeSheet = _topics[id].sheet
	if sheet.state == NoticeSheet.State.OPEN:
		sheet.close()
	else:
		open(id)


## เปิดใบนี้ ใบอื่นที่ไม่ได้ปักไว้ปิดไป
func open(id: StringName) -> void:
	var sheet: NoticeSheet = _topics[id].sheet
	if not sheet.has_content():
		return
	close_open(sheet)
	sheet.open()
	refresh()


## ปิดใบที่ไม่ได้ปัก คืน true ถ้ามีใบถูกปิด
func close_open(but: NoticeSheet = null) -> bool:
	var closed := false
	for id in _topics:
		var sheet: NoticeSheet = _topics[id].sheet
		if sheet != but and sheet.state == NoticeSheet.State.OPEN and not sheet.is_pinned:
			sheet.close()
			closed = true
	return closed


## มีใบกางอยู่หรือมีเรื่องด่วนรออยู่
func is_busy() -> bool:
	return _topics.values().any(func(topic: Dictionary) -> bool:
		return (topic.sheet as NoticeSheet).state != NoticeSheet.State.CLOSED or (topic.circle as Circle).visible and (topic.circle as Circle).is_urgent)


## บรรทัดเดียวข้างวง เรื่องอันตรายมาก่อน คิวเต็มแล้วเรื่องเก่าที่ไม่อันตรายหลุดไป
func say(id: StringName, text: String, color := Kit.INK) -> void:
	var line := {"id": id, "text": text, "color": color}
	if color == Kit.BAD:
		var at := 0
		while at < _lines.size() and _lines[at].color == Kit.BAD:
			at += 1
		_lines.insert(at, line)
	else:
		_lines.append(line)
	while _lines.size() > MOST_LINES:
		var gone := _lines.find_custom(func(one: Dictionary) -> bool: return one.color != Kit.BAD)
		_lines.remove_at(gone if gone >= 0 else 0)


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		refresh()
	_show_line(delta)
	_place_sheets()


func refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var paces: Dictionary[int, float] = {}
	for id in _topics:
		var topic := _topics[id]
		var sheet: NoticeSheet = topic.sheet
		var circle: Circle = topic.circle
		var has := sheet.has_content()
		var told: Dictionary = topic.tell.call() if has else {}
		circle.visible = not told.is_empty()
		if told.is_empty():
			if sheet.state != NoticeSheet.State.CLOSED:
				sheet.close()
		else:
			circle.fill(told)
			if sheet.state == NoticeSheet.State.STRIP:
				sheet.show_strip(Portraits.of(told.who) if told.get("who") else told.picture, told.line, told.get("left", -1.0))
			var key: String = told.get("key", "")
			if key and not _seen.has(key):
				_seen[key] = true
				if not _is_first and sheet.state == NoticeSheet.State.CLOSED:
					say(id, told.line, Kit.BAD if told.get("urgent", false) else Kit.INK)
		for topic_id: int in topic.topics:
			paces[topic_id] = minf(paces.get(topic_id, 1.0), sheet.pace())
	for topic_id in paces:
		_sim.attention.set_pace(topic_id as Attention.Topic, paces[topic_id])
	_is_first = false
	_unpin_extra()


## ปักได้ไม่กี่ใบ ใบที่ปักก่อนกลับไปอยู่ในวง
func _unpin_extra() -> void:
	var pinned: Array[NoticeSheet] = []
	for topic: Dictionary in _topics.values():
		if (topic.sheet as NoticeSheet).is_pinned:
			pinned.append(topic.sheet)
	pinned.sort_custom(func(a: NoticeSheet, b: NoticeSheet) -> bool: return a.get_index() < b.get_index())
	while pinned.size() > MOST_PINNED:
		(pinned.pop_front() as NoticeSheet).close()


func _show_line(delta: float) -> void:
	if _said_left > 0.0:
		_said_left -= delta
	if _said_left <= 0.0:
		if _lines.is_empty():
			_said.hide()
			return
		var line: Dictionary = _lines.pop_front()
		if not (_topics[line.id].circle as Circle).visible:
			return
		_said_by = line.id
		_said_text.text = line.text
		Kit.tint(_said_text, line.color)
		_said_left = LINE_SECONDS
		_said.reset_size()
	var circle: Circle = _topics[_said_by].circle
	if not circle.visible:
		_said_left = 0.0
		_said.hide()
		return
	_said.visible = is_visible_in_tree()
	_said.modulate.a = clampf(minf(_said_left, LINE_SECONDS - _said_left) / 0.2, 0.0, 1.0)
	var at := circle.global_position + Vector2(SIZE + GAP, (SIZE - _said.size.y) / 2.0)
	for topic: Dictionary in _topics.values():
		var sheet: NoticeSheet = topic.sheet
		if sheet.visible and Rect2(at, _said.size).intersects(sheet.get_global_rect()):
			at.x = sheet.get_global_rect().end.x + GAP
	_said.global_position = at


func _place_sheets() -> void:
	for topic: Dictionary in _topics.values():
		var sheet: NoticeSheet = topic.sheet
		if not sheet.visible:
			continue
		sheet.reset_size()
		var at := sheet.spot
		if at == Vector2.INF:
			var circle: Circle = topic.circle
			at = circle.global_position + Vector2(SIZE + GAP, 0)
			at.y = maxf(minf(at.y, get_viewport_rect().size.y - sheet.size.y - EDGE), minf(TOP, get_viewport_rect().size.y - sheet.size.y))
		sheet.global_position = WindowGrip.fit(sheet, at)

