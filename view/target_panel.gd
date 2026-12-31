class_name TargetPanel
extends PanelContainer
## คลังของเมือง: มีเท่าไรจากที่เก็บได้ ได้กับใช้วันละเท่าไร จะให้เริ่มและหยุดหาเมื่อไร และทำอะไรกับของล้น

signal closed
## อยากวางโรงเก็บของเพิ่ม
signal storehouse_requested

const CHANGE := 10
const NAME_WIDTH := 116.0
const BAR_WIDTH := 132.0
const FLOW_WIDTH := 92.0
const STEP_WIDTH := 100.0
const BUY_WIDTH := 58.0
const REFRESH_SECONDS := 0.5
## หมวดตามการใช้งาน ของชนิดใหม่ที่ไม่อยู่ในนี้ไปอยู่หมวดสุดท้าย
const GROUPS: Array[Array] = [
	["อาหาร", [Goods.Kind.CROPS, Goods.Kind.BREAD, Goods.Kind.MEAT, Goods.Kind.FISH, Goods.Kind.FRUIT]],
	["วัสดุก่อสร้าง", [Goods.Kind.WOOD, Goods.Kind.STONE]],
	["ของแปรรูปและวัตถุดิบ", []]]

var _sim: Simulation
var _town: Town
var _stock: Stockpile
var _rows: Dictionary[int, HBoxContainer] = {}
## ชื่อหมวด กับของในหมวด ซ่อนชื่อเมื่อไม่มีของให้ดู
var _titles: Dictionary[Label, Array] = {}
var _room := Kit.label("", 14)
var _potions := HBoxContainer.new()
var _sell := CheckButton.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	_town = sim.town
	_stock = _town.stock
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	add_child(column)
	column.add_child(Kit.header("คลังของเมือง", closed.emit, "ปิด", Kit.picture(&"card_storehouse"), Kit.LINE_BROWN))
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override(&"separation", 8)
	column.add_child(heads)
	for part: Array in [["", NAME_WIDTH, ""], ["มี / เก็บได้", BAR_WIDTH, ""], ["ได้ / ใช้ต่อวัน", FLOW_WIDTH, "นับจากเมื่อวาน"], ["หาเพิ่มเมื่อต่ำกว่า", STEP_WIDTH, ""], ["หยุดเมื่อถึง", STEP_WIDTH, ""], ["รับซื้อ", BUY_WIDTH, "ปิดแล้วไม่มีใครออกไปหาของชนิดนี้"]]:
		var head := Kit.label(part[0], 12, Kit.SOFT)
		head.custom_minimum_size.x = part[1]
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if part[2]:
			head.tooltip_text = part[2]
			head.mouse_filter = Control.MOUSE_FILTER_PASS
		heads.add_child(head)
	var placed: Array[int] = []
	for group in GROUPS:
		var kinds: Array = group[1]
		if kinds.is_empty():
			kinds = Goods.Kind.values().filter(func(kind: int) -> bool: return kind not in placed)
		placed.append_array(kinds)
		var name := Kit.label(group[0], 14, Kit.TITLE)
		_titles[name] = kinds
		column.add_child(name)
		for kind: int in kinds:
			_rows[kind] = _create_row(kind)
			column.add_child(_rows[kind])
	_potions.add_theme_constant_override(&"separation", 5)
	column.add_child(_potions)
	column.add_child(Kit.divider(0.0, true))
	column.add_child(_create_foot())
	_stock.changed.connect(_refresh)
	_town.changed.connect(_refresh)
	visibility_changed.connect(_refresh)
	_refresh()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if visible and _until_refresh <= 0.0:
		_until_refresh = REFRESH_SECONDS
		_refresh()


func _create_foot() -> HBoxContainer:
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	foot.add_child(_room)
	foot.add_child(Kit.button("สร้างคลังเพิ่ม", Kit.picture(&"card_storehouse"), storehouse_requested.emit, 14))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(gap)
	_sell.focus_mode = Control.FOCUS_NONE
	_sell.add_theme_font_size_override(&"font_size", 14)
	# ใช้สวิตช์เดียวกับหน้าต่างพ่อค้า
	if _sim.counsel.enabled:
		_sell.text = "ให้หัวหน้าขายของที่เหลือ"
		_sell.tooltip_text = "หัวหน้าหมู่บ้านซื้อขายตามที่ชาวบ้านส่วนใหญ่เห็นด้วยทุกครั้งที่พ่อค้ามา"
	else:
		_sell.text = "ขายของที่เหลือเอง"
		_sell.tooltip_text = "ขายของที่เกินครึ่งเป้าคลังให้เองทุกครั้งที่พ่อค้ามา"
	_sell.toggled.connect(func(on: bool) -> void:
		if _sim.counsel.enabled:
			_sim.counsel.is_trusted = on
		else:
			_sim.trade.auto_sell = on)
	foot.add_child(_sell)
	return foot


func _create_row(kind: Goods.Kind) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	var what := HBoxContainer.new()
	what.custom_minimum_size.x = NAME_WIDTH
	row.add_child(what)
	what.add_child(Kit.goods_icon(kind, 28.0))
	what.add_child(Kit.label(Goods.NAMES[kind], 14))
	var middle := VBoxContainer.new()
	middle.custom_minimum_size.x = BAR_WIDTH
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	middle.add_theme_constant_override(&"separation", 0)
	row.add_child(middle)
	var number := Kit.label("", 13)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	middle.add_child(number)
	middle.add_child(Kit.bar(&"green", 7.0))
	var flow := HBoxContainer.new()
	flow.custom_minimum_size.x = FLOW_WIDTH
	flow.alignment = BoxContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override(&"separation", 8)
	flow.add_child(Kit.label("", 14, Kit.GOOD))
	flow.add_child(Kit.label("", 14, Kit.WARN))
	row.add_child(flow)
	# ของที่ไม่มีใครออกไปหา ไม่มีเป้าให้ตั้ง
	if not Skills.FOR_GOODS.has(kind):
		return row
	row.add_child(_create_stepper(kind, 1, 0))
	row.add_child(_create_stepper(kind, 0, 1))
	var switch := CheckButton.new()
	switch.focus_mode = Control.FOCUS_NONE
	switch.tooltip_text = "เปิดหรือปิดรับซื้อ\nปิดแล้วไม่มีใครออกไปหาของชนิดนี้"
	switch.button_pressed = _stock.is_buying(kind)
	switch.toggled.connect(func(on: bool) -> void:
		if on != _stock.is_buying(kind):
			_stock.set_buying(kind, on))
	row.add_child(switch)
	return row


func _create_stepper(kind: Goods.Kind, low_step: int, high_step: int) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.custom_minimum_size.x = STEP_WIDTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 3)
	var change := func(way: int) -> void:
		var low := _stock.low_target(kind) + way * low_step * CHANGE
		var high := _stock.high_target(kind) + way * high_step * CHANGE
		# ไม่ให้สองเป้าชนกัน
		if low >= 0 and low < high:
			_stock.set_targets(kind, low, high)
	box.add_child(Kit.round_button(&"minus", "ลด", change.bind(-1), 24.0))
	var number := Kit.label("", 15)
	number.custom_minimum_size.x = 36.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(number)
	box.add_child(Kit.round_button(&"plus", "เพิ่ม", change.bind(1), 24.0))
	return box


## ของที่ต้องมีโรงงานก่อน แสดงเมื่อมีโรงงานหรือมีของแล้ว
func _is_shown(kind: int) -> bool:
	return _town.can_get(kind) or _stock.amount(kind) > 0


func _refresh() -> void:
	if not visible:
		return
	for name in _titles:
		name.visible = _titles[name].any(_is_shown)
	for kind in _rows:
		var row := _rows[kind]
		row.visible = _is_shown(kind)
		if row.visible:
			_fill_row(kind, row)
	_room.text = "เก็บได้ชนิดละ %d" % _stock.capacity
	_sell.set_pressed_no_signal(_sim.counsel.is_trusted if _sim.counsel.enabled else _sim.trade.auto_sell)
	_fill_potions()
	reset_size.call_deferred()


func _fill_row(kind: int, row: HBoxContainer) -> void:
	var have := _stock.amount(kind)
	var number: Label = row.get_child(1).get_child(0)
	var is_full := _stock.free_space(kind) == 0
	number.text = "%d / %d%s" % [have, _stock.capacity, "  ล้น" if _stock.is_overflowing(kind) else "  เต็ม" if is_full else ""]
	Kit.tint(number, Kit.BAD if _stock.overflow_free_space(kind) == 0 else Kit.WARN if is_full else Kit.INK)
	var bar: ProgressBar = row.get_child(1).get_child(1)
	bar.value = clampf(float(have) / maxi(_stock.capacity, 1), 0.0, 1.0)
	Kit.paint_bar(bar, &"red" if _stock.overflow_free_space(kind) == 0 else &"brass" if is_full else &"green")
	var flow := row.get_child(2)
	(flow.get_child(0) as Label).text = "+%d" % _stock.made_a_day(kind)
	(flow.get_child(1) as Label).text = "−%d" % _stock.used_a_day(kind)
	if row.get_child_count() < 6:
		return
	(row.get_child(3).get_child(1) as Label).text = str(_stock.low_target(kind))
	(row.get_child(4).get_child(1) as Label).text = str(_stock.high_target(kind))
	var is_buying := _stock.is_buying(kind)
	(row.get_child(5) as CheckButton).set_pressed_no_signal(is_buying)
	for part: int in [3, 4]:
		(row.get_child(part) as Control).modulate = Color.WHITE if is_buying else Color(1, 1, 1, 0.45)
	row.tooltip_text = "กำลังหาเพิ่ม" if _stock.wants(kind) else "มีพอแล้ว ยังไม่หาเพิ่ม" if is_buying else "ปิดรับซื้อ"


## ยาบนชั้นของเรือนสมุนไพร
func _fill_potions() -> void:
	_potions.visible = _sim.potions.enabled and _sim.potions.shelf.any(func(count: int) -> bool: return count > 0)
	if not _potions.visible:
		return
	if _potions.get_child_count() == 0:
		_potions.add_child(Kit.label("ยาพร้อมใช้", 14, Kit.TITLE))
		for kind in Potions.NAMES.size():
			var icon := Kit.image(Kit.potion(kind), 24.0)
			icon.tooltip_text = "%s\n%s" % [Potions.NAMES[kind], Potions.HINTS[kind]]
			_potions.add_child(icon)
			_potions.add_child(Kit.label("", 14))
	for kind in Potions.NAMES.size():
		(_potions.get_child(2 + kind * 2) as Label).text = str(_sim.potions.shelf[kind])
