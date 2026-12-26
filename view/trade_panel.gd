class_name TradePanel
extends PanelContainer
## หน้าต่างซื้อขาย เปิดเองเมื่อพ่อค้ามาถึง ย่อได้ด้วยการกดหัวข้อ

signal look_requested(cell: Vector2i)

const SALE_COLOR := Color("9be27a")
const BUY_COLOR := Color("8fc8f0")
const REFRESH_SECONDS := 0.25
const ERROR_TEXT: Dictionary[int, String] = {
	Trade.DealError.OK: "", Trade.DealError.SOLD_OUT: "ครบแล้ว", Trade.DealError.NO_GOODS: "ของไม่พอ",
	Trade.DealError.NO_COINS: "เหรียญไม่พอ", Trade.DealError.NO_SPACE: "คลังเต็ม",
}

var _sim: Simulation
var _title := Button.new()
var _body := VBoxContainer.new()
var _hint := Label.new()
var _rows := GridContainer.new()
var _auto := CheckBox.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	_title.focus_mode = Control.FOCUS_NONE
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.pressed.connect(func() -> void:
		_body.visible = not _body.visible
		reset_size())
	top.add_child(_title)
	var look := Button.new()
	look.text = "ไปดู"
	look.focus_mode = Control.FOCUS_NONE
	look.pressed.connect(func() -> void: look_requested.emit(sim.trade.merchant.cell()))
	top.add_child(look)
	column.add_child(_body)
	_hint.modulate = Color(1, 1, 1, 0.7)
	_hint.add_theme_font_size_override(&"font_size", 13)
	_body.add_child(_hint)
	_rows.columns = 3
	_rows.add_theme_constant_override(&"h_separation", 14)
	_body.add_child(_rows)
	_auto.text = "ขายของที่เกินครึ่งเป้าคลังให้เอง"
	_auto.focus_mode = Control.FOCUS_NONE
	_auto.button_pressed = sim.trade.auto_sell
	_auto.toggled.connect(func(on: bool) -> void: sim.trade.auto_sell = on)
	_body.add_child(_auto)
	sim.trade.changed.connect(_fill)
	sim.trade.arrived.connect(func(_place: Region.Place) -> void: _body.show())
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	_refresh()


func _fill() -> void:
	var trade := _sim.trade
	visible = trade.state == Trade.State.STAYING
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if not visible:
		return
	for i in trade.deals.size():
		var deal := trade.deals[i]
		var line := Label.new()
		line.text = "%s %s %d" % ["ขาย" if deal.is_sale else "ซื้อ", Goods.NAMES[deal.kind], Trade.LOT]
		line.modulate = SALE_COLOR if deal.is_sale else BUY_COLOR
		_rows.add_child(line)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.x = 120
		button.text = ("ได้ %d เหรียญ" if deal.is_sale else "จ่าย %d เหรียญ") % deal.price
		button.pressed.connect(trade.deal_with.bind(i))
		_rows.add_child(button)
		var note := Label.new()
		note.custom_minimum_size.x = 84
		note.add_theme_font_size_override(&"font_size", 13)
		_rows.add_child(note)
	_refresh()
	reset_size()


func _refresh() -> void:
	var trade := _sim.trade
	_title.text = "พ่อค้าจาก%s  %s" % [Region.NAMES[trade.place], "▾" if _body.visible else "▸"]
	_hint.text = "%s\nไมตรี: %s  อยู่อีก %d วินาที" % [Region.HINTS[trade.place], _sim.region.level_name(trade.place), ceili(trade.time_left)]
	for i in trade.deals.size():
		var error := trade.check_deal(i)
		var button: Button = _rows.get_child(i * 3 + 1)
		button.disabled = error != Trade.DealError.OK
		var note: Label = _rows.get_child(i * 3 + 2)
		note.text = ERROR_TEXT[error] if error != Trade.DealError.OK else "อีก %d ครั้ง" % trade.deals[i].lots
