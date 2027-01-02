class_name WindowGrip
extends Node
## ใส่ไว้ใต้หัวหน้าต่างหรือแถบเล็ก ทำให้จับลากได้ ดูดเข้าขอบจอ ไม่หลุดจอ จำที่วางล่าสุด ดับเบิลคลิกกลับที่เดิม
## หน้าต่างที่อยู่ในใบของ NoticeDock ได้ปุ่มย่อกับปุ่มเก็บเพิ่มที่หัว

signal clicked
## ดับเบิลคลิกที่หัว บานกลับที่เดิมแล้ว
signal went_home

const SNAP := 16.0
const EDGE := 8.0
## ขยับไม่ถึงเท่านี้ถือว่าคลิก
const SLACK := 5.0

static var _spots: Dictionary = {}
static var _is_read := false

var _head: Control
var _window: Control
var _key := ""
var _is_down := false
var _is_moving := false
var _from := Vector2.ZERO
var _start := Vector2.ZERO
## ที่เดิมก่อนถูกลาก
var _home: Array[float] = []
var _is_moved := false


func _enter_tree() -> void:
	_settle.call_deferred()


func _settle() -> void:
	if not is_inside_tree():
		return
	_head = get_parent()
	var sheet: NoticeSheet = null
	_window = null
	var above: Node = _head
	while above is Control:
		if above is NoticeSheet:
			sheet = above
		elif _window == null and above is PanelContainer and (above as Control).theme_type_variation == &"WindowPanel":
			_window = above
		above = above.get_parent()
	if sheet:
		_window = sheet
		_key = String(sheet.id)
		_add_buttons(sheet)
	elif _window and _window.get_script():
		_key = String((_window.get_script() as Script).get_global_name())
	elif _window:
		_key = String(_window.get_meta(&"key", ""))
	if _window == null:
		return
	_head.mouse_default_cursor_shape = Control.CURSOR_MOVE
	if not _head.gui_input.is_connected(_drag):
		_head.gui_input.connect(_drag)
	if sheet == null and not _window.visibility_changed.is_connected(_restore):
		_window.visibility_changed.connect(_restore)
	if sheet == null:
		_restore()


## ใบที่มีปุ่มปิดของตัวเองแล้วไม่ต้องเพิ่ม
func _add_buttons(sheet: NoticeSheet) -> void:
	if _head.has_meta(&"dressed") or _head.get_child(0) is not HBoxContainer or _head == sheet.strip:
		return
	_head.set_meta(&"dressed", true)
	var row := _head.get_child(0)
	if row.get_child(-1) is Button and row.get_child(-1).has_meta(&"closes"):
		return
	for made: Button in [Kit.round_button(&"minus", "ย่อเป็นแถบเล็ก ลากไปไว้มุมจอได้ เวลาเดินช้าลงครึ่งหนึ่ง", sheet.shrink, 24.0), Kit.round_button(&"close", "เก็บไว้ก่อน เปิดใหม่จากวงกลมทางซ้าย", sheet.close, 24.0)]:
		made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(made)


## ที่วางล่าสุดของหน้าต่างนี้ INF ถ้าไม่เคยลาก
static func spot_of(key: String) -> Vector2:
	if not _is_read:
		_is_read = true
		_spots = Settings.read("windows", "spots", {})
	return _spots.get(key, Vector2.INF)


static func keep_spot(key: String, at: Vector2) -> void:
	spot_of(key)
	if at == Vector2.INF:
		_spots.erase(key)
	else:
		_spots[key] = at
	Settings.write("windows", "spots", _spots)


func _restore() -> void:
	if _window == null or not _window.is_visible_in_tree() or not _key:
		return
	var at := spot_of(_key)
	if at == Vector2.INF:
		return
	# หน้าต่างรู้ขนาดจริงหลังจัดวางหนึ่งครั้ง
	await get_tree().process_frame
	if is_instance_valid(_window) and is_inside_tree() and _window.is_visible_in_tree():
		_move(at)


func _drag(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		if button.double_click and _window is not NoticeSheet:
			_go_home()
		elif button.pressed:
			_is_down = true
			_is_moving = false
			_from = button.global_position
			_start = _window.global_position
			if button.double_click:
				_go_home()
				_is_down = false
		elif _is_down:
			_is_down = false
			if _is_moving:
				keep()
			else:
				clicked.emit()
		_head.accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion and _is_down:
		if not _is_moving and motion.global_position.distance_to(_from) < SLACK:
			return
		_is_moving = true
		_move(_snap(_start + motion.global_position - _from))
		_head.accept_event()


func _snap(at: Vector2) -> Vector2:
	var last := _window.get_viewport_rect().size - _window.size - Vector2(EDGE, EDGE)
	for axis in 2:
		if absf(at[axis] - EDGE) < SNAP:
			at[axis] = EDGE
		elif absf(at[axis] - last[axis]) < SNAP:
			at[axis] = last[axis]
	return at


## หัวหน้าต่างต้องอยู่ในจอเสมอ
static func fit(window: Control, at: Vector2) -> Vector2:
	var last := window.get_viewport_rect().size - window.size
	return Vector2(clampf(at.x, 0.0, maxf(last.x, 0.0)), clampf(at.y, 0.0, maxf(last.y, 0.0))).round()


func _move(at: Vector2) -> void:
	if _window is NoticeSheet:
		(_window as NoticeSheet).put(fit(_window, at), _is_moving)
		return
	if not _is_moved:
		_is_moved = true
		_home = [_window.offset_left, _window.offset_top, _window.offset_right, _window.offset_bottom]
	# หน้าต่างในแถวข้างจอหลุดออกจากแถว
	if _window.get_parent() is Container:
		_window.top_level = true
	_window.global_position = fit(_window, at)


## วางที่นี่โดยยังไม่จำ
func place(at: Vector2) -> void:
	if _window:
		_move(at)


## จำที่ตอนนี้ไว้เปิดครั้งหน้า
func keep() -> void:
	if _key and _window:
		keep_spot(_key, _window.global_position)


func is_kept() -> bool:
	return _key != "" and spot_of(_key) != Vector2.INF


func _go_home() -> void:
	if _key:
		keep_spot(_key, Vector2.INF)
	if _window is NoticeSheet:
		(_window as NoticeSheet).unpin()
	else:
		rest()
	went_home.emit()


## กลับที่เดิมก่อนถูกย้าย
func rest() -> void:
	if _is_moved:
		_is_moved = false
		_window.top_level = false
		if _window.get_parent() is Container:
			(_window.get_parent() as Container).queue_sort()
		else:
			_window.offset_left = _home[0]
			_window.offset_top = _home[1]
			_window.offset_right = _home[2]
			_window.offset_bottom = _home[3]


## จอเปลี่ยนขนาดหรือหน้าต่างยาวขึ้นแล้วไม่หลุดจอ
func _process(_delta: float) -> void:
	if _is_moved and not _is_down and _window.is_visible_in_tree():
		var at := fit(_window, _window.global_position)
		if at.distance_squared_to(_window.global_position) > 1.0:
			_window.global_position = at
