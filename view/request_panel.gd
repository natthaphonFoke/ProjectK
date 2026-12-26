class_name RequestPanel
extends PanelContainer
## คำขอจากเมืองเพื่อนบ้านที่ค้างอยู่ กดส่งเมื่อของครบ หรือสั่งให้ชาวบ้านหาเพิ่ม

const REFRESH_SECONDS := 0.3
const READY := Color("9be27a")
const LATE := Color("ff9a86")
## เตือนเมื่อเหลือไม่ถึงเท่านี้ชั่วโมง
const LATE_HOURS := 14.0

## หน้าต่างอื่นในคอลัมน์เดียวกัน เปิดอยู่แล้วแถบนี้หลบให้
var others: Array[Control] = []
var _sim: Simulation
var _title := Button.new()
var _rows := VBoxContainer.new()
var _open := true
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 4)
	add_child(column)
	_title.focus_mode = Control.FOCUS_NONE
	_title.flat = true
	_title.add_theme_font_size_override(&"font_size", 15)
	_title.add_theme_color_override(&"font_color", Color("ffe08a"))
	_title.tooltip_text = "คลิกเพื่อย่อหรือขยาย"
	_title.pressed.connect(func() -> void:
		_open = not _open
		_refresh())
	column.add_child(_title)
	_rows.add_theme_constant_override(&"separation", 6)
	column.add_child(_rows)
	sim.requests.changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var open := _sim.requests.open
	visible = not open.is_empty() and not others.any(func(panel: Control) -> bool: return panel.visible)
	if not visible:
		return
	_title.text = "%s คำขอจากเพื่อนบ้าน (%d)" % ["▾" if _open else "▸", open.size()]
	_rows.visible = _open
	while _rows.get_child_count() < open.size():
		_rows.add_child(_create_row(_rows.get_child_count()))
	for i in _rows.get_child_count():
		var row: HBoxContainer = _rows.get_child(i)
		row.visible = i < open.size()
		if row.visible:
			_fill(row, i)
	reset_size()


func _fill(row: HBoxContainer, index: int) -> void:
	var request := _sim.requests.open[index]
	var have := _sim.town.stock.amount(request.kind)
	var is_ready := _sim.requests.check_send(index) == Requests.SendError.OK
	var what: Label = row.get_child(0).get_child(0)
	what.text = "%s ขอ%s %d/%d" % [Region.NAMES[request.place], Goods.NAMES[request.kind], mini(have, request.amount), request.amount]
	what.modulate = READY if is_ready else Color.WHITE
	var hours := Requests.hours_left(request, _sim.ticks)
	var terms: Label = row.get_child(0).get_child(1)
	terms.text = "%d เหรียญ  เหลือ%s" % [request.coins, " %d วัน %d ชม." % [int(hours / 24.0), int(hours) % 24] if hours >= 24.0 else " %d ชม." % ceili(hours)]
	terms.modulate = LATE if hours < LATE_HOURS else Color(1, 1, 1, 0.75)
	var button: Button = row.get_child(1)
	var is_looking := not is_ready and _sim.town.stock.wants(request.kind)
	button.text = "ส่งเลย" if is_ready else "กำลังหา" if is_looking else "หาเพิ่ม"
	button.disabled = is_looking
	button.tooltip_text = "ส่งของครบได้เหรียญและไมตรีกับ%s" % Region.NAMES[request.place] if is_ready else "ให้ชาวบ้านไปหา%sเพิ่ม" % Goods.NAMES[request.kind]


func _create_row(index: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 12)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	for font_size: int in [14, 12]:
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", font_size)
		words.add_child(label)
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.x = 74.0
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override(&"font_size", 14)
	button.pressed.connect(func() -> void:
		if not _sim.requests.send(index):
			_sim.requests.prepare(index)
		_refresh())
	row.add_child(button)
	return row
