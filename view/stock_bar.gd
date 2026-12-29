class_name StockBar
extends VBoxContainer
## แถบบนกลาง: ภาพของแต่ละอย่างกับจำนวน คน เหรียญ และของในคลัง ของที่เต็มแล้วตัวเลขเป็นสีส้ม
## แถวบนคือของจากธรรมชาติ แถวล่างที่เล็กกว่าคือของจากโรงงาน มีเมื่อเมืองทำได้แล้ว

signal money_pressed

const BLOCKER_TEXT: Dictionary[int, String] = {
	Migration.Blocker.NONE: "",
	Migration.Blocker.NO_HOUSING: "สร้างบ้านเพิ่มเพื่อให้มีคนย้ายเข้ามา",
	Migration.Blocker.NO_FOOD: "อาหารน้อย จึงยังไม่มีใครย้ายเข้ามา",
	Migration.Blocker.CROWDED: "คนเต็มยุคนี้แล้ว ทำเป้าหมายมุมขวาให้ครบเพื่อเติบโตต่อ",
}
const BLOCKER_PICTURES: Dictionary[int, StringName] = {
	Migration.Blocker.NO_HOUSING: &"tile_homes", Migration.Blocker.NO_FOOD: &"bread", Migration.Blocker.CROWDED: &"card_castle"}
const ICON := 27.0
const SMALL_ICON := 21.0

var _sim: Simulation
var _population: Label
var _coins: Label
## สิ่งที่ทำให้ยังไม่มีคนย้ายเข้ามา ภาพเล็กข้างจำนวนคน
var _blocker := Kit.image(null, 18.0)
var _people_cell: Control
var _cells: Dictionary[int, HBoxContainer] = {}
var _labels: Dictionary[int, Label] = {}
## ของที่ต้องมีโรงงานก่อน แสดงเมื่อมีโรงงานหรือมีของแล้ว
var _used: Dictionary[int, bool] = {}
var _made: PanelContainer


func setup(sim: Simulation) -> void:
	_sim = sim
	sim.town.changed.connect(_find_used)
	_find_used()
	add_theme_constant_override(&"separation", 5)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := _add_row(42.0, 8)
	_population = _add_cell(row, Kit.picture(&"people"), "")
	_people_cell = _population.get_parent()
	_people_cell.add_child(_blocker)
	_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins = _add_cell(row, Kit.picture(&"coin"), "เหรียญ\nได้จากการขายของ ภาษี และคำขอของเพื่อนบ้าน จ่ายเป็นค่าจ้างทุกเย็น\nกดเพื่อดูงานและเงิน")
	var purse: Control = _coins.get_parent()
	purse.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	purse.gui_input.connect(func(event: InputEvent) -> void:
		var button := event as InputEventMouseButton
		if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			money_pressed.emit()
			purse.accept_event())
	var line := ColorRect.new()
	line.color = Color(Kit.SOFT, 0.35)
	line.custom_minimum_size = Vector2(1.5, 22.0)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	var made := _add_row(32.0, 7)
	_made = made.get_parent()
	for kind: int in Goods.Kind.values():
		var is_raw := kind <= Goods.Kind.MEAT
		_labels[kind] = _add_cell(row if is_raw else made, Kit.picture(Kit.GOODS[kind]), Goods.NAMES[kind], ICON if is_raw else SMALL_ICON)
		_cells[kind] = _labels[kind].get_parent()


func _add_row(high: float, gap: int) -> HBoxContainer:
	var pill := PanelContainer.new()
	pill.theme_type_variation = &"BarPanel"
	pill.custom_minimum_size.y = high
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(pill)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", gap)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pill.add_child(row)
	return row


static func _add_cell(row: Control, picture: Texture2D, tip: String, size := ICON) -> Label:
	var cell := HBoxContainer.new()
	cell.add_theme_constant_override(&"separation", 2)
	cell.tooltip_text = tip
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(cell)
	var icon := Kit.image(picture, size)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cell.add_child(icon)
	var number := Kit.label("", 14 if size == ICON else 13)
	cell.add_child(number)
	return number


func _find_used() -> void:
	for kind: int in Goods.Kind.values():
		_used[kind] = _sim.town.can_get(kind)


func _process(_delta: float) -> void:
	var population := _sim.residents().size()
	var housing := _sim.migration.housing()
	_put(_population, "%d/%d" % [population, housing])
	Kit.tint(_population, Kit.WARN if population >= housing else Kit.INK)
	var blocker := _sim.migration.blocker(population)
	var hint := BLOCKER_TEXT[blocker]
	if blocker == Migration.Blocker.CROWDED and _sim.town.era == Eras.LAST:
		hint = "นครเต็มแล้ว อยู่ด้วยกัน %d คน" % population
	_blocker.visible = blocker != Migration.Blocker.NONE
	if _blocker.visible:
		_blocker.texture = Kit.picture(BLOCKER_PICTURES[blocker])
		# เต้นเบาๆ ให้สังเกตว่ามีเรื่องต้องทำ
		_blocker.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 420.0)
	_people_cell.tooltip_text = "คนในเมือง %d คน มีที่อยู่ %d คน%s" % [population, housing, "\n" + hint if hint else ""]
	_put(_coins, str(_sim.trade.coins))
	var stock := _sim.town.stock
	var mkt := _sim.market
	var has_made := false
	for kind in _labels:
		_cells[kind].visible = _used[kind] or stock.amount(kind) > 0
		has_made = has_made or (kind > Goods.Kind.MEAT and _cells[kind].visible)
		var amt := stock.amount(kind)
		var ovf := stock.overflow_amount(kind)
		_put(_labels[kind], "%d+%d" % [stock.capacity, ovf] if ovf > 0 else str(amt))
		var is_full := stock.free_space(kind) == 0
		var is_burst := stock.overflow_free_space(kind) == 0
		Kit.tint(_labels[kind], Kit.BAD if is_burst else (Kit.WARN if is_full else Kit.INK))
		var tip := "%s %d/%d" % [Goods.NAMES[kind], amt, stock.capacity]
		if ovf > 0:
			tip += " (ล้นคลัง +%d / รับได้สูงสุด %d)" % [ovf, stock.overflow_cap()]
		if mkt != null:
			var qname: String = Market.QUADRANT_NAMES[mkt.quadrant_of(kind)]
			tip += "\nตลาด: รับซื้อ %.2f เหรียญ/ชิ้น (×%.2f) — %s" % [mkt.buy_unit_price(kind), mkt.price_multiplier(kind), qname]
		if is_burst:
			tip += "\nล้นเต็มเพดานแล้ว! สร้างคลังเพิ่มหรือขายออกเพื่อรับต่อ"
		elif is_full:
			tip += "\nเต็มความจุแล้ว ของส่วนเกินจะกองล้นหน้าคลังและราคารับซื้อลดลง"
		_cells[kind].tooltip_text = tip
	_made.visible = has_made
	reset_size()


static func _put(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text
