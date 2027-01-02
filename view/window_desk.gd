class_name WindowDesk
extends Control
## โต๊ะวางหน้าต่างของ SimpleTown (T165): เปิดพร้อมกันได้หลายบาน คลิกบานไหนบานนั้นมาหน้าสุด
## ลากขอบหรือมุมปรับขนาด กดย่อเป็นวงกลมขาวที่ลากไปวางตรงไหนก็ได้ การลากย้ายบานเป็นของ WindowGrip

## เล็กสุดที่ย่อขอบได้
const LEAST := Vector2(250, 150)
## แถบจับขอบกว้างเท่านี้ ล้ำออกนอกบานเล็กน้อยให้จับง่าย
const HOLD := 12.0
const OUTSIDE := 5.0
const CORNER := 24.0
## วงกลมที่ย่อไว้ เรียงลงมาจากมุมซ้ายบนจนกว่าจะถูกลาก
const ICON := 68.0
const ICON_FROM := Vector2(16, 70)
const ICON_STEP := Vector2(96, 98)
## ที่ของปุ่มมุมซ้ายล่าง
const ICON_BOTTOM := 100.0
## บานที่เปิดทับกันเกือบสนิทขยับออกเท่านี้ หัวของบานเดิมจึงยังเห็น
const STAGGER := Vector2(44, 54)


## หน้าต่างหนึ่งบาน
class Pane:
	var key: String
	var window: PanelContainer
	## ลูกชั้นนอกสุดของหน้าจอที่บานนี้อยู่ ใช้เรียงหน้าหลัง
	var root: Control
	var grip: WindowGrip
	var body := ScrollContainer.new()
	var open: Callable
	var close: Callable
	## คืน [ชื่อ, ภาพ, คำสั่งเปิด, คีย์] ของสิ่งที่บานนี้แสดงอยู่ ว่างคือใช้ของหัวหน้าต่าง
	var note: Callable
	## รับ true เมื่อผู้เล่นกำหนดขนาดเอง รายการข้างในจึงยืดหดตามบาน
	var stretch: Callable
	var title: Label
	var crest: TextureRect
	## ขนาดที่ผู้เล่นกำหนด ZERO คือพอดีเนื้อหา
	var wanted := Vector2.ZERO
	var _was_shown := false


	func is_shown() -> bool:
		return window.is_visible_in_tree() if window.is_inside_tree() else window.visible


	func about() -> Array:
		return note.call() if note.is_valid() else [title.text, crest.texture, open, key]


## ขอบหรือมุมที่จับปรับขนาด way คือทิศที่ดึง
class Edge:
	extends Control
	signal pulled(way: Vector2i, rect: Rect2, by: Vector2)
	signal dropped
	var way: Vector2i
	var _window: Control
	var _from := Vector2.INF
	var _rect: Rect2


	func _init(window: Control, to: Vector2i) -> void:
		_window = window
		way = to
		# ไม่ให้ PanelContainer จัดที่ให้
		top_level = true
		mouse_default_cursor_shape = Control.CURSOR_HSIZE if way.y == 0 else Control.CURSOR_VSIZE if way.x == 0 else Control.CURSOR_FDIAGSIZE if way.x > 0 else Control.CURSOR_BDIAGSIZE
		if way.x != 0 and way.y != 0:
			tooltip_text = "ลากเพื่อปรับขนาด"


	func _process(_delta: float) -> void:
		if not is_visible_in_tree():
			return
		var box := _window.get_global_rect()
		var far := box.end + Vector2(OUTSIDE, OUTSIDE)
		var near := box.position.x - OUTSIDE
		if way.y == 0:
			position = Vector2(far.x - HOLD if way.x > 0 else near, box.position.y + CORNER * 2.0)
			size = Vector2(HOLD, maxf(box.size.y - CORNER * 3.0, 0.0))
		elif way.x == 0:
			position = Vector2(box.position.x + CORNER, far.y - HOLD)
			size = Vector2(maxf(box.size.x - CORNER * 2.0, 0.0), HOLD)
		else:
			position = Vector2(far.x - CORNER if way.x > 0 else near, far.y - CORNER)
			size = Vector2(CORNER, CORNER)


	## ขีดเฉียงที่มุมบอกว่าดึงได้
	func _draw() -> void:
		if way != Vector2i.ONE:
			return
		var at := Vector2(CORNER, CORNER) - Vector2(OUTSIDE, OUTSIDE) - Vector2(4, 4)
		for long: float in [5.0, 10.0]:
			draw_line(at - Vector2(long, 0), at - Vector2(0, long), Color(Kit.SOFT, 0.75), 1.6, true)


	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button and button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_from = button.global_position
				_rect = _window.get_global_rect()
			elif _from != Vector2.INF:
				_from = Vector2.INF
				dropped.emit()
			accept_event()
		elif event is InputEventMouseMotion and _from != Vector2.INF:
			pulled.emit(way, _rect, (event as InputEventMouseMotion).global_position - _from)
			accept_event()


## หน้าต่างที่ย่อไว้ หน้าตาเดียวกับปุ่มสร้าง คลิกคือเปิดกลับ ลากคือย้าย
class Icon:
	extends ToolCard
	signal chosen
	signal placed
	var open: Callable
	var _from := Vector2.INF
	var _start: Vector2
	var _is_dragged := false


	func _init(title: String, texture: Texture2D, to_open: Callable) -> void:
		super(texture, ICON, "", title)
		open = to_open
		toggle_mode = false
		tooltip_text = "คลิกเพื่อเปิด%s ลากเพื่อย้าย" % title
		custom_minimum_size.y = across + NAME_SPACE
		size = custom_minimum_size


	func _gui_input(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button and button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				_from = button.global_position
				_start = position
				_is_dragged = false
				move_to_front()
			elif _from != Vector2.INF:
				_from = Vector2.INF
				if _is_dragged:
					placed.emit()
				else:
					chosen.emit()
		elif event is InputEventMouseMotion and _from != Vector2.INF:
			var by := (event as InputEventMouseMotion).global_position - _from
			if _is_dragged or by.length() > WindowGrip.SLACK:
				_is_dragged = true
				position = WindowGrip.fit(self, _start + by)


var panes: Array[Pane] = []
## วงกลมที่ย่อไว้ตามคีย์
var icons: Dictionary[String, Icon] = {}


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## ใส่หลังหน้าต่างสร้างของข้างในเสร็จ ลูกคนแรกต้องเป็นคอลัมน์ที่เริ่มด้วย Kit.header
func add(key: String, window: PanelContainer, open := Callable(), close := Callable(), stretch := Callable(), note := Callable()) -> Pane:
	var pane := Pane.new()
	pane.key = key
	pane.window = window
	pane.open = open if open.is_valid() else window.show
	pane.close = close if close.is_valid() else window.hide
	pane.stretch = stretch
	pane.note = note
	pane.root = window
	while pane.root.get_parent() is Control and pane.root.get_parent() != get_parent():
		pane.root = pane.root.get_parent()
	var column: Control = window.get_child(0)
	var head: Control = column.get_child(0)
	pane.title = head.find_child("Title", true, false)
	pane.crest = head.find_children("*", "TextureRect", true, false)[0]
	pane.grip = head.find_children("*", "WindowGrip", true, false)[0]
	pane.grip.went_home.connect(_fit_contents.bind(pane))
	_wrap(pane, column)
	var row := head.get_child(0)
	var least := Kit.round_button(&"minus", "ย่อเป็นวงกลม", shrink.bind(pane), 26.0)
	row.add_child(least)
	# ก่อนปุ่มปิด
	row.move_child(least, -2)
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.DOWN, Vector2i(-1, 1), Vector2i.ONE]:
		var edge := Edge.new(window, way)
		edge.pulled.connect(func(to: Vector2i, rect: Rect2, by: Vector2) -> void: pull(pane, to, rect, by))
		edge.dropped.connect(_keep.bind(pane))
		window.add_child(edge, false, Node.INTERNAL_MODE_BACK)
	var sizes: Dictionary = Settings.read("windows", "sizes", {})
	pane.wanted = sizes.get(key, Vector2.ZERO)
	panes.append(pane)
	window.visibility_changed.connect(_follow.bind(pane))
	_follow(pane)
	return pane


## ของใต้หัวหน้าต่างอยู่ในที่เลื่อนได้ บานเล็กกว่าเนื้อหาจึงเลื่อนดูได้
func _wrap(pane: Pane, column: Control) -> void:
	var inside := VBoxContainer.new()
	inside.add_theme_constant_override(&"separation", column.get_theme_constant(&"separation"))
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inside.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inside.custom_minimum_size = column.custom_minimum_size
	column.custom_minimum_size = Vector2.ZERO
	for part in column.get_children().slice(1):
		part.reparent(inside, false)
	pane.body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pane.body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane.body.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pane.body.add_child(inside)
	column.add_child(pane.body)


func _follow(pane: Pane) -> void:
	if pane.is_shown() == pane._was_shown:
		return
	pane._was_shown = pane.is_shown()
	if not pane._was_shown:
		# ที่ที่ขยับให้เองไม่จำ
		if not pane.grip.is_kept():
			pane.grip.rest()
		return
	raise(pane)
	if not is_inside_tree():
		return
	# หน้าต่างรู้ขนาดจริงหลังจัดวางหนึ่งครั้ง
	await get_tree().process_frame
	if pane.is_shown() and not pane.grip.is_kept():
		_stagger(pane)


func _stagger(pane: Pane) -> void:
	var at := pane.window.global_position
	for turn in panes.size():
		var is_over := panes.any(func(other: Pane) -> bool: return other != pane and other.is_shown() and absf(other.window.global_position.x - at.x) < STAGGER.x and absf(other.window.global_position.y - at.y) < STAGGER.y - 4.0)
		if not is_over:
			break
		at += STAGGER
	if at != pane.window.global_position:
		pane.grip.place(at)


## บานที่อยู่หน้าสุด null ถ้าไม่มีบานไหนเปิด
func front() -> Pane:
	var found: Pane = null
	for pane in panes:
		if pane.is_shown() and (found == null or pane.root.get_index() > found.root.get_index()):
			found = pane
	return found


func raise(pane: Pane) -> void:
	var last := pane.root.get_index()
	for other in panes:
		last = maxi(last, other.root.get_index())
	if last != pane.root.get_index():
		pane.root.get_parent().move_child(pane.root, last)


func pane_of(window: Control) -> Pane:
	for pane in panes:
		if pane.window == window:
			return pane
	return null


## ปุ่มของหน้าต่าง: ยังไม่เปิดก็เปิด ถูกบังอยู่ก็ดึงมาหน้าสุด อยู่หน้าสุดแล้วจึงปิด
func toggle(window: Control) -> void:
	var pane := pane_of(window)
	if not pane.is_shown():
		pane.open.call()
		raise(pane)
	elif front() != pane:
		raise(pane)
	else:
		pane.close.call()


## ปิดบานหน้าสุดบานเดียว คืน false ถ้าไม่มีอะไรให้ปิด
func close_front() -> bool:
	var pane := front()
	if pane:
		pane.close.call()
	return pane != null


func _input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	var at: Node = get_viewport().gui_get_hovered_control()
	while at is Control:
		for pane in panes:
			if pane.window == at:
				raise(pane)
				return
		at = at.get_parent()


## ขนาดใหม่เมื่อดึงขอบไปเท่านี้ ไม่เล็กกว่า LEAST และไม่เลยขอบจอ
static func sized(rect: Rect2, way: Vector2i, by: Vector2, view: Vector2) -> Vector2:
	var most := Vector2(rect.end.x if way.x < 0 else view.x - rect.position.x, view.y - rect.position.y)
	return (rect.size + by * Vector2(way)).max(LEAST).min(most.max(LEAST)).round()


## ดึงขอบ: rect คือบานตอนเริ่มจับ by คือระยะที่เมาส์ไป
func pull(pane: Pane, way: Vector2i, rect: Rect2, by: Vector2) -> void:
	# จำที่เดิมก่อนเปลี่ยนขนาด ดับเบิลคลิกที่หัวจึงกลับได้
	pane.grip.place(pane.window.global_position)
	pane.wanted = sized(rect, way, by, get_viewport_rect().size)
	_apply(pane)
	var at := rect.position
	if way.x < 0:
		at.x = rect.end.x - pane.window.size.x
	pane.grip.place(at)


func _apply(pane: Pane) -> void:
	var is_sized := pane.wanted != Vector2.ZERO
	var mode := ScrollContainer.SCROLL_MODE_AUTO if is_sized else ScrollContainer.SCROLL_MODE_DISABLED
	if pane.body.vertical_scroll_mode != mode:
		pane.body.horizontal_scroll_mode = mode
		pane.body.vertical_scroll_mode = mode
		if pane.stretch.is_valid():
			pane.stretch.call(is_sized)
	pane.window.custom_minimum_size = pane.wanted.min(get_viewport_rect().size) if is_sized else Vector2.ZERO
	pane.window.reset_size()


func _keep(pane: Pane) -> void:
	pane.grip.keep()
	_write_size(pane)


func _write_size(pane: Pane) -> void:
	var sizes: Dictionary = Settings.read("windows", "sizes", {})
	if pane.wanted == Vector2.ZERO:
		sizes.erase(pane.key)
	else:
		sizes[pane.key] = pane.wanted
	Settings.write("windows", "sizes", sizes)


## ดับเบิลคลิกที่หัว: กลับที่เดิมและขนาดเดิม
func _fit_contents(pane: Pane) -> void:
	if pane.wanted != Vector2.ZERO:
		pane.wanted = Vector2.ZERO
		_apply(pane)
		_write_size(pane)


func shrink(pane: Pane) -> void:
	var about := pane.about()
	var icon := _add_icon(about[3], about[0], about[1], about[2])
	icon.position = WindowGrip.fit(icon, icon.position)
	pane.close.call()


func _add_icon(key: String, title: String, texture: Texture2D, to_open: Callable) -> Icon:
	_drop(key)
	var icon := Icon.new(title, texture, to_open)
	icons[key] = icon
	add_child(icon)
	var kept := WindowGrip.spot_of("icon " + key)
	icon.position = kept if kept != Vector2.INF else _free_spot(icon)
	icon.chosen.connect(func() -> void:
		_drop(key)
		icon.open.call())
	icon.placed.connect(func() -> void: WindowGrip.keep_spot("icon " + key, icon.position))
	return icon


func _free_spot(icon: Icon) -> Vector2:
	var view := get_viewport_rect().size if is_inside_tree() else Vector2(1280, 720)
	var rows := maxi(floori((view.y - ICON_FROM.y - ICON_BOTTOM) / ICON_STEP.y), 1)
	for i in 40:
		var at := ICON_FROM + ICON_STEP * Vector2(floori(i / float(rows)), i % rows)
		if not icons.values().any(func(other: Icon) -> bool: return other != icon and other.get_rect().intersects(Rect2(at, icon.size))):
			return at
	return ICON_FROM


func _drop(key: String) -> void:
	if icons.has(key):
		icons[key].queue_free()
		icons.erase(key)


## เอาวงกลมที่เปิดกลับไม่ได้แล้วออก เช่น อาคารถูกรื้อ
func forget(is_gone: Callable) -> void:
	for key in icons.keys():
		if is_gone.call(key):
			_drop(key)


func _process(_delta: float) -> void:
	for pane in panes:
		if not pane.is_shown():
			continue
		if icons:
			# เปิดจากทางอื่นแล้ว วงกลมของมันไม่ต้องอยู่
			_drop(pane.about()[3])
		if pane.wanted != Vector2.ZERO and pane.window.custom_minimum_size != pane.wanted.min(get_viewport_rect().size):
			pane.grip.place(pane.window.global_position)
			_apply(pane)
	for icon: Icon in icons.values():
		var at := WindowGrip.fit(icon, icon.position)
		if at != icon.position:
			icon.position = at
