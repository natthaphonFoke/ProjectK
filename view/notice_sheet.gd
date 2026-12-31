class_name NoticeSheet
extends VBoxContainer
## ใบของเรื่องหนึ่งประเภทใน NoticeDock มีสามขนาด: เก็บอยู่ในวงกลม เต็มใบ หรือแถบเล็กที่ลากไปไว้มุมจอได้
## แผ่นข้างในซ่อนตัวเองเมื่อไม่มีเรื่อง ใบจึงรู้ว่ามีอะไรให้ดูไหมจากแผ่นเหล่านั้น

enum State { CLOSED, OPEN, STRIP }

const STRIP_SIZE := Vector2(214.0, 36.0)

var id: StringName
var state := State.CLOSED
## ถูกลากออกมาแล้ว อยู่ต่อได้แม้เปิดใบอื่น
var is_pinned := false
## ผู้เล่นวางไว้ตรงนี้ INF คือให้แถววงกลมจัดที่ให้
var spot := Vector2.INF
var strip := PanelContainer.new()
var _panels: Array[Control] = []
var _body := VBoxContainer.new()
var _picture := Kit.image(null, 24.0)
var _line := Kit.title("", 14)
var _bar := Kit.bar(&"brass", 4.0)


## title ว่างคือแผ่นข้างในมีหัวของตัวเองแล้ว
func setup(name_: StringName, panels: Array[Control], title := "", symbol: Texture2D = null, line := Kit.LINE_SLATE) -> NoticeSheet:
	id = name_
	_panels = panels
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override(&"separation", 8)
	if title:
		var frame := PanelContainer.new()
		frame.theme_type_variation = &"WindowPanel"
		add_child(frame)
		frame.add_child(_body)
		_body.add_child(Kit.header(title, Callable(), "", symbol, line))
	else:
		add_child(_body)
	for panel in panels:
		panel.size_flags_horizontal = Control.SIZE_FILL if title else Control.SIZE_SHRINK_BEGIN
		if panel.get_parent():
			panel.reparent(_body, false)
		else:
			_body.add_child(panel)
	_build_strip()
	hide()
	return self


func _build_strip() -> void:
	strip.theme_type_variation = &"BarPanel"
	strip.custom_minimum_size = STRIP_SIZE
	strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	strip.tooltip_text = "กดเพื่อกางเต็มใบ ลากเพื่อย้าย"
	add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 7)
	strip.add_child(row)
	row.add_child(_picture)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_line.clip_text = true
	_line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_line)
	words.add_child(_bar)
	for part: Control in [row, _picture, words, _line, _bar]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grip := WindowGrip.new()
	grip.clicked.connect(open)
	strip.add_child(grip)
	strip.hide()


## มีแผ่นไหนมีเรื่องให้ดูไหม
func has_content() -> bool:
	return _panels.any(func(panel: Control) -> bool: return panel.visible)


func open() -> void:
	if state == State.CLOSED:
		spot = WindowGrip.spot_of(String(id))
	_turn(State.OPEN)


func shrink() -> void:
	is_pinned = true
	_turn(State.STRIP)


func close() -> void:
	is_pinned = false
	_turn(State.CLOSED)


func _turn(to: State) -> void:
	state = to
	_body_root().visible = to == State.OPEN
	strip.visible = to == State.STRIP
	visible = to != State.CLOSED
	if visible:
		move_to_front_of_sheets()
	reset_size()


func move_to_front_of_sheets() -> void:
	var last := -1
	for other in get_parent().get_children():
		if other is NoticeSheet:
			last = maxi(last, other.get_index())
	get_parent().move_child(self, last)


func _body_root() -> Control:
	return get_child(0)


## ผู้เล่นลากมาวาง
func put(at: Vector2, by_hand: bool) -> void:
	spot = at
	is_pinned = is_pinned or by_hand
	global_position = at


func unpin() -> void:
	spot = Vector2.INF
	is_pinned = state == State.STRIP


func show_strip(picture: Texture2D, text: String, left: float) -> void:
	_picture.texture = picture
	_line.text = text
	_bar.visible = left >= 0.0
	_bar.value = left
	Kit.paint_bar(_bar, &"red" if left < NoticeDock.LATE else &"brass")
	strip.modulate.a = NoticeDock.blink(left)


## เวลาของเรื่องในใบนี้เดินเร็วแค่ไหน
func pace() -> float:
	if state == State.CLOSED:
		return 1.0
	return Attention.ASIDE if is_pinned or state == State.STRIP else Attention.READING
