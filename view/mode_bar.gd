class_name ModeBar
extends Control
## ปุ่มใหญ่ปุ่มเดียวกลางล่างจอคือสร้าง กดซ้ำคือเลิกสร้าง ปุ่มระบบเป็นปุ่มเล็กมุมซ้ายล่าง คำสั่งอื่นของเมืองอยู่ที่ศาลากลาง (HallRing)
## ธงคำสั่งออกมาเองตอนมีภัย หรือตอนกดปุ่มลัดของธง

signal mode_changed

enum Mode { VIEW, BUILD, ADVENTURE }

const FLAGS: Dictionary[StringName, BuildController.Tool] = {
	&"attack": BuildController.Tool.FLAG_ATTACK, &"defend": BuildController.Tool.FLAG_DEFEND, &"post": BuildController.Tool.FLAG_POST}
const FLAG_KEYS: Dictionary[int, StringName] = {KEY_Z: &"attack", KEY_X: &"defend", KEY_V: &"post"}
const ORDERS: Dictionary[StringName, Battle.Order] = {&"attack": Battle.Order.ATTACK, &"defend": Battle.Order.DEFEND, &"retreat": Battle.Order.RETREAT}

## ที่ว่างกลางแถวสำหรับปุ่มใหญ่
const GAP := 92.0
const BIG := 80.0
const CARD := 56.0
const SMALL := 40.0
## ปุ่มระบบห่างจากขอบจอ
const EDGE := 16.0
const BELOW := 8.0
const OPEN_SECONDS := 0.24

var mode := Mode.VIEW
## ปุ่มของแต่ละโหมดตามชื่อ หน้าจอหลักเป็นคนผูกหน้าต่าง
var cards: Dictionary[StringName, ToolCard] = {}
## หน้าต่างกลางจอเปิดอยู่ไหม ตั้งโดยหน้าจอหลัก
var has_window := Callable()
var _controller: BuildController
var _build_bar: BuildBar
var _button: ToolCard
## แถวซ้ายและขวาของแต่ละโหมด แถว -1 คือปุ่มระบบ
var _sides: Dictionary[int, Array] = {}
## โหมดที่เปลี่ยนให้เองตอนมีภัย สงบแล้วกลับไปชมเมือง
var _is_called := false
## เครื่องมือถูกหยิบให้จากที่อื่น เช่น ย้ายของที่หัวหน้าเสนอ วางเสร็จแล้วไม่ต้องกางสมุด
var _is_brief := false


func setup(controller: BuildController, build_bar: BuildBar) -> void:
	_controller = controller
	_build_bar = build_bar
	_add(-1, 0, &"help", Kit.glyph(&"help"), "วิธีเล่น", "วิธีเล่น (F1)")
	_add(-1, 0, &"town", Kit.glyph(&"flag"), "เมือง", "เมืองใหม่ หน้าแรก และออกจากเกม")
	if controller.sim.simple and controller.sim.simple.works:
		_add(-1, 0, &"buy", Kit.picture(&"coin"), "รับซื้อ", "สั่งซื้อไม้และหิน และจ่ายเช็คให้ชาวบ้าน (B)")
		_add(-1, 0, &"folk", Kit.picture(&"people"), "ชาวบ้าน", "รายชื่อ กระเป๋าเงิน และความถนัด (V)")
	_add(-1, 0, &"settings", Kit.glyph(&"settings"), "ตั้งค่า", "เสียง ภาพ และขนาดปุ่ม")
	_add(-1, 0, &"home", Kit.glyph(&"home"), "กลางเมือง", "กลับกลางเมือง (Home)")
	_add(Mode.ADVENTURE, 0, &"attack", Kit.glyph(&"flag_red"), "จุดบุก", "จุดบุก (Z)\nคนที่แข็งแรงไปรวมที่จุดนั้นแล้วไล่ตามผู้บุกรุก", "Z")
	_add(Mode.ADVENTURE, 0, &"defend", Kit.glyph(&"flag_blue"), "จุดป้องกัน", "จุดป้องกัน (X)\nคนที่แข็งแรงมายืนเฝ้ารอบจุดนั้น ไม่ไล่ตามไปไกล", "X")
	_add(Mode.ADVENTURE, 0, &"retreat", Kit.glyph(&"retreat"), "ถอย", "ถอย (C)\nทุกคนหลบเข้าบ้าน ไม่มีใครสู้", "C")
	_add(Mode.ADVENTURE, 1, &"post", Kit.glyph(&"flag_gold"), "จุดเฝ้าย่าน", "", "V")
	for name in ORDERS:
		cards[name].pressed.connect(_order.bind(name))
	cards[&"post"].pressed.connect(_choose_flag.bind(&"post"))
	_button = ToolCard.new(Kit.tile(&"mode_build"), BIG, "", "สร้าง")
	_button.toggle_mode = false
	_button.tooltip_text = "สมุดก่อสร้าง (Tab)\n%s" % (("ทางเดิน บ้าน อาคาร และพื้นที่ตัดไม้ขุดหิน" if SimpleTown.has_plots else "ทางเดินและบ้าน" if SimpleTown.has_homes else "ทางเดิน") if controller.sim.simple else "ถนน บ้าน อาคาร ที่ดิน และของตกแต่ง")
	_button.pressed.connect(_press)
	add_child(_button)
	controller.tool_changed.connect(_follow_tool)
	build_bar.opened.connect(func() -> void:
		_is_brief = false
		choose(Mode.BUILD))
	build_bar.closed.connect(choose.bind(Mode.VIEW))
	controller.sim.battle.flag_changed.connect(_refresh)
	resized.connect(_place)
	choose(Mode.VIEW)


func _side(of: int, side: int) -> HBoxContainer:
	if not _sides.has(of):
		_sides[of] = [HBoxContainer.new(), HBoxContainer.new()]
		for row: HBoxContainer in _sides[of]:
			row.add_theme_constant_override(&"separation", 8)
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.hide()
			add_child(row)
	return _sides[of][side]


func _add(of: int, side: int, name: StringName, picture: Texture2D, title: String, tip: String, key := "") -> ToolCard:
	var card := ToolCard.new(picture, SMALL if of < 0 else CARD, key, title)
	card.toggle_mode = false
	card.tooltip_text = tip
	# ไม่มีราคาใต้ชื่อ
	card.custom_minimum_size.y = card.across + ToolCard.NAME_SPACE
	_side(of, side).add_child(card)
	cards[name] = card
	return card


## เปลี่ยนโหมด เครื่องมือของโหมดเดิมถูกวางลง
func choose(to: Mode) -> void:
	var tool := _controller.tool
	if tool != BuildController.Tool.NONE and _mode_of(tool) != to:
		_controller.select_tool(BuildController.Tool.NONE)
	if to != Mode.BUILD and _build_bar.group >= 0:
		_build_bar.show_group(-1)
	var is_new := mode != to
	mode = to
	_button.is_picked = mode == Mode.BUILD
	_button.rename("เสร็จแล้ว" if mode == Mode.BUILD else "สร้าง")
	_refresh()
	_show_sides()
	if mode == Mode.BUILD and _build_bar.group < 0 and not _is_brief:
		_build_bar.open()
	if is_new:
		mode_changed.emit()


func _press() -> void:
	_is_called = false
	_is_brief = false
	choose(Mode.VIEW if mode == Mode.BUILD else Mode.BUILD)


## มีภัยตอนที่ผู้เล่นแค่ชมเมือง เปิดธงคำสั่งให้เลย
func call_to_arms(on: bool) -> void:
	if on and mode == Mode.VIEW:
		choose(Mode.ADVENTURE)
		_is_called = true
	elif not on and _is_called:
		_is_called = false
		if mode == Mode.ADVENTURE and _controller.tool == BuildController.Tool.NONE:
			choose(Mode.VIEW)


static func _mode_of(tool: BuildController.Tool) -> Mode:
	return Mode.ADVENTURE if tool in FLAGS.values() else Mode.BUILD


func _follow_tool() -> void:
	if _controller.tool != BuildController.Tool.NONE and _mode_of(_controller.tool) != mode:
		_is_brief = _mode_of(_controller.tool) == Mode.BUILD
		choose(_mode_of(_controller.tool))
	elif _controller.tool == BuildController.Tool.NONE and _is_brief:
		_is_brief = false
		if mode == Mode.BUILD:
			choose(Mode.VIEW)
	_refresh()


## กดธงที่ปักอยู่คือยกเลิกจุด
func _order(name: StringName) -> void:
	var battle := _controller.sim.battle
	if battle.order == ORDERS[name]:
		battle.clear_flag()
		_controller.select_tool(BuildController.Tool.NONE)
	elif name == &"retreat":
		battle.place_flag(Battle.Order.RETREAT, _controller.town.hall_cells()[0])
	else:
		_choose_flag(name)


func _choose_flag(name: StringName) -> void:
	_controller.select_tool(BuildController.Tool.NONE if _controller.tool == FLAGS[name] else FLAGS[name])


func _refresh() -> void:
	var order := _controller.sim.battle.order
	for name in ORDERS:
		cards[name].is_picked = order == ORDERS[name] or (FLAGS.has(name) and _controller.tool == FLAGS[name])
		cards[name].rename("ยกเลิกจุด" if order == ORDERS[name] else {&"attack": "จุดบุก", &"defend": "จุดป้องกัน", &"retreat": "ถอย"}[name])
	var has_hero := _controller.sim.heroes.count() > 0
	cards[&"post"].is_picked = _controller.tool == BuildController.Tool.FLAG_POST
	cards[&"post"].set_locked(not has_hero)
	cards[&"post"].tooltip_text = "จุดเฝ้าย่าน (V)\n%s" % ("ฮีโร่แบ่งกันลาดตระเวนรอบจุดนี้ ปักได้ 4 ที่" if has_hero else "ต้องมีฮีโร่ในเมืองก่อน")
	_button.is_pointed = _build_bar.is_pointing and mode != Mode.BUILD

## แถวของโหมดนี้ลอยขึ้นมา แถวอื่นซ่อน
func _show_sides() -> void:
	_build_bar.visible = mode == Mode.BUILD
	for of in _sides:
		for row: HBoxContainer in _sides[of]:
			var was := row.visible
			row.visible = of == mode or of < 0
			if row.visible and not was and is_inside_tree():
				row.modulate.a = 0.0
				row.create_tween().tween_property(row, "modulate:a", 1.0, OPEN_SECONDS)
	_place()


## กลางวงกลมของปุ่มใหญ่
func _heart() -> Vector2:
	return Vector2(size.x / 2.0, size.y - BELOW - ToolCard.NAME_SPACE - BIG / 2.0)


func _place() -> void:
	if _button == null:
		return
	_button.reset_size()
	_button.position = _heart() - Vector2(_button.size.x / 2.0, BIG / 2.0)
	for of in _sides:
		for side in 2:
			var row: HBoxContainer = _sides[of][side]
			row.reset_size()
			row.position = Vector2(EDGE, size.y - EDGE - row.size.y + 6.0) if of < 0 else Vector2(size.x / 2.0 + (GAP / 2.0 + 6.0 if side else -GAP / 2.0 - 6.0 - row.size.x), size.y - BELOW - row.size.y)


func _process(_delta: float) -> void:
	# ชื่อบนการ์ดเปลี่ยนความกว้างได้ กลางจอยังต้องตรง
	if mode != Mode.VIEW:
		_place()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed:
		return
	if key.keycode == KEY_TAB:
		_press()
	elif key.keycode == KEY_ESCAPE and mode != Mode.VIEW and _controller.tool == BuildController.Tool.NONE and not has_window.call():
		# วางเครื่องมือก่อน แล้วค่อยปิดสมุดกลับไปชมเมือง
		choose(Mode.VIEW)
	elif _controller.sim.simple:
		return
	elif FLAG_KEYS.has(key.physical_keycode) and not key.ctrl_pressed and (key.physical_keycode != KEY_V or not cards[&"post"].disabled):
		_choose_flag(FLAG_KEYS[key.physical_keycode])
	elif key.physical_keycode == KEY_C:
		_controller.sim.battle.place_flag(Battle.Order.RETREAT, _controller.town.hall_cells()[0])
	else:
		return
	get_viewport().set_input_as_handled()
