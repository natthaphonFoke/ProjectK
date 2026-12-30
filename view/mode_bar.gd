class_name ModeBar
extends Control
## ปุ่มใหญ่ปุ่มเดียวกลางล่างจอ กดแล้วโหมดกางเป็นพัด เลือกแล้วเครื่องมือของโหมดนั้นออกมาซ้ายขวาเท่ากัน
## ไม่ได้เลือกโหมดไหนคือชมเมือง จอเหลือแต่ภาพ เครื่องมือสร้างอยู่ใน BuildBar

signal mode_changed

enum Mode { VIEW, BUILD, ADVENTURE, TALK, CARE }

const NAMES: Array[String] = ["ชมเมือง", "สร้างเมือง", "ผจญภัย", "พูดคุย", "ดูแลเมือง"]
const HINTS: Array[String] = [
	"เก็บเครื่องมือทั้งหมด เหลือแต่ภาพเมือง", "ถนน บ้าน อาคาร ที่ดิน และของตกแต่ง", "แผนที่โลก จัดทีม และธงคำสั่ง",
	"ฟังว่าแต่ละคนคิดอะไร แล้วให้กำลังใจ", "งาน เงิน เป้าคลัง คนมาใหม่ และงานเทศกาล"]
const PICTURES: Array[StringName] = [&"mode_view", &"mode_build", &"mode_adventure", &"mode_talk", &"mode_care"]
const FLAGS: Dictionary[StringName, BuildController.Tool] = {
	&"attack": BuildController.Tool.FLAG_ATTACK, &"defend": BuildController.Tool.FLAG_DEFEND, &"post": BuildController.Tool.FLAG_POST}
const FLAG_KEYS: Dictionary[int, StringName] = {KEY_Z: &"attack", KEY_X: &"defend", KEY_V: &"post"}
const ORDERS: Dictionary[StringName, Battle.Order] = {&"attack": Battle.Order.ATTACK, &"defend": Battle.Order.DEFEND, &"retreat": Battle.Order.RETREAT}

## ที่ว่างกลางแถวสำหรับปุ่มใหญ่
const GAP := 92.0
const BIG := 80.0
const CARD := 56.0
const SMALL := 44.0
const BELOW := 8.0
## พัดของโหมด: ห่างจากกลางปุ่มเท่าไร และกางจากกี่องศาถึงกี่องศา
const FAN := 170.0
const FAN_FROM := 157.0
const FAN_TO := 23.0
const OPEN_SECONDS := 0.24

var mode := Mode.VIEW
var is_picking := false
## ปุ่มของแต่ละโหมดตามชื่อ หน้าจอหลักเป็นคนผูกหน้าต่าง
var cards: Dictionary[StringName, ToolCard] = {}
var talkers := TalkRow.new()
## หน้าต่างกลางจอเปิดอยู่ไหม ตั้งโดยหน้าจอหลัก
var has_window := Callable()
var _controller: BuildController
var _build_bar: BuildBar
var _button: ToolCard
var _fan: Array[ToolCard] = []
## แถวซ้ายและขวาของแต่ละโหมด แถว -1 คือปุ่มระบบที่ออกมาตอนเลือกโหมด
var _sides: Dictionary[int, Array] = {}
var _opening: Tween
## โหมดที่เปลี่ยนให้เองตอนมีภัย สงบแล้วกลับไปชมเมือง
var _is_called := false


func setup(controller: BuildController, build_bar: BuildBar) -> void:
	_controller = controller
	_build_bar = build_bar
	_add(-1, 0, &"help", Kit.glyph(&"help"), "วิธีเล่น", "วิธีเล่น (F1)")
	_add(-1, 0, &"save", Kit.glyph(&"save"), "บันทึก", "บันทึก โหลด และเมืองใหม่")
	_add(-1, 1, &"settings", Kit.glyph(&"settings"), "ตั้งค่า", "เสียง ภาพ และขนาดปุ่ม")
	_add(-1, 1, &"home", Kit.glyph(&"home"), "กลางเมือง", "กลับกลางเมือง (Home)")
	_add(Mode.ADVENTURE, 0, &"attack", Kit.glyph(&"flag_red"), "ธงบุก", "ธงบุก (Z)\nคนที่แข็งแรงไปรวมที่ธงแล้วไล่ตามผู้บุกรุก", "Z")
	_add(Mode.ADVENTURE, 0, &"defend", Kit.glyph(&"flag_blue"), "ธงป้องกัน", "ธงป้องกัน (X)\nคนที่แข็งแรงมายืนเฝ้ารอบธง ไม่ไล่ตามไปไกล", "X")
	_add(Mode.ADVENTURE, 0, &"retreat", Kit.glyph(&"retreat"), "ถอย", "ถอย (C)\nทุกคนหลบเข้าบ้าน ไม่มีใครสู้", "C")
	_add(Mode.ADVENTURE, 1, &"post", Kit.glyph(&"flag_gold"), "ธงเฝ้าย่าน", "", "V")
	_add(Mode.ADVENTURE, 1, &"map", Kit.glyph(&"map"), "แผนที่โลก", "แผนที่โลก (M)", "M")
	_add(Mode.ADVENTURE, 1, &"team", Kit.glyph(&"swords"), "จัดทีม", "")
	_add(Mode.ADVENTURE, 1, &"scout", Kit.glyph(&"map"), "ส่งสำรวจ", "ประกาศรับสมัครและจ้างคณะสำรวจฝ่าหมอก\nต้องรอคณะรอดกลับมาก่อนจึงจะเปิดแผนที่")
	_add(Mode.CARE, 0, &"work", Kit.glyph(&"hammer"), "งานและเงิน", "งานและเงิน (J)\nใครทำอะไร ค่าจ้างและภาษี", "J")
	_add(Mode.CARE, 0, &"targets", Kit.glyph(&"sack"), "เป้าคลัง", "จะให้หาของแต่ละอย่างไว้เท่าไร")
	_add(Mode.CARE, 1, &"accept", Kit.glyph(&"welcome"), "รับคนเอง", "รับทุกคนที่มาขออยู่โดยไม่ต้องถาม").toggle_mode = true
	_add(Mode.CARE, 1, &"festival", Kit.glyph(&"festival"), "เทศกาล", "")
	for name in ORDERS:
		cards[name].pressed.connect(_order.bind(name))
	cards[&"post"].pressed.connect(_choose_flag.bind(&"post"))
	talkers.setup(controller.sim)
	_side(Mode.TALK, 0).add_child(talkers.left)
	_side(Mode.TALK, 1).add_child(talkers.right)
	add_child(talkers)
	cards[&"people"] = talkers.everyone
	for i in NAMES.size():
		var card := ToolCard.new(Kit.tile(PICTURES[i]), 62.0, str(i + 1), NAMES[i])
		card.toggle_mode = false
		card.tooltip_text = HINTS[i]
		card.pressed.connect(func() -> void:
			_is_called = false
			choose(i as Mode))
		card.hide()
		add_child(card)
		_fan.append(card)
	_button = ToolCard.new(Kit.tile(PICTURES[0]), BIG, "", NAMES[0])
	_button.toggle_mode = false
	_button.tooltip_text = "เลือกโหมด (Tab)"
	_button.pressed.connect(func() -> void: pick(not is_picking))
	add_child(_button)
	controller.tool_changed.connect(_follow_tool)
	build_bar.opened.connect(choose.bind(Mode.BUILD))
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
	if of < 0:
		card.pressed.connect(pick.bind(false))
	return card


## เปลี่ยนโหมด เครื่องมือของโหมดเดิมถูกวางลง
func choose(to: Mode) -> void:
	pick(false)
	var tool := _controller.tool
	if tool != BuildController.Tool.NONE and _mode_of(tool) != to:
		_controller.select_tool(BuildController.Tool.NONE)
	if to != Mode.BUILD and _build_bar.group >= 0:
		_build_bar.show_group(-1)
	var is_new := mode != to
	mode = to
	_button.show_picture(Kit.tile(PICTURES[mode]))
	_button.rename(NAMES[mode])
	_refresh()
	_show_sides()
	if is_new:
		mode_changed.emit()


## กางหรือหุบพัดของโหมด
func pick(on: bool) -> void:
	if is_picking == on:
		return
	is_picking = on
	_show_sides()
	_button.is_picked = on
	_button.rename("เลือกโหมด" if on else NAMES[mode])
	if _opening:
		_opening.kill()
		_opening = null
	if on:
		_opening = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for i in _fan.size():
		var card := _fan[i]
		card.is_picked = on and i == mode
		if on:
			card.show()
			card.pivot_offset = card.size / 2.0
			card.position = _heart() - card.size / 2.0
			card.scale = Vector2.ONE * 0.3
			_opening.tween_property(card, "position", _fan_place(i), OPEN_SECONDS).set_delay(i * 0.018)
			_opening.tween_property(card, "scale", Vector2.ONE, OPEN_SECONDS).set_delay(i * 0.018)
		else:
			card.hide()
	_refresh()


## มีภัยตอนที่ผู้เล่นแค่ชมเมือง เปิดธงคำสั่งให้เลย
func call_to_arms(on: bool) -> void:
	if on and mode == Mode.VIEW and not is_picking:
		choose(Mode.ADVENTURE)
		_is_called = true
	elif not on and _is_called:
		_is_called = false
		if mode == Mode.ADVENTURE and _controller.tool == BuildController.Tool.NONE:
			choose(Mode.VIEW)


## เรื่องที่รออยู่ในโหมดหนึ่ง
func tell(of: Mode, on: bool) -> void:
	_fan[of].has_news = on
	_button.has_news = not is_picking and range(_fan.size()).any(func(i: int) -> bool: return i != mode and _fan[i].has_news)


static func _mode_of(tool: BuildController.Tool) -> Mode:
	return Mode.ADVENTURE if tool in FLAGS.values() else Mode.BUILD


func _follow_tool() -> void:
	if _controller.tool != BuildController.Tool.NONE and _mode_of(_controller.tool) != mode:
		choose(_mode_of(_controller.tool))
	_refresh()


## กดธงที่ปักอยู่คือเก็บธง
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


## ปุ่มดูอากาศมีเฉพาะเมืองที่เปิดระบบมลพิษ
func _add_air() -> void:
	if cards.has(&"air") or not _controller.sim.pollution.enabled:
		return
	var card := _add(Mode.CARE, 0, &"air", Kit.picture(&"water"), "อากาศและน้ำ", "ดูว่าควัน กลิ่น และน้ำเสียไปถึงไหน\nม่วงควัน เหลืองกลิ่น เขียวน้ำเสีย")
	card.toggle_mode = true
	card.toggled.connect(func(on: bool) -> void: _controller.shows_air = on)
	mode_changed.connect(func() -> void:
		if mode != Mode.CARE:
			card.button_pressed = false)


func _add_land() -> void:
	if cards.has(&"land") or not _controller.sim.virtues.enabled:
		return
	var card := _add(Mode.CARE, 0, &"land", Kit.picture(&"wheat"), "ดินและลม", "ดูว่าตรงไหนเหมาะกับไร่ สวน คอกแกะ และเหมือง\nสร้างบนที่ที่เหมาะได้ผลมากขึ้น")
	card.toggle_mode = true
	card.toggled.connect(func(on: bool) -> void: _controller.shows_land = on)
	mode_changed.connect(func() -> void:
		if mode != Mode.CARE:
			card.button_pressed = false)


func _refresh() -> void:
	_add_air()
	_add_land()
	var order := _controller.sim.battle.order
	for name in ORDERS:
		cards[name].is_picked = order == ORDERS[name] or (FLAGS.has(name) and _controller.tool == FLAGS[name])
		cards[name].rename("เก็บธง" if order == ORDERS[name] else {&"attack": "ธงบุก", &"defend": "ธงป้องกัน", &"retreat": "ถอย"}[name])
	var has_hero := _controller.sim.heroes.count() > 0
	cards[&"post"].is_picked = _controller.tool == BuildController.Tool.FLAG_POST
	cards[&"post"].set_locked(not has_hero)
	cards[&"post"].tooltip_text = "ธงเฝ้าย่าน (V)\n%s" % ("ฮีโร่แบ่งกันลาดตระเวนรอบธงนี้ ปักได้ 4 ที่" if has_hero else "ต้องมีฮีโร่ในเมืองก่อน")
	# สอนผู้เล่นใหม่: ชี้ปุ่มใหญ่ก่อน แล้วค่อยชี้โหมดสร้าง
	_button.is_pointed = _build_bar.is_pointing and mode != Mode.BUILD and not is_picking
	_fan[Mode.BUILD].is_pointed = _build_bar.is_pointing and is_picking


## แถวของโหมดนี้ลอยขึ้นมา แถวอื่นซ่อน
func _show_sides() -> void:
	var now: int = -1 if is_picking else mode
	_build_bar.visible = now == Mode.BUILD
	for of in _sides:
		for row: HBoxContainer in _sides[of]:
			var was := row.visible
			row.visible = of == now
			if row.visible and not was and is_inside_tree():
				row.modulate.a = 0.0
				row.create_tween().tween_property(row, "modulate:a", 1.0, OPEN_SECONDS)
	_place()


## กลางวงกลมของปุ่มใหญ่
func _heart() -> Vector2:
	return Vector2(size.x / 2.0, size.y - BELOW - ToolCard.NAME_SPACE - BIG / 2.0)


func _fan_place(index: int) -> Vector2:
	var angle := deg_to_rad(lerpf(FAN_FROM, FAN_TO, float(index) / (_fan.size() - 1)))
	var card := _fan[index]
	return _heart() + Vector2(cos(angle), -sin(angle)) * FAN - Vector2(card.size.x / 2.0, card.across / 2.0)


func _place() -> void:
	if _button == null:
		return
	_button.reset_size()
	_button.position = _heart() - Vector2(_button.size.x / 2.0, BIG / 2.0)
	for of in _sides:
		for side in 2:
			var row: HBoxContainer = _sides[of][side]
			row.reset_size()
			row.position = Vector2(size.x / 2.0 + (GAP / 2.0 + 6.0 if side else -GAP / 2.0 - 6.0 - row.size.x), size.y - BELOW - row.size.y)
	if is_picking and not (_opening and _opening.is_running()):
		for i in _fan.size():
			_fan[i].position = _fan_place(i)


func _process(_delta: float) -> void:
	# ชื่อบนการ์ดเปลี่ยนความกว้างได้ กลางจอยังต้องตรง
	if mode != Mode.VIEW or is_picking:
		_place()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed:
		return
	var number := key.physical_keycode - KEY_1
	if key.keycode == KEY_TAB:
		pick(not is_picking)
	elif is_picking and number >= 0 and number < _fan.size():
		_fan[number].pressed.emit()
	elif is_picking and key.keycode == KEY_ESCAPE:
		pick(false)
	elif key.keycode == KEY_ESCAPE and mode != Mode.VIEW and _controller.tool == BuildController.Tool.NONE and _build_bar.group < 0 and not has_window.call():
		# วางเครื่องมือ ปิดตัวเลือก แล้วค่อยกลับไปชมเมือง
		choose(Mode.VIEW)
	elif FLAG_KEYS.has(key.physical_keycode) and (key.physical_keycode != KEY_V or not cards[&"post"].disabled):
		_choose_flag(FLAG_KEYS[key.physical_keycode])
	elif key.physical_keycode == KEY_C:
		_controller.sim.battle.place_flag(Battle.Order.RETREAT, _controller.town.hall_cells()[0])
	else:
		return
	get_viewport().set_input_as_handled()


## คลิกที่อื่นคือหุบพัด
func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if is_picking and button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		pick(false)
		get_viewport().set_input_as_handled()
