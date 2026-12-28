class_name RequestPanel
extends PanelContainer
## คำขอจากเมืองเพื่อนบ้านที่ค้างอยู่ กดส่งเมื่อของครบ หรือสั่งให้ชาวบ้านหาเพิ่ม

const REFRESH_SECONDS := 0.3
## เตือนเมื่อเหลือไม่ถึงเท่านี้ชั่วโมง
const LATE_HOURS := 14.0

## หน้าต่างอื่นในคอลัมน์เดียวกัน เปิดอยู่แล้วแถบนี้หลบให้
var others: Array[Control] = []
## ชมเมืองอยู่ บอกเฉพาะตอนที่ของพร้อมส่งหรือใกล้หมดเวลา
var is_quiet := false:
	set(on):
		is_quiet = on
		_refresh()
var _sim: Simulation
var _rows := VBoxContainer.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"TicketPanel"
	_rows.add_theme_constant_override(&"separation", 0)
	add_child(_rows)
	sim.requests.changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var open := _sim.requests.open
	visible = not open.is_empty() and not others.any(func(panel: Control) -> bool: return panel.visible) and (not is_quiet or range(open.size()).any(_is_pressing))
	if not visible:
		return
	while _rows.get_child_count() < open.size():
		_rows.add_child(_create_row(_rows.get_child_count()))
	for i in _rows.get_child_count():
		var row: HBoxContainer = _rows.get_child(i)
		row.visible = i < open.size()
		if row.visible:
			_fill(row, i)
	reset_size()


func _is_pressing(index: int) -> bool:
	return _sim.requests.check_send(index) == Requests.SendError.OK or Requests.hours_left(_sim.requests.open[index], _sim.ticks) < LATE_HOURS


func _fill(row: HBoxContainer, index: int) -> void:
	var request := _sim.requests.open[index]
	var have := _sim.town.stock.amount(request.kind)
	var is_ready := _sim.requests.check_send(index) == Requests.SendError.OK
	var column := row.get_child(0).get_child(0)
	var line := column.get_child(1)
	(column.get_child(0) as Label).text = "%sขอ" % Region.NAMES[request.place]
	(line.get_child(0) as TextureRect).texture = Kit.picture(Kit.GOODS[request.kind])
	var count: Label = line.get_child(1)
	count.text = str(mini(have, request.amount))
	count.add_theme_color_override(&"font_color", Kit.GOOD if is_ready else Kit.INK)
	(line.get_child(2) as Label).text = "/%d" % request.amount
	(row.get_child(1).get_child(0).get_child(1) as Label).text = str(request.coins)
	var hours := Requests.hours_left(request, _sim.ticks)
	var left := "%d วัน %d ชม." % [int(hours / 24.0), int(hours) % 24] if hours >= 24.0 else "%d ชม." % ceili(hours)
	var bar: ProgressBar = column.get_child(2)
	bar.value = hours / (Requests.DAYS.y * 24.0)
	Kit.paint_bar(bar, &"red" if hours < LATE_HOURS else &"brass")
	row.tooltip_text = "%sขอ%s %d ให้ %d เหรียญ\nเหลือเวลา %s" % [Region.NAMES[request.place], Goods.NAMES[request.kind], request.amount, request.coins, left]
	var button: Button = row.get_child(1).get_child(1)
	var is_looking := not is_ready and _sim.town.stock.wants(request.kind)
	button.icon = Kit.glyph(&"check" if is_ready else &"time" if is_looking else &"search")
	button.disabled = is_looking
	button.tooltip_text = "ส่งเลย ได้เหรียญและไมตรีกับ%s" % Region.NAMES[request.place] if is_ready \
		else "ชาวบ้านกำลังหาอยู่" if is_looking else "ให้ชาวบ้านไปหา%sเพิ่ม" % Goods.NAMES[request.kind]


func _create_row(index: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var body := Kit.cell(true, index > 0)
	body.custom_minimum_size = Vector2(118.0, 56.0)
	row.add_child(body)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(column)
	column.add_child(Kit.label("", 11, Kit.SOFT))
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 4)
	column.add_child(line)
	line.add_child(Kit.image(null, 24.0))
	line.add_child(Kit.title("", 17))
	var need := Kit.label("", 11, Kit.SOFT)
	need.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(need)
	column.add_child(Kit.bar(&"brass", 5.0))
	var stub := HBoxContainer.new()
	stub.custom_minimum_size.x = 74.0
	stub.alignment = BoxContainer.ALIGNMENT_CENTER
	stub.add_theme_constant_override(&"separation", 5)
	row.add_child(stub)
	var prize := VBoxContainer.new()
	prize.add_theme_constant_override(&"separation", -3)
	prize.alignment = BoxContainer.ALIGNMENT_CENTER
	stub.add_child(prize)
	prize.add_child(Kit.image(Kit.picture(&"coin"), 22.0))
	prize.add_child(Kit.title("", 14))
	for part: Control in [body, column, stub, prize] + body.find_children("*", "Control", true, false) + prize.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stub.add_child(Kit.round_button(&"search", "", func() -> void:
		if not _sim.requests.send(index):
			_sim.requests.prepare(index)
		_refresh(), 30.0))
	return row
