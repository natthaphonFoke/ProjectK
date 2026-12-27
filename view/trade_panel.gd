class_name TradePanel
extends PanelContainer
## หน้าต่างซื้อขาย เปิดเองเมื่อพ่อค้ามาถึง ลูกศรบอกว่าให้อะไรได้อะไร ย่อได้ด้วยการกดภาพเมือง

signal look_requested(cell: Vector2i)

const REFRESH_SECONDS := 0.25
const ERROR_TEXT: Dictionary[int, String] = {
	Trade.DealError.OK: "", Trade.DealError.SOLD_OUT: "ครบแล้ว", Trade.DealError.NO_GOODS: "ของไม่พอ",
	Trade.DealError.NO_COINS: "เหรียญไม่พอ", Trade.DealError.NO_SPACE: "คลังเต็ม",
}

var _sim: Simulation
var _place := Button.new()
var _title := Kit.label("", 17, Kit.TITLE)
var _hearts := HBoxContainer.new()
var _time := Kit.bar(&"brass", 9.0)
var _body := VBoxContainer.new()
var _rows := VBoxContainer.new()
var _auto := CheckButton.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 8)
	column.add_child(top)
	_place.theme_type_variation = &"PlainButton"
	_place.focus_mode = Control.FOCUS_NONE
	_place.expand_icon = true
	_place.custom_minimum_size = Vector2(58, 58)
	_place.pressed.connect(func() -> void:
		_body.visible = not _body.visible
		reset_size())
	top.add_child(_place)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(words)
	words.add_child(_title)
	words.add_child(_hearts)
	words.add_child(_time)
	_hearts.add_theme_constant_override(&"separation", 2)
	for i in Region.LEVELS.size() + 1:
		_hearts.add_child(Kit.image(Kit.glyph(&"heart"), 15.0))
	top.add_child(Kit.round_button(&"look", "ไปดูเกวียน", func() -> void: look_requested.emit(sim.trade.merchant.cell()), 34.0))
	column.add_child(_body)
	_rows.add_theme_constant_override(&"separation", 3)
	_body.add_child(_rows)
	_auto.icon = Kit.picture(&"coin")
	_auto.add_theme_constant_override(&"icon_max_width", 24)
	_auto.text = "ขายของที่เหลือเอง"
	_auto.add_theme_font_size_override(&"font_size", 13)
	_auto.tooltip_text = "ขายของที่เกินครึ่งเป้าคลังให้เองทุกครั้งที่พ่อค้ามา"
	_auto.focus_mode = Control.FOCUS_NONE
	_auto.button_pressed = sim.trade.auto_sell
	_auto.toggled.connect(func(on: bool) -> void: sim.trade.auto_sell = on)
	_body.add_child(_auto)
	sim.trade.changed.connect(_fill)
	sim.trade.arrived.connect(func(_from: Region.Place) -> void: _body.show())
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
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 5)
		_rows.add_child(row)
		var goods: Array[Control] = [Kit.goods_icon(deal.kind, 34.0), Kit.label(str(Trade.LOT), 16)]
		var coins: Array[Control] = [Kit.image(Kit.picture(&"coin"), 28.0), Kit.label(str(deal.price), 16)]
		goods[1].custom_minimum_size.x = 24.0
		coins[1].custom_minimum_size.x = 34.0
		# ซ้ายคือสิ่งที่เราให้ ขวาคือสิ่งที่ได้
		for part: Control in (goods if deal.is_sale else coins) + [Kit.image(Kit.glyph(&"arrow"), 18.0)] + (coins if deal.is_sale else goods):
			row.add_child(part)
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(gap)
		var left := Kit.label("", 13, Kit.SOFT)
		row.add_child(left)
		var button := Kit.round_button(&"check", "", trade.deal_with.bind(i), 32.0)
		row.add_child(button)
	_time.max_value = maxf(trade.time_left, 1.0) if _time.max_value <= 1.0 or trade.time_left > _time.max_value else _time.max_value
	_refresh()
	reset_size()


func _refresh() -> void:
	var trade := _sim.trade
	_place.icon = Kit.picture(Kit.PLACES[trade.place])
	_place.tooltip_text = "%s\nกดเพื่อย่อหรือขยาย" % Region.HINTS[trade.place]
	_title.text = Region.NAMES[trade.place]
	var friendship: float = _sim.region.friendship[trade.place]
	for i in _hearts.get_child_count():
		var is_full := i == 0 or friendship >= Region.LEVELS[i - 1]
		(_hearts.get_child(i) as Control).modulate = Color(2.2, 0.75, 0.6) if is_full else Color(1, 1, 1, 0.25)
	_hearts.tooltip_text = "ไมตรี: %s" % _sim.region.level_name(trade.place)
	_time.value = trade.time_left
	_time.tooltip_text = "อยู่อีก %d วินาที" % ceili(trade.time_left)
	for i in trade.deals.size():
		var deal := trade.deals[i]
		var error := trade.check_deal(i)
		var button: Button = _rows.get_child(i).get_child(-1)
		button.disabled = error != Trade.DealError.OK
		button.tooltip_text = ERROR_TEXT[error] if button.disabled else "%s %s %d %s %d เหรียญ" % ["ขาย" if deal.is_sale else "ซื้อ", Goods.NAMES[deal.kind], Trade.LOT, "ได้" if deal.is_sale else "จ่าย", deal.price]
		var left: Label = _rows.get_child(i).get_child(-2)
		left.text = "×%d" % deal.lots
		left.tooltip_text = "ทำได้อีก %d ครั้ง" % deal.lots
