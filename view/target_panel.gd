class_name TargetPanel
extends PanelContainer
## ให้ผู้เล่นตั้งว่าจะเริ่มและหยุดหาของแต่ละชนิดเมื่อไร แถบกลางคือของที่มีตอนนี้

signal closed

const CHANGE := 10

var _town: Town
var _stock: Stockpile
var _rows: Dictionary[int, HBoxContainer] = {}


func setup(town: Town) -> void:
	_town = town
	_stock = town.stock
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 4)
	add_child(column)
	column.add_child(Kit.header("เป้าคลัง", closed.emit, "ปิด", Kit.picture(&"card_storehouse"), Kit.LINE_BROWN))
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override(&"separation", 6)
	column.add_child(heads)
	for part: Array in [[&"", "", 104.0], [&"search", "เริ่มหาเมื่อต่ำกว่า", 104.0], [&"", "", 124.0], [&"check", "หยุดเมื่อถึง", 104.0], [&"coin", "รับซื้อ", 74.0]]:
		var head := HBoxContainer.new()
		head.alignment = BoxContainer.ALIGNMENT_CENTER
		head.custom_minimum_size.x = part[2]
		heads.add_child(head)
		if part[0]:
			if part[0] != &"coin":
				head.add_child(Kit.image(Kit.glyph(part[0]), 16.0))
			head.add_child(Kit.label(part[1], 13, Kit.SOFT))
	for kind: int in Skills.FOR_GOODS:
		_rows[kind] = _create_row(kind)
		column.add_child(_rows[kind])
	_stock.changed.connect(_refresh)
	town.changed.connect(_refresh)
	visibility_changed.connect(_refresh)
	_refresh()


func _create_row(kind: Goods.Kind) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	var what := HBoxContainer.new()
	what.custom_minimum_size.x = 104.0
	row.add_child(what)
	what.add_child(Kit.goods_icon(kind, 32.0))
	what.add_child(Kit.label(Goods.NAMES[kind], 14))
	row.add_child(_create_stepper(kind, 1, 0))
	var middle := HBoxContainer.new()
	middle.custom_minimum_size.x = 124.0
	middle.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(middle)
	var bar := Kit.bar(&"green", 12.0)
	bar.custom_minimum_size.x = 92.0
	middle.add_child(bar)
	middle.add_child(Kit.image(null, 18.0))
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
	box.custom_minimum_size.x = 104.0
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override(&"separation", 3)
	var change := func(way: int) -> void:
		var low := _stock.low_target(kind) + way * low_step * CHANGE
		var high := _stock.high_target(kind) + way * high_step * CHANGE
		# ไม่ให้สองเป้าชนกัน
		if low >= 0 and low < high:
			_stock.set_targets(kind, low, high)
	box.add_child(Kit.round_button(&"minus", "ลด", change.bind(-1), 28.0))
	var number := Kit.label("", 16)
	number.custom_minimum_size.x = 36.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(number)
	box.add_child(Kit.round_button(&"plus", "เพิ่ม", change.bind(1), 28.0))
	return box


func _refresh() -> void:
	if not visible:
		return
	for kind in _rows:
		var row := _rows[kind]
		# ของที่ต้องมีโรงงานก่อน แสดงเมื่อมีโรงงานแล้ว
		row.visible = _town.can_get(kind)
		(row.get_child(1).get_child(1) as Label).text = str(_stock.low_target(kind))
		(row.get_child(3).get_child(1) as Label).text = str(_stock.high_target(kind))
		var bar: ProgressBar = row.get_child(2).get_child(0)
		bar.max_value = _stock.high_target(kind)
		bar.value = _stock.amount(kind)
		var is_wanted := _stock.wants(kind)
		var is_buying := _stock.is_buying(kind)
		(row.get_child(4) as CheckButton).set_pressed_no_signal(is_buying)
		for part in 4:
			(row.get_child(part) as Control).modulate = Color.WHITE if is_buying else Color(1, 1, 1, 0.45)
		Kit.paint_bar(bar, &"brass" if is_wanted else &"green")
		bar.tooltip_text = "มี %d" % _stock.amount(kind)
		var state: TextureRect = row.get_child(2).get_child(1)
		state.texture = Kit.glyph(&"search" if is_wanted else &"check")
		state.tooltip_text = "กำลังหา" if is_wanted else "พอแล้ว" if is_buying else "ปิดรับซื้อ"
	reset_size.call_deferred()
