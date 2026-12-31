class_name HallRing
extends Control
## กดศาลากลางแล้วคำสั่งของเมืองลอยออกมารอบอาคาร: คุยกับหัวหน้า ติดประกาศ ออกสำรวจ งานเงินคลัง และเทศกาล
## ปุ่มที่มีเรื่องย่อยเปลี่ยนวงเป็นเรื่องย่อยของมัน กดที่ว่างหรือ Esc ถอยกลับทีละชั้น หน้าจอหลักเป็นคนผูกหน้าต่าง

signal opened

const MAIN := &""
## วงใหญ่เรียงจากซ้ายไปขวาตามครึ่งวงเหนืออาคาร: ชื่อ ภาพ ป้าย คำอธิบาย
const CARDS: Dictionary[StringName, Array] = {
	MAIN: [
		[&"post", &"card_notice_board", "ติดประกาศ", "หาคนไปล่า หรือพาของไปขายเมืองอื่น"],
		[&"scout", &"card_signpost", "ออกสำรวจ", "ประกาศรับสมัครและจ้างคณะสำรวจฝ่าหมอก\nต้องรอคณะรอดกลับมาก่อนจึงจะเปิดแผนที่"],
		[&"chief", &"mode_talk", "คุยกับหัวหน้า", "ฟังเรื่องที่หัวหน้ารวมมาจากชาวบ้าน"],
		[&"care", &"mode_care", "งาน เงิน คลัง", "ใครทำอะไร ค่าจ้าง ภาษี และเป้าคลัง"],
		[&"festival", &"card_festival_arch", "เทศกาล", ""]],
	&"post": [
		[&"team", &"card_banner", "ไล่ศัตรู", ""],
		[&"map", &"mode_adventure", "แผนที่โลก", "แผนที่โลก (M)"]],
	&"care": [
		[&"work", &"card_works", "งานและเงิน", "งานและเงิน (J)\nใครทำอะไร ค่าจ้างและภาษี"],
		[&"targets", &"card_storehouse", "คลังของเมือง", "มีอะไรเท่าไร ได้และใช้วันละเท่าไร และจะให้หาไว้แค่ไหน"],
		[&"people", &"people", "ชาวบ้าน", "รายชื่อทุกคน ใครอยู่ที่ไหน รู้สึกอย่างไร"],
		[&"accept", &"card_homes", "รับคนเอง", "รับทุกคนที่มาขออยู่โดยไม่ต้องถาม"]]}
## กดแล้วเปิดปิดค้างไว้ วงไม่หุบ
const SWITCHES: Array[StringName] = [&"accept", &"air", &"land"]

const BIG := 74.0
const RADIUS := Vector2(196.0, 158.0)
## มุมของปุ่มซ้ายสุดและขวาสุด วัดจากแนวขวาทวนเข็ม ต่ำกว่าแนวนอนนิดหน่อยให้โอบอาคาร
const FROM := 196.0
const TO := -16.0
## จำนวนปุ่มที่กางเต็มวง น้อยกว่านี้กางแคบลง
const FULL := 5
const OPEN_SECONDS := 0.24
const MARGIN := 14.0

var cards: Dictionary[StringName, ToolCard] = {}
var is_open := false
## จุดบนจอของศาลากลาง ตั้งโดยหน้าจอหลัก
var anchor := Callable()
var level := MAIN
var _groups: Dictionary[StringName, Array] = {}
var _controller: BuildController
var _grown := 0.0


func setup(controller: BuildController) -> void:
	_controller = controller
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for group in CARDS:
		_groups[group] = []
		for about: Array in CARDS[group]:
			_add(group, about[0], Kit.picture(about[1]), about[2], about[3])
	var sim := controller.sim
	if sim.pollution.enabled:
		_add(&"care", &"air", Kit.picture(&"tile_water"), "อากาศและน้ำ", "ดูว่าควัน กลิ่น และน้ำเสียไปถึงไหน\nม่วงควัน เหลืองกลิ่น เขียวน้ำเสีย")
		cards[&"air"].toggled.connect(func(on: bool) -> void: _controller.shows_air = on)
	if sim.virtues.enabled:
		_add(&"care", &"land", Kit.picture(&"tile_wheat"), "ดินและลม", "ดูว่าตรงไหนเหมาะกับไร่ สวน คอกแกะ และเหมือง\nสร้างบนที่ที่เหมาะได้ผลมากขึ้น")
		cards[&"land"].toggled.connect(func(on: bool) -> void: _controller.shows_land = on)
	for name in cards:
		if CARDS.has(name):
			cards[name].pressed.connect(show_level.bind(name))
		elif name not in SWITCHES:
			cards[name].pressed.connect(close)
	controller.tool_changed.connect(func() -> void:
		if controller.tool != BuildController.Tool.NONE:
			close())


func _add(group: StringName, name: StringName, picture: Texture2D, title: String, tip: String) -> void:
	var card := ToolCard.new(picture, BIG, "", title)
	card.toggle_mode = name in SWITCHES
	card.tooltip_text = tip
	card.custom_minimum_size.y = card.across + ToolCard.NAME_SPACE
	card.hide()
	add_child(card)
	cards[name] = card
	_groups[group].append(card)


func open() -> void:
	if not is_open:
		is_open = true
		show_level(MAIN)
		opened.emit()


## วงของเรื่องย่อย หรือวงใหญ่
func show_level(group: StringName) -> void:
	level = group
	_grown = 0.0
	for name in _groups:
		for card: ToolCard in _groups[name]:
			card.visible = is_open and name == group
	_place()


func close() -> void:
	if not is_open:
		return
	is_open = false
	# แผ่นสีดินกับอากาศดูได้ระหว่างที่วงเปิดอยู่
	for name: StringName in [&"air", &"land"]:
		if cards.has(name):
			cards[name].button_pressed = false
	show_level(MAIN)


## ถอยหนึ่งชั้น
func back() -> void:
	if level == MAIN:
		close()
	else:
		show_level(MAIN)


func _process(delta: float) -> void:
	if is_open:
		_grown = minf(_grown + delta / OPEN_SECONDS, 1.0)
		_place()


func _place() -> void:
	if not is_open or not anchor.is_valid():
		return
	var middle: Vector2 = anchor.call()
	var row: Array = _groups[level]
	var ease_in := ease(_grown, 0.3)
	# วงต้องอยู่ในจอทั้งวง แม้ศาลากลางอยู่ริมจอ
	var most := RADIUS + Vector2(BIG, BIG) / 2.0 + Vector2.ONE * MARGIN
	middle = Vector2(clampf(middle.x, most.x, maxf(size.x - most.x, most.x)), clampf(middle.y, most.y, maxf(size.y - BIG * 2.4, most.y)))
	for i in row.size():
		var card: ToolCard = row[i]
		card.reset_size()
		var spot := middle + place_of(i, row.size()) * lerpf(0.35, 1.0, ease_in)
		card.position = (spot - Vector2(card.size.x, card.across) / 2.0).round()
		card.modulate.a = ease_in


## ที่ของปุ่มที่ i จากทั้งหมด วัดจากกลางอาคาร
static func place_of(i: int, count: int) -> Vector2:
	var half := (FROM - TO) / 2.0 * minf(float(count - 1) / (FULL - 1), 1.0)
	var middle := (FROM + TO) / 2.0
	var angle := deg_to_rad(middle + lerpf(half, -half, float(i) / maxi(count - 1, 1)))
	return Vector2(cos(angle) * RADIUS.x, -sin(angle) * RADIUS.y)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var key := event as InputEventKey
	if not is_open or not (button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT or key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE):
		return
	back()
	get_viewport().set_input_as_handled()
