class_name ProcurementPanel
extends PanelContainer
## หน้าต่างรับซื้อทรัพยากร (T167): ครึ่งบนออกใบสั่งซื้อไม้และหิน ครึ่งล่างเช็คเมืองที่ค้างจ่าย
## อ่านและสั่งผ่าน BuyOrders กับ ChequeManager เท่านั้น

signal closed

const WIDE := 640.0
## รายการเตี้ยสุดเมื่อผู้เล่นกำหนดขนาดหน้าต่างเอง
const ROWS_LEAST := 64.0
const LIST_HEIGHT := 148.0
## เว้นจากแถบเลื่อน
const SCROLL_GAP := 8
const MONEY := 104.0
const BADGE := 92.0
## ปุ่มบวกลบขยับครั้งละเท่านี้ และจำนวนที่ตั้งไว้ให้ตอนแรก
const STEP := 5
const START_AMOUNT := 20
const TIER_COLORS: Array[Color] = [Kit.GOOD, Kit.WARN, Kit.BAD]
const TIER_BARS: Array[StringName] = [&"green", &"brass", &"red"]
const TITLE := "รับซื้อทรัพยากร"
const NO_MONEY := "เงินไม่พอ"


static func _tag(label: Label, color: Color) -> void:
	label.add_theme_stylebox_override(&"normal", Kit.patch(Color(color, 0.14), 7, 7.0, 1.0))
	Kit.tint(label, color)


## การ์ดสั่งซื้อของหนึ่งชนิด
class Stall:
	extends PanelContainer
	signal order_requested(id: StringName, amount: int)

	var id: StringName
	var amount := START_AMOUNT
	var store := Kit.label("", 14)
	var fill := Kit.bar(&"green", 9.0)
	var tier := Kit.label("", 13)
	var price := Kit.label("", 13, Kit.SOFT)
	var number := Kit.label("", 20)
	var cost := HBoxContainer.new()
	var less: Button
	var more: Button
	var most: Button
	var send: Button
	var _orders: BuyOrders


	func _init(of: StringName, orders: BuyOrders) -> void:
		id = of
		_orders = orders
		theme_type_variation = &"InsetPanel"
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		column.add_theme_constant_override(&"separation", 5)
		add_child(column)
		var top := HBoxContainer.new()
		top.add_theme_constant_override(&"separation", 8)
		column.add_child(top)
		top.add_child(Kit.image(Kit.picture(Kit.GOODS[ResourceRegistry.kind_of(id)]), 36.0))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override(&"separation", 2)
		top.add_child(words)
		words.add_child(store)
		words.add_child(fill)
		var rate := HBoxContainer.new()
		column.add_child(rate)
		rate.add_child(tier)
		price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		rate.add_child(price)
		var pick := HBoxContainer.new()
		pick.add_theme_constant_override(&"separation", 4)
		column.add_child(pick)
		less = Kit.round_button(&"minus", "ลดทีละ %d" % STEP, func() -> void: choose(amount - STEP), 28.0)
		more = Kit.round_button(&"plus", "เพิ่มทีละ %d" % STEP, func() -> void: choose(amount + STEP), 28.0)
		most = Kit.button("เต็ม", null, func() -> void: choose(_orders.room_to_order(id)), 13)
		most.tooltip_text = "สั่งเท่าที่เก็บได้"
		number.custom_minimum_size.x = 42.0
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for part: Control in [less, number, more, most, gap, cost]:
			pick.add_child(part)
		cost.tooltip_text = "ราคาโดยประมาณของทั้งใบ ราคาจริงคิดทีละหน่วยตอนของมาถึง"
		send = Kit.button("ออกใบสั่งซื้อ", null, func() -> void: order_requested.emit(id, amount), 15)
		send.custom_minimum_size.y = 34.0
		column.add_child(send)
		tooltip_text = "ราคาลดลงเมื่อของในคลังเกิน %d%% และ %d%% ของที่เก็บได้ ใช้ของหรือสร้างโกดังแล้วราคากลับขึ้น" % [EconomyConfig.PRICE_TIERS[0][0], EconomyConfig.PRICE_TIERS[1][0]]


	func choose(wanted: int) -> void:
		amount = clampi(wanted, 1, maxi(_orders.room_to_order(id), 1))
		refresh()


	func refresh() -> void:
		var room := _orders.room_to_order(id)
		amount = clampi(amount, 1, maxi(room, 1))
		var have := _orders.stock_of(id)
		var cap := _orders.cap_of(id)
		var level := _orders.tier_of(id)
		var row: Array = EconomyConfig.PRICE_TIERS[level]
		store.text = "%sในคลัง %d/%d" % [ResourceRegistry.name_of(id), have, cap]
		fill.value = float(have) / maxi(cap, 1)
		Kit.paint_bar(fill, TIER_BARS[level])
		tier.text = "%s %d%%" % [row[2], row[1]]
		ProcurementPanel._tag(tier, TIER_COLORS[level])
		price.text = "หน่วยละ %s" % Currency.text(_orders.unit_price(id))
		number.text = str(amount if room > 0 else 0)
		Kit.fill_money(cost, _orders.estimate(id, amount) if room > 0 else 0, 15)
		var is_struck := _orders.cheques.is_on_strike
		less.disabled = amount <= 1 or room == 0
		more.disabled = amount >= room
		most.disabled = amount >= room
		send.disabled = is_struck or room == 0
		send.text = "หยุดงานอยู่" if is_struck else "ไม่มีที่เก็บเพิ่ม" if room == 0 else "ออกใบสั่งซื้อ"


## ใบสั่งซื้อที่ยังไม่ครบ
class Ticket:
	extends PanelContainer
	var order: BuyOrder
	var words := Kit.label("", 14)
	var trouble := Kit.label("", 12, Kit.WARN)


	func _init(of: BuyOrder, on_cancel: Callable) -> void:
		order = of
		theme_type_variation = &"InsetPanel"
		add_theme_stylebox_override(&"panel", Kit.patch(Color("f2eee6"), 9, 8.0, 2.0))
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 5)
		add_child(row)
		row.add_child(Kit.image(Kit.picture(Kit.GOODS[ResourceRegistry.kind_of(order.resource_id)]), 20.0))
		row.add_child(words)
		row.add_child(trouble)
		row.add_child(Kit.round_button(&"close", "ยกเลิกส่วนที่ยังไม่ได้ส่ง", on_cancel.bind(order), 20.0))


	func refresh(crew: PlotCrew) -> void:
		var kind := ResourceRegistry.kind_of(order.resource_id)
		words.text = "ใบสั่ง%s: %d/%d" % [ResourceRegistry.name_of(order.resource_id), order.delivered_amount, order.target_amount]
		trouble.text = "หยุดงาน" if crew.orders.cheques.is_on_strike else "ยังไม่มีพื้นที่ให้ไปเก็บ" if crew.lacks_source(kind) else "คลังเต็ม" if crew.orders.wanted(kind) == 0 else ""
		trouble.visible = not trouble.text.is_empty()


## เช็คหนึ่งชุด
class ChequeRow:
	extends HBoxContainer
	var batch: ChequeBatch
	var title := Kit.label("", 15)
	var units := Kit.label("", 12, Kit.SOFT)
	var detail := Kit.label("", 12, Kit.SOFT)
	var money := HBoxContainer.new()
	var badge := Kit.label("", 13)
	var pay: Button


	func _init(of: ChequeBatch, on_pay: Callable) -> void:
		batch = of
		add_theme_constant_override(&"separation", 8)
		add_child(Kit.image(Kit.picture(Kit.GOODS[ResourceRegistry.kind_of(batch.resource_id)]), 28.0))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override(&"separation", -2)
		add_child(words)
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		var top := HBoxContainer.new()
		top.add_theme_constant_override(&"separation", 8)
		top.add_child(title)
		top.add_child(units)
		words.add_child(top)
		words.add_child(detail)
		money.custom_minimum_size.x = MONEY
		money.alignment = BoxContainer.ALIGNMENT_END
		add_child(money)
		badge.custom_minimum_size.x = BADGE
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(badge)
		pay = Kit.button("จ่ายเช็คนี้", null, on_pay.bind(batch), 14)
		pay.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_child(pay)


	func refresh(cheques: ChequeManager, purse: int) -> void:
		var is_short := purse < batch.total_issued_copper
		title.text = "เช็คค่า%s #%d" % [ResourceRegistry.name_of(batch.resource_id), batch.batch_id]
		units.text = "ส่งแล้ว %d หน่วย" % batch.units
		detail.visible = batch.redeemed_at_shops_copper > 0
		detail.text = "• จ่ายสดชาวบ้าน %s\n• เคลียร์เช็คร้านค้า %s" % [Currency.text(batch.unspent()), Currency.text(batch.redeemed_at_shops_copper)]
		Kit.fill_money(money, batch.total_issued_copper, 15, Kit.BAD if is_short else Kit.INK)
		var left := cheques.days_left(batch)
		badge.text = "เกินกำหนด!" if left < 0 else "วันสุดท้าย" if left == 0 else "เหลือ %d วัน" % left
		ProcurementPanel._tag(badge, Kit.BAD if left < 0 else Kit.WARN if left <= 1 else Kit.GOOD)
		pay.disabled = is_short
		pay.tooltip_text = NO_MONEY if is_short else "จ่ายเต็มยอด"


var _sim: Simulation
var _works: PlotWorks
var _sides: Array[Stall] = []
var _tickets := HFlowContainer.new()
var _is_stretched := false
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _mood := Kit.label("", 13, Kit.SOFT)
var _empty := Kit.label("ไม่มีเช็คค้างจ่าย", 14, Kit.SOFT)
var _total := HBoxContainer.new()
var _purse := HBoxContainer.new()
var _note := Kit.label("", 13, Kit.WARN)
var _pay: Button
var _is_due := true


func setup(sim: Simulation) -> void:
	_sim = sim
	_works = sim.simple.works
	theme_type_variation = &"WindowPanel"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDE
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	column.add_child(Kit.header(TITLE, func() -> void:
		hide()
		closed.emit(), "ปิด", Kit.picture(&"coin"), Kit.LINE_BROWN))
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override(&"separation", 8)
	column.add_child(pair)
	for id in ResourceRegistry.ids():
		var side := Stall.new(id, _works.orders)
		side.order_requested.connect(func(wanted: StringName, amount: int) -> void: _works.orders.issue(wanted, amount))
		_sides.append(side)
		pair.add_child(side)
	_tickets.add_theme_constant_override(&"h_separation", 6)
	_tickets.add_theme_constant_override(&"v_separation", 4)
	column.add_child(_tickets)
	column.add_child(Kit.divider())
	var head := HBoxContainer.new()
	column.add_child(head)
	var name := Kit.label("เช็คค้างจ่าย", 16, Kit.TITLE)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name)
	_mood.mouse_filter = Control.MOUSE_FILTER_PASS
	_mood.tooltip_text = "ความไว้ใจลดทุกวันที่มีเช็คเกินกำหนด และค่อยๆ ฟื้นเมื่อจ่ายตรงเวลา"
	head.add_child(_mood)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 5)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override(&"margin_right", SCROLL_GAP)
	_scroll.add_child(room)
	room.add_child(_list)
	_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_empty)
	column.add_child(Kit.divider())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override(&"separation", 10)
	column.add_child(foot)
	var sums := VBoxContainer.new()
	sums.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sums.add_theme_constant_override(&"separation", 2)
	foot.add_child(sums)
	for line: Array in [["เช็คค้างจ่ายทั้งหมด", _total], ["เงินเมือง", _purse]]:
		var row := HBoxContainer.new()
		var label := Kit.label(line[0], 14, Kit.SOFT)
		label.custom_minimum_size.x = 136.0
		row.add_child(label)
		row.add_child(line[1] as Control)
		sums.add_child(row)
	_pay = Kit.button("จ่ายเช็คทั้งหมด", Kit.picture(&"coin"), func() -> void: _works.cheques.pay_all(), 18)
	_pay.custom_minimum_size = Vector2(190.0, 46.0)
	foot.add_child(_pay)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_note)
	for signal_now: Signal in [_works.orders.changed, _works.cheques.changed, sim.trade.changed, sim.town.changed, sim.zones.changed, visibility_changed]:
		signal_now.connect(func() -> void: _is_due = true)
	hide()


func _process(_delta: float) -> void:
	if _is_due and visible:
		refresh()


## ผู้เล่นกำหนดขนาดเอง รายการยืดหดตามหน้าต่าง
func stretch(on: bool) -> void:
	_is_stretched = on
	refresh()


func refresh() -> void:
	_is_due = false
	var cheques := _works.cheques
	var purse := _works.treasury.total_copper
	for side in _sides:
		side.refresh()
	_match_rows(_tickets, _works.orders.active(), func(row: Control) -> Variant: return (row as Ticket).order,
		func(order: BuyOrder) -> Control: return Ticket.new(order, _works.orders.cancel))
	for ticket: Ticket in _tickets.get_children():
		ticket.refresh(_works.crew)
	_tickets.visible = _tickets.get_child_count() > 0
	_match_rows(_list, cheques.unpaid(), func(row: Control) -> Variant: return (row as ChequeRow).batch,
		func(batch: ChequeBatch) -> Control: return ChequeRow.new(batch, cheques.pay))
	for row: ChequeRow in _list.get_children():
		row.refresh(cheques, purse)
	var has_rows := _list.get_child_count() > 0
	_empty.visible = not has_rows
	_scroll.visible = has_rows
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, ROWS_LEAST if _is_stretched else LIST_HEIGHT)
	_mood.text = "ความไว้ใจของชาวบ้าน %d/100" % cheques.town_trust
	Kit.tint(_mood, Kit.BAD if cheques.is_on_strike else Kit.SOFT)
	var total := cheques.total_unpaid()
	Kit.fill_money(_total, total, 16, Kit.BAD if total > purse else Kit.INK, true)
	Kit.fill_money(_purse, purse, 16, Kit.INK, true)
	_pay.disabled = not cheques.can_pay_all()
	_pay.tooltip_text = "จ่ายเต็มยอดทุกใบ" if total <= purse else "เงินไม่พอจ่ายทุกใบ จ่ายทีละใบได้"
	var open := _works.orders.estimate_open()
	_note.text = "เงินเมืองไม่พอจ่ายเช็คที่ค้างอยู่" if total > purse else "ใบสั่งซื้อที่เปิดอยู่จะเพิ่มเช็คอีกราว %s เงินเมืองไม่พอจ่าย" % Currency.text(open) if open > 0 and total + open > purse else ""
	_note.visible = not _note.text.is_empty()
	reset_size()


## แถวเดิมใช้ต่อ ปุ่มจึงไม่หายไประหว่างที่กดอยู่
func _match_rows(box: Container, items: Array, item_of: Callable, make: Callable) -> void:
	var rows: Dictionary[Variant, Control] = {}
	for row: Control in box.get_children():
		if item_of.call(row) in items:
			rows[item_of.call(row)] = row
		else:
			box.remove_child(row)
			row.queue_free()
	for i in items.size():
		if not rows.has(items[i]):
			rows[items[i]] = make.call(items[i])
			box.add_child(rows[items[i]])
		box.move_child(rows[items[i]], i)
