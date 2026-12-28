class_name InitiativePanel
extends PanelContainer
## การ์ดข้อเสนอจากชาวบ้าน: แสดงชื่อคนเสนอ เหตุผลที่อยากสร้าง ปุ่มดูจุด อนุมัติ ห้าม และสลับโหมดลงมืออัตโนมัติ

signal look_requested(cell: Vector2i)

const REFRESH_SECONDS := 0.25
const WIDTH := 320.0

var _sim: Simulation
var _title: Label
var _who := Kit.label("", 13, Kit.TITLE)
var _reason := Kit.label("", 13)
var _price := HBoxContainer.new()
var _time := Kit.bar(&"brass", 5.0)
var _auto := CheckButton.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"TicketPanel"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 4)
	add_child(column)
	var head := Kit.header("เสียงชาวบ้าน", Callable(), "", Kit.glyph(&"letter"), Kit.LINE_BROWN)
	_title = head.find_child("Title", true, false)
	column.add_child(head)
	_time.max_value = Initiatives.PATIENCE
	_time.tooltip_text = "เวลาก่อนชาวบ้านลงมือเองเมื่อเปิดโหมดอัตโนมัติ"
	column.add_child(_time)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override(&"margin_left", 10)
	pad.add_theme_constant_override(&"margin_right", 10)
	pad.add_theme_constant_override(&"margin_top", 6)
	pad.add_theme_constant_override(&"margin_bottom", 8)
	column.add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 5)
	pad.add_child(body)
	body.add_child(_who)
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.custom_minimum_size.x = WIDTH - 20.0
	body.add_child(_reason)
	_price.alignment = BoxContainer.ALIGNMENT_BEGIN
	body.add_child(_price)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	body.add_child(row)
	var look_btn := Kit.button("ดูจุด", null, func() -> void:
		if not _sim.initiatives.pending.is_empty():
			look_requested.emit(_sim.initiatives.pending.cell as Vector2i), 12)
	row.add_child(look_btn)
	var ok_btn := Kit.button("ฟังขึ้น ทำเลย", null, func() -> void: _sim.initiatives.approve(), 12)
	ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(ok_btn)
	var no_btn := Kit.button("ห้ามก่อน", null, func() -> void: _sim.initiatives.veto(), 12)
	row.add_child(no_btn)
	_auto.text = "ปล่อยชาวบ้านลงมือเองเมื่อครบเวลา"
	_auto.add_theme_font_size_override(&"font_size", 11)
	_auto.button_pressed = _sim.initiatives.auto_act
	_auto.toggled.connect(func(on: bool) -> void: _sim.initiatives.set_auto_act(on))
	body.add_child(_auto)
	sim.initiatives.changed.connect(_fill)
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0 or _sim.initiatives.pending.is_empty():
		return
	_until_refresh = REFRESH_SECONDS
	_time.value = float(_sim.initiatives.pending.get("time_left", 0.0))


func _fill() -> void:
	var item := _sim.initiatives.pending
	visible = not item.is_empty()
	if not visible:
		return
	_title.text = str(item.get("title", "ข้อเสนอชาวบ้าน"))
	var tag := " (ใกล้ของเดิม)" if bool(item.get("is_near_existing", false)) else ""
	_who.text = "%s เสนอ%s:" % [str(item.get("who_name", "ชาวบ้าน")), tag]
	_reason.text = "“%s”" % str(item.get("reason", ""))
	var cost: Dictionary[int, int] = {}
	cost.assign(item.get("cost", {}))
	Kit.fill_price(_price, cost, 14, 0, _sim.town.stock)
	_price.visible = _price.get_child_count() > 0
	_auto.set_pressed_no_signal(_sim.initiatives.auto_act)
	_time.visible = _sim.initiatives.auto_act
	_time.value = float(item.get("time_left", Initiatives.PATIENCE))
	_until_refresh = 0.0
	reset_size.call_deferred()
