class_name ProcurementPanel
extends PanelContainer
## หน้าต่างรับซื้อทรัพยากร (T164): ของที่ชาวบ้านขนมากองที่ศาลากลาง ใครขนมาเท่าไร ราคาตอนนี้ และปุ่มจ่ายเงิน
## อ่านและสั่งผ่าน Procurement เท่านั้น

signal closed

const WIDE := 620.0
## รายการเตี้ยสุดเมื่อผู้เล่นกำหนดขนาดหน้าต่างเอง
const ROWS_LEAST := 64.0
const LIST_HEIGHT := 148.0
const FACE := 28.0
## เว้นจากแถบเลื่อน
const SCROLL_GAP := 8
const NUMBER := 66.0
const MONEY := 128.0
const TIER_COLORS: Array[Color] = [Kit.GOOD, Kit.WARN, Kit.BAD]
const TIER_BARS: Array[StringName] = [&"green", &"brass", &"red"]
const TITLE := "รับซื้อทรัพยากร"
const NO_MONEY := "เงินไม่พอ"


## ช่องของไม้หรือหิน
class Stall:
	extends PanelContainer
	var kind: Goods.Kind
	var store := Kit.label("", 14)
	var fill := Kit.bar(&"green", 9.0)
	var tier := Kit.label("", 13)
	var price := Kit.label("", 13, Kit.SOFT)
	var waiting := Kit.label("", 18)
	var cost := HBoxContainer.new()
	var pay: Button


	func _init(of: Goods.Kind, on_pay: Callable) -> void:
		kind = of
		theme_type_variation = &"InsetPanel"
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		column.add_theme_constant_override(&"separation", 4)
		add_child(column)
		var top := HBoxContainer.new()
		top.add_theme_constant_override(&"separation", 8)
		column.add_child(top)
		top.add_child(Kit.image(Kit.picture(Kit.GOODS[kind]), 36.0))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override(&"separation", 2)
		top.add_child(words)
		words.add_child(store)
		words.add_child(fill)
		var rate := HBoxContainer.new()
		column.add_child(rate)
		tier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rate.add_child(tier)
		rate.add_child(price)
		var sum := HBoxContainer.new()
		column.add_child(sum)
		waiting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sum.add_child(waiting)
		sum.add_child(cost)
		pay = Kit.button("", null, on_pay, 14)
		pay.custom_minimum_size.y = 32.0
		column.add_child(pay)


var _sim: Simulation
var _buying: Procurement
var _sides: Array[Stall] = []
var _is_stretched := false
var _scroll := ScrollContainer.new()
var _list := VBoxContainer.new()
var _empty := Kit.label("ยังไม่มีของรอจ่าย\nกดสร้าง แล้วลากพื้นที่ตัดไม้หรือขุดหินให้ชาวบ้านไปเก็บ", 14, Kit.SOFT)
var _total := HBoxContainer.new()
var _purse := HBoxContainer.new()
var _note := Kit.label("", 13, Kit.BAD)
var _pay: Button
var _is_due := true


func setup(sim: Simulation) -> void:
	_sim = sim
	_buying = sim.simple.works.buying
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
	for kind in Procurement.KINDS:
		var side := Stall.new(kind, _pay_one.bind(kind))
		_sides.append(side)
		pair.add_child(side)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 3)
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
	for line: Array in [["ต้องจ่ายทั้งหมด", _total], ["เงินเมือง", _purse]]:
		var row := HBoxContainer.new()
		var name := Kit.label(line[0], 14, Kit.SOFT)
		name.custom_minimum_size.x = 112.0
		row.add_child(name)
		row.add_child(line[1] as Control)
		sums.add_child(row)
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_note)
	_pay = Kit.button("จ่ายเงินรับซื้อ", Kit.picture(&"coin"), _pay_all, 18)
	_pay.custom_minimum_size = Vector2(190.0, 46.0)
	foot.add_child(_pay)
	_buying.changed.connect(func() -> void: _is_due = true)
	sim.trade.changed.connect(func() -> void: _is_due = true)
	sim.town.changed.connect(func() -> void: _is_due = true)
	visibility_changed.connect(func() -> void: _is_due = true)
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
	for side in _sides:
		_fill_side(side)
	_fill_list()
	var total := _buying.total_cost()
	var has_goods := not _buying.queue.is_empty()
	var is_short := has_goods and not _buying.treasury.can_afford(total)
	Kit.fill_money(_total, total, 16, Kit.BAD if is_short else Kit.INK, true)
	Kit.fill_money(_purse, _buying.treasury.total_copper, 16, Kit.INK, true)
	_note.text = NO_MONEY if is_short else ""
	_pay.disabled = not _buying.can_pay_all()
	_pay.tooltip_text = "จ่ายให้ทุกคนที่ขนของมา ของเข้าคลังทันที" if not is_short else "เงินไม่พอจ่ายทั้งหมด จ่ายทีละชนิดหรือจ่ายเท่าที่ไหวได้ที่ช่องข้างบน"
	reset_size()


func _fill_side(side: Stall) -> void:
	var kind := side.kind
	var stock := _sim.town.stock
	var tier := _buying.tier_of(kind)
	var row: Array = EconomyConfig.PRICE_TIERS[tier]
	side.store.text = "%s ในคลัง %d/%d (%d%%)" % [Goods.NAMES[kind], stock.amount(kind), stock.capacity_of(kind), _buying.fill_percent(kind)]
	side.fill.value = _buying.fill_percent(kind) / 100.0
	Kit.paint_bar(side.fill, TIER_BARS[tier])
	side.tier.text = "%s (%d%%)" % [row[2], row[1]]
	Kit.tint(side.tier, TIER_COLORS[tier])
	side.price.text = "หน่วยละ %s" % Currency.text(_buying.unit_price(kind))
	var waiting := _buying.pending(kind)
	side.waiting.text = "รอจ่าย %d" % waiting
	Kit.fill_money(side.cost, _buying.cost_of(kind), 15)
	side.cost.visible = waiting > 0
	var able := _buying.affordable(kind)
	var is_short := waiting > 0 and able < _buying.payable(kind)
	side.pay.disabled = able == 0
	side.pay.text = NO_MONEY if is_short and able == 0 else "จ่ายเท่าที่ไหว %d หน่วย" % able if is_short else "จ่ายเฉพาะ%s" % Goods.NAMES[kind]
	side.tooltip_text = "ราคาลดลงเมื่อของในคลังเกิน %d%% และ %d%% ของที่เก็บได้ ใช้ของหรือสร้างโกดังแล้วราคากลับขึ้น" % [EconomyConfig.PRICE_TIERS[0][0], EconomyConfig.PRICE_TIERS[1][0]]


func _fill_list() -> void:
	var shares := _buying.shares()
	_empty.visible = shares.is_empty()
	_scroll.visible = not shares.is_empty()
	for row in _list.get_children():
		_list.remove_child(row)
		row.free()
	for share in shares:
		_list.add_child(_row_of(share.who as Villager, share.amounts))
	_scroll.custom_minimum_size.y = minf(_list.get_combined_minimum_size().y, ROWS_LEAST if _is_stretched else LIST_HEIGHT)


## หน้า ชื่อ จำนวนไม้ จำนวนหิน และเงินที่จะได้
func _row_of(who: Villager, amounts: Dictionary[int, int]) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	if who:
		row.add_child(Kit.portrait(who, FACE))
	var name := Kit.label(who.name if who else "คนที่ย้ายออกไปแล้ว", 14, Kit.INK if who else Kit.SOFT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var money := 0
	for kind in Procurement.KINDS:
		var count: int = amounts.get(kind, 0)
		money += count * _buying.unit_price(kind) if who else 0
		var cell := HBoxContainer.new()
		cell.custom_minimum_size.x = NUMBER
		cell.add_theme_constant_override(&"separation", 4)
		if count > 0:
			cell.add_child(Kit.goods_icon(kind, 20.0))
			cell.add_child(Kit.label(str(count), 14))
		row.add_child(cell)
	var pay := HBoxContainer.new()
	pay.custom_minimum_size.x = MONEY
	pay.alignment = BoxContainer.ALIGNMENT_END
	Kit.fill_money(pay, money, 14)
	row.add_child(pay)
	return row


func _pay_one(kind: Goods.Kind) -> void:
	_buying.pay(kind)
	refresh()


func _pay_all() -> void:
	_buying.pay_all()
	refresh()
