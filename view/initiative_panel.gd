class_name InitiativePanel
extends PanelContainer
## การ์ดข้อเสนอจากชาวบ้าน: แสดงชื่อคนเสนอ เหตุผลที่อยากสร้าง ปุ่มดูจุด อนุมัติ ห้าม และสลับโหมดลงมืออัตโนมัติ

signal look_requested(cell: Vector2i)
signal move_requested(item: Dictionary)

const REFRESH_SECONDS := 0.25
const WIDTH := 320.0

var _sim: Simulation
var _title: Label
var _who := Kit.label("", 13, Kit.TITLE)
var _reason := Kit.label("", 13)
var _price := HBoxContainer.new()
var _time := Kit.bar(&"brass", 5.0)
var _auto := CheckButton.new()
var _size := Kit.label("", 13, Kit.SOFT)
var _move: Button
var _back: Button
var _ok: Button
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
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
	pad.add_theme_constant_override(&"margin_top", 6)
	pad.add_theme_constant_override(&"margin_bottom", 2)
	column.add_child(pad)
	var body := VBoxContainer.new()
	body.add_theme_constant_override(&"separation", 5)
	pad.add_child(body)
	body.add_child(_who)
	_reason.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reason.custom_minimum_size.x = WIDTH
	body.add_child(_reason)
	_price.alignment = BoxContainer.ALIGNMENT_BEGIN
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override(&"separation", 10)
	body.add_child(facts)
	facts.add_child(_price)
	facts.add_child(_size)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	body.add_child(row)
	var look_btn := Kit.button("ดูจุด", null, func() -> void:
		if not _sim.initiatives.pending.is_empty():
			_sim.initiatives.is_held = true
			look_requested.emit(_sim.initiatives.pending.cell as Vector2i), 12)
	look_btn.tooltip_text = "ตัวแบบขึ้นอยู่ตรงนั้นแล้ว เวลาหยุดรอจนกว่าจะตัดสินใจ"
	row.add_child(look_btn)
	_move = Kit.button("ย้ายที่", null, func() -> void: move_requested.emit(_sim.initiatives.pending), 12)
	_move.tooltip_text = "เลือกที่ใหม่ด้วยเมาส์ กด R หมุน"
	row.add_child(_move)
	_back = Kit.button("คืนที่เดิม", null, func() -> void: _sim.initiatives.put_back(_sim.initiatives.pending), 12)
	row.add_child(_back)
	_ok = Kit.button("ทำตรงนี้", null, func() -> void: _sim.initiatives.approve(), 12)
	_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_ok)
	var no_btn := Kit.button("ไม่เอา", null, func() -> void: _sim.initiatives.veto(), 12)
	row.add_child(no_btn)
	_auto.text = "ปล่อยชาวบ้านลงมือเองเมื่อครบเวลา"
	_auto.add_theme_font_size_override(&"font_size", 11)
	_auto.button_pressed = _sim.initiatives.auto_act
	_auto.toggled.connect(func(on: bool) -> void: _sim.initiatives.set_auto_act(on))
	body.add_child(_auto)
	sim.initiatives.changed.connect(_fill)
	sim.counsel.changed.connect(_fill)
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0 or _sim.initiatives.pending.is_empty():
		return
	_until_refresh = REFRESH_SECONDS
	_time.value = float(_sim.initiatives.pending.get("time_left", 0.0))
	_time.modulate.a = 0.35 if _sim.initiatives.is_held else 1.0
	_check()


func _fill() -> void:
	var item := _sim.initiatives.pending
	# เรื่องของหัวหน้าหมู่บ้านมาก่อน
	visible = not item.is_empty() and _sim.counsel.top().is_empty()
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
	_move.visible = int(item.kind) in Initiatives.MOVABLE
	_back.visible = item.has("first")
	_size.text = size_of(_sim, item)
	_size.visible = not _size.text.is_empty()
	_check()
	_auto.set_pressed_no_signal(_sim.initiatives.auto_act)
	_time.visible = _sim.initiatives.acts_alone(item)
	_time.value = float(item.get("time_left", Initiatives.PATIENCE))
	_until_refresh = 0.0
	reset_size.call_deferred()


## วางตรงที่เลือกไว้ไม่ได้ ปุ่มกดไม่ลงและบอกเหตุผล
func _check() -> void:
	var problem := _sim.initiatives.problem_of(_sim.initiatives.pending)
	_ok.disabled = problem not in [Town.BuildError.OK, Town.BuildError.CANT_AFFORD]
	_ok.tooltip_text = BuildController.ERROR_TEXT[problem]


## ที่ที่ใช้ หรือความยาวของแนว
static func size_of(sim: Simulation, item: Dictionary) -> String:
	var plan := sim.initiatives.plan_of(item)
	if plan:
		return "ใช้ที่ %dx%d ช่อง" % [plan.front().x, plan.front().y]
	var path: Array = item.get("path", [])
	if path.is_empty():
		return ""
	return "%d ช่อง%s" % [path.size(), " ไม่เสียของ" if (item.get("cost", {}) as Dictionary).is_empty() else ""]
