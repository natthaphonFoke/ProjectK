class_name TradePanel
extends PanelContainer
## หน้าต่างซื้อขาย เปิดเองเมื่อพ่อค้ามาถึง ลูกศรบอกว่าให้อะไรได้อะไร ย่อได้ด้วยการกดภาพเมือง

signal look_requested(cell: Vector2i)

const REFRESH_SECONDS := 0.25
const WIDTH := 246.0
const ERROR_TEXT: Dictionary[int, String] = {
	Trade.DealError.OK: "", Trade.DealError.SOLD_OUT: "ครบแล้ว", Trade.DealError.NO_GOODS: "ของไม่พอ",
	Trade.DealError.NO_COINS: "เหรียญไม่พอ", Trade.DealError.NO_SPACE: "คลังเต็ม",
}

var _sim: Simulation
var _place := Button.new()
var _title: Label
var _hearts := HBoxContainer.new()
var _time := Kit.bar(&"brass", 5.0)
var _body := VBoxContainer.new()
var _rows := VBoxContainer.new()
var _auto := CheckButton.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_place.theme_type_variation = &"PlainButton"
	_place.focus_mode = Control.FOCUS_NONE
	_place.expand_icon = true
	_place.pressed.connect(func() -> void:
		_body.visible = not _body.visible
		reset_size())
	_hearts.add_theme_constant_override(&"separation", 1)
	for i in Region.LEVELS.size() + 1:
		_hearts.add_child(Kit.image(Kit.glyph(&"heart"), 14.0))
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"PillPanel"
	pill.add_child(_hearts)
	var head := Kit.header("", Callable(), "", null, Kit.LINE_AMBER,
		[pill, Kit.round_button(&"look", "ไปดูเกวียน", func() -> void: look_requested.emit(sim.trade.merchant.cell()), 26.0)] as Array[Control])
	_title = head.find_child("Title", true, false)
	# ภาพเมืองโผล่พ้นขอบบน กดเพื่อย่อเหลือแต่หัว
	var spot := Control.new()
	spot.custom_minimum_size = Vector2(42.0, 30.0)
	_place.position = Vector2(-8.0, -26.0)
	_place.size = Vector2(56.0, 56.0)
	spot.add_child(_place)
	head.get_child(0).add_child(spot)
	head.get_child(0).move_child(spot, 0)
	column.add_child(head)
	column.add_child(_time)
	column.add_child(_body)
	_body.add_theme_constant_override(&"separation", 0)
	_rows.add_theme_constant_override(&"separation", 0)
	_body.add_child(_rows)
	_auto.icon = Kit.picture(&"coin")
	_auto.add_theme_constant_override(&"icon_max_width", 24)
	_auto.text = "ขายของที่เหลือเอง"
	_auto.add_theme_font_size_override(&"font_size", 13)
	_auto.tooltip_text = "ขายของที่เกินครึ่งเป้าคลังให้เองทุกครั้งที่พ่อค้ามา"
	_auto.focus_mode = Control.FOCUS_NONE
	_auto.button_pressed = sim.trade.auto_sell
	_auto.toggled.connect(func(on: bool) -> void:
		if sim.counsel.enabled:
			sim.counsel.is_trusted = on
		else:
			sim.trade.auto_sell = on)
	if sim.counsel.enabled:
		_auto.text = "ให้หัวหน้าซื้อขายเอง"
		_auto.tooltip_text = "หัวหน้าหมู่บ้านซื้อขายตามที่ชาวบ้านส่วนใหญ่เห็นด้วยทุกครั้งที่พ่อค้ามา"
		_auto.button_pressed = sim.counsel.is_trusted
	_body.add_child(_auto)
	sim.trade.changed.connect(_fill)
	sim.trade.arrived.connect(func(_from: Region.Place) -> void: _body.visible = not sim.counsel.is_trusted)
	sim.counsel.settled.connect(func(_card: Dictionary, choice: Counsel.Choice, _by_self: bool) -> void:
		if choice == Counsel.Choice.SELF:
			_body.show())
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	_refresh()


func _fill() -> void:
	var trade := _sim.trade
	# หัวหน้าหมู่บ้านคุยก่อน เลือกเองได้เมื่อขอ หรือดูย้อนได้เมื่อให้หัวหน้าจัดการ
	visible = trade.state == Trade.State.STAYING and (not _sim.counsel.enabled or _sim.counsel.is_market_open or _sim.counsel.is_trusted and not _sim.counsel.is_talking())
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	if not visible:
		return
	for i in trade.deals.size():
		var deal := trade.deals[i]
		var cell := Kit.cell(false, i > 0)
		_rows.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 5)
		cell.add_child(row)
		var goods: Array[Control] = [Kit.goods_icon(deal.kind, 30.0), Kit.title(str(Trade.LOT), 16)]
		var coins: Array[Control] = [Kit.image(Kit.picture(&"coin"), 28.0), Kit.title(str(deal.price), 16)]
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
		var button := Kit.round_button(&"check", "", trade.deal_with.bind(i), 28.0)
		row.add_child(button)
	_time.max_value = maxf(trade.time_left, 1.0) if _time.max_value <= 1.0 or trade.time_left > _time.max_value else _time.max_value
	_refresh()
	reset_size()


func _refresh() -> void:
	var trade := _sim.trade
	if _sim.counsel.enabled:
		_auto.set_pressed_no_signal(_sim.counsel.is_trusted)
	_place.icon = Kit.picture(Kit.PLACES[trade.place])
	_place.tooltip_text = "%s\nกดเพื่อย่อหรือขยาย" % Region.HINTS[trade.place]
	_title.text = Region.NAMES[trade.place]
	var friendship: float = _sim.region.friendship[trade.place]
	for i in _hearts.get_child_count():
		var is_full := i == 0 or friendship >= Region.LEVELS[i - 1]
		(_hearts.get_child(i) as Control).modulate = Color.WHITE if is_full else Color(0.55, 0.58, 0.62, 0.32)
	_hearts.tooltip_text = "ไมตรี: %s" % _sim.region.level_name(trade.place)
	_time.value = trade.time_left
	_time.tooltip_text = "อยู่อีก %d วินาที" % ceili(trade.time_left)
	for i in trade.deals.size():
		var deal := trade.deals[i]
		var error := trade.check_deal(i)
		var button: Button = _rows.get_child(i).get_child(0).get_child(-1)
		button.disabled = error != Trade.DealError.OK
		button.tooltip_text = ERROR_TEXT[error] if button.disabled else "%s %s %d %s %d เหรียญ" % ["ขาย" if deal.is_sale else "ซื้อ", Goods.NAMES[deal.kind], Trade.LOT, "ได้" if deal.is_sale else "จ่าย", deal.price]
		var left: Label = _rows.get_child(i).get_child(0).get_child(-2)
		left.text = "×%d" % deal.lots
		left.tooltip_text = "ทำได้อีก %d ครั้ง" % deal.lots
