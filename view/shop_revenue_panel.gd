class_name ShopRevenuePanel
extends PanelContainer
## รายได้ร้านค้า (T167) ใส่ในการ์ดของร้านไหนของเมืองก็ได้: เงินเหรียญ เงินเช็ค ยอดรวม และปุ่มรับเงินเข้าเมือง
## ไม่ตั้ง shop_id คือรวมทุกร้าน

const ALL := ""
const SHOWN_SECONDS := 1.6

var shop_id := ALL
var coin := HBoxContainer.new()
var cheque := HBoxContainer.new()
var total := HBoxContainer.new()
var got := Kit.label("", 14, Kit.GOOD)
var take: Button
var _ledger: ShopLedger


func setup(ledger: ShopLedger) -> void:
	_ledger = ledger
	theme_type_variation = &"InsetPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	add_child(column)
	column.add_child(Kit.label("รายได้ร้านค้า", 14, Kit.TITLE))
	_line(column, "ยอดเงินเหรียญ", coin)
	_line(column, "ยอดเงินเช็ค", cheque)
	column.add_child(Kit.divider())
	_line(column, "รวมรายได้ทั้งหมด", total, true)
	got.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	got.modulate.a = 0.0
	column.add_child(got)
	take = Kit.button("รับเงิน", Kit.picture(&"coin"), _take)
	take.custom_minimum_size.y = 36.0
	take.tooltip_text = "เงินเหรียญและเงินเช็คเข้าเงินเมืองทั้งหมดทันที\nเช็คที่ค้างจ่ายยังต้องจ่ายเต็มยอดเหมือนเดิม"
	column.add_child(take)
	ledger.changed.connect(refresh)
	refresh()


func show_shop(id: String) -> void:
	if shop_id != id:
		shop_id = id
		got.modulate.a = 0.0
		refresh()


func _line(column: VBoxContainer, text: String, money: HBoxContainer, is_strong := false) -> void:
	var row := HBoxContainer.new()
	var name := Kit.title(text, 16) if is_strong else Kit.label(text, 14, Kit.SOFT)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	row.add_child(money)
	column.add_child(row)


func refresh() -> void:
	var by_coin := 0
	var by_cheque := 0
	for id in _ledger.shop_ids() if shop_id == ALL else [shop_id] as Array[String]:
		by_coin += _ledger.till_of(id).pending_coin_copper
		by_cheque += _ledger.till_of(id).pending_cheque_copper
	Kit.fill_money(coin, by_coin, 14)
	Kit.fill_money(cheque, by_cheque, 14)
	Kit.fill_money(total, by_coin + by_cheque, 17)
	take.disabled = by_coin + by_cheque == 0


func _take() -> void:
	var copper := _ledger.collect_all_shop_revenues() if shop_id == ALL else _ledger.collect_shop_revenue(shop_id)
	if copper == 0:
		return
	got.text = "+%s เข้าเงินเมืองแล้ว" % Currency.text(copper)
	got.modulate.a = 1.0
	if is_inside_tree():
		got.pivot_offset = got.size / 2.0
		got.scale = Vector2.ONE * 1.25
		var fade := create_tween()
		fade.tween_property(got, ^"scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		fade.tween_interval(SHOWN_SECONDS)
		fade.tween_property(got, ^"modulate:a", 0.0, 0.4)
