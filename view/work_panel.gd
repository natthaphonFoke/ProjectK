class_name WorkPanel
extends PanelContainer
## หน้าต่างงานและเงิน: ซ้ายคือค่าจ้าง ภาษี และบัญชีเย็นล่าสุด ขวาคือใครทำงานอะไร วงว่างคือที่ที่ยังรับคน

signal person_chosen(villager: Villager)
signal closed
signal board_requested

const REFRESH_SECONDS := 0.5
const LEFT := 232.0
const RIGHT := 392.0
const FACE := 30.0
const MOST_FACES := 7
const LEVELS: Array[String] = ["น้อย", "พอดี", "มาก"]
const WAGE_HINTS: Array[String] = [
	"งานละครึ่งเหรียญ คนไม่ค่อยอยากทำงาน", "งานละไม่ถึงเหรียญ พอเลี้ยงตัว", "งานละกว่าเหรียญ คนขยันขึ้นและพอใจ แต่เมืองจ่ายหนัก"]
const TAX_HINTS: Array[String] = ["เก็บน้อย คนพอใจ", "เก็บหนึ่งในสี่ของค่าจ้าง", "เก็บเกือบครึ่ง เมืองได้มากแต่คนบ่น"]
## บรรทัดในบัญชี: ชื่อ ช่องใน Wages.book และเงินเข้าหรือออก
const LINES: Array[Array] = [
	["ค่าจ้าง", [&"wages"], -1], ["รับซื้อจากชาวบ้าน", [&"purchases"], -1], ["ภาษีจากค่าจ้าง", [&"tax"], 1], ["ภาษีบ้านหลังงาม", [&"homes"], 1],
	["ค่าเช่าที่ดิน", [&"rent"], 1], ["ขายไม้หินให้คนสร้างบ้าน", [&"materials"], 1],
	["ค่าข้าว", [&"meals"], 1], ["ของจากคลังและโรงเตี๊ยม", [&"goods", &"drinks"], 1], ["ร้านของเมือง", [&"shops"], 1]]

var _sim: Simulation
var _coins := Kit.title("", 24)
var _day := Kit.label("", 12, Kit.SOFT)
var _numbers: Array[Label] = []
var _sum := Kit.title("", 18)
var _note := Kit.label("", 12, Kit.SOFT)
var _trades := VBoxContainer.new()
var _others := VBoxContainer.new()
var _market_box := VBoxContainer.new()
var _wage: Array[Button] = []
var _tax: Array[Button] = []
## รายชื่อที่วาดอยู่ เปลี่ยนเมื่อไรจึงวาดใหม่
var _shown := 0
var _market_shown := 0
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	column.add_child(Kit.header("งานและเงิน", closed.emit, "ปิด", Kit.picture(&"coin"), Kit.LINE_AMBER))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override(&"separation", 0)
	column.add_child(sides)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = LEFT
	left.add_theme_constant_override(&"separation", 0)
	sides.add_child(left)
	_add_purse(left)
	_wage = _add_levels(left, "ค่าจ้าง", WAGE_HINTS, func(level: int) -> void: _sim.wages.set_wage(level as Wages.Level))
	_tax = _add_levels(left, "ภาษี", TAX_HINTS, func(level: int) -> void: _sim.wages.set_tax(level as Wages.Level))
	_add_ledger(left)
	var right := Kit.cell(false, false)
	sides.add_child(right)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = RIGHT
	list.add_theme_constant_override(&"separation", 3)
	right.add_child(list)
	list.add_child(Kit.button("ใบประกาศอาชีพของร้าน", Kit.glyph(&"flag"), board_requested.emit, 13))
	_trades.add_theme_constant_override(&"separation", 3)
	_others.add_theme_constant_override(&"separation", 3)
	_market_box.add_theme_constant_override(&"separation", 2)
	list.add_child(_trades)
	list.add_child(_others)
	list.add_child(Kit.divider(RIGHT - 16.0, true))
	list.add_child(Kit.label("ตลาดดีมานด์-ซัพพลาย (ราคากลาง & คลังล้น)", 12, Kit.TITLE))
	list.add_child(_market_box)
	visibility_changed.connect(_refresh)
	sim.wages.changed.connect(_refresh)
	sim.wages.paid.connect(func(_book: Dictionary) -> void: _refresh())


func _add_purse(left: Control) -> void:
	var cell := Kit.cell(true, false)
	left.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	row.add_child(Kit.image(Kit.picture(&"coin"), 34.0))
	row.add_child(_coins)
	var word := Kit.label("เหรียญของเมือง", 13, Kit.SOFT)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(word)


## ปุ่มสามระดับต่อกัน ระดับที่ใช้อยู่เป็นสีทอง
func _add_levels(left: Control, text: String, hints: Array[String], change: Callable) -> Array[Button]:
	var cell := Kit.cell(true)
	left.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 5)
	cell.add_child(row)
	var name := Kit.label(text, 14)
	name.custom_minimum_size.x = 50.0
	row.add_child(name)
	var group := ButtonGroup.new()
	var made: Array[Button] = []
	for level in LEVELS.size():
		var button := Kit.button(LEVELS[level], null, change.bind(level), 13)
		button.toggle_mode = true
		button.button_group = group
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = hints[level]
		row.add_child(button)
		made.append(button)
	return made


func _add_ledger(left: Control) -> void:
	var cell := Kit.cell(true)
	cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(cell)
	var list := VBoxContainer.new()
	list.add_theme_constant_override(&"separation", 1)
	cell.add_child(list)
	list.add_child(_day)
	for line in LINES:
		_numbers.append(_add_line(list, line[0], Kit.label("", 14)))
	list.add_child(Kit.divider(LEFT - 20.0, true))
	_add_line(list, "รวม", _sum)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(_note)


static func _add_line(list: Control, text: String, number: Label) -> Label:
	var row := HBoxContainer.new()
	list.add_child(row)
	var name := Kit.label(text, 14, Kit.SOFT)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	row.add_child(number)
	return number


func _process(delta: float) -> void:
	_until_refresh -= delta
	if visible and _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	if not is_visible_in_tree():
		return
	_until_refresh = REFRESH_SECONDS
	var wages := _sim.wages
	_coins.text = str(_sim.trade.coins)
	_wage[wages.wage].set_pressed_no_signal(true)
	_tax[wages.tax].set_pressed_no_signal(true)
	_show_ledger(wages.book)
	var posts := _sim.jobs.posts()
	var who := _sim.villagers.map(func(villager: Villager) -> Array: return [villager.id, villager.trade, villager.hero, villager.post, _is_slack(villager)])
	var job_tags: Array[String] = []
	for trade: int in Jobs.TITLES:
		if posts.has(trade):
			job_tags.append(_sim.market.job_market_label(trade as Goods.Kind))
	var now := hash([posts, who, job_tags])
	if now != _shown:
		_shown = now
		_show_people(posts)
	var m_sig := _market_signature()
	if m_sig != _market_shown:
		_market_shown = m_sig
		_show_market()
	reset_size.call_deferred()


func _show_ledger(book: Dictionary) -> void:
	_day.text = "บัญชีเย็นวันที่ %d" % book.day if book else "จ่ายค่าจ้างครั้งแรกเย็นนี้ 18:00"
	var sum := 0
	for i in LINES.size():
		var amount := 0
		for key: StringName in LINES[i][1]:
			amount += int(book.get(String(key), 0))
		amount *= LINES[i][2]
		sum += amount
		_put_amount(_numbers[i], amount)
	_put_amount(_sum, sum)
	var words := PackedStringArray()
	if book:
		words.append("ได้ค่าจ้าง %d คน" % book.workers)
		if book.unpaid > 0:
			words.append("ได้ไม่ครบ %d คน" % book.unpaid)
		if book.get("soup", 0) > 0:
			words.append("กินข้าวต้มหม้อรวม %d คน" % book.soup)
	_note.text = "  ".join(words)
	_note.visible = _note.text != ""
	Kit.tint(_note, Kit.BAD if book.get("unpaid", 0) > 0 else Kit.SOFT)


static func _put_amount(label: Label, amount: int) -> void:
	label.text = "%+d" % amount if amount != 0 else "0"
	Kit.tint(label, Kit.GOOD if amount > 0 else Kit.BAD if amount < 0 else Kit.SOFT)


## คนที่เพื่อนบ้านไม่พอใจเพราะไม่ช่วยงาน
static func _is_slack(villager: Villager) -> bool:
	return not Heroes.is_hero(villager) and (villager.shame >= 1.0)


func _show_people(posts: Dictionary[int, int]) -> void:
	for box: Container in [_trades, _others]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	for trade: int in Jobs.TITLES:
		if posts.has(trade):
			var workers := _sim.jobs.workers_of(trade)
			var m_tag := _sim.market.job_market_label(trade as Goods.Kind)
			_add_row(_trades, Kit.picture(Kit.GOODS[trade]), Jobs.TITLES[trade], workers, maxi(posts[trade] - workers.size(), 0), "%d/%d %s" % [workers.size(), posts[trade], m_tag])
	if _trades.get_child_count() == 0:
		_trades.add_child(Kit.label("ตีเขตตัดไม้ หรือวางไร่ แล้วชาวบ้านจะมาสมัครงานเอง", 13, Kit.SOFT))
	var heroes: Array[Villager] = _sim.villagers.filter(Heroes.is_hero)
	if heroes:
		_add_row(_others, Kit.glyph(&"shield"), "ฮีโร่", heroes, 0, str(heroes.size()))
	var free: Array[Villager] = _sim.villagers.filter(func(who: Villager) -> bool: return who.trade == -1 and who.post == &"" and not Heroes.is_hero(who))
	for type in Shops.SERVICES + Shops.TYPES:
		var staff := _sim.shops.staff_of(type)
		if _sim.shops.wanted(type) > 0:
			_add_row(_others, Kit.picture(StringName("card_" + type)), Shops.TITLES[type], staff, _sim.shops.wanted(type) - staff.size(), "%d/%d" % [staff.size(), _sim.shops.wanted(type)])
	if free:
		_add_row(_others, Kit.glyph(&"search"), "ยังไม่มีงานประจำ", free, 0, str(free.size()))
	var slack: Array[Villager] = _sim.villagers.filter(_is_slack)
	if slack:
		_add_row(_others, Kit.glyph(&"rest"), "ไม่ค่อยช่วยงาน", slack, 0, str(slack.size()))


func _market_signature() -> int:
	var parts: Array = []
	for k: int in Goods.Kind.values():
		var kind := k as Goods.Kind
		if _sim.town.can_get(kind) or _sim.town.stock.amount(kind) > 0:
			parts.append([k, _sim.town.stock.amount(kind), _sim.town.stock.overflow_amount(kind), roundi(_sim.market.price_multiplier(kind) * 20.0)])
	return hash(parts)


func _show_market() -> void:
	for child in _market_box.get_children():
		_market_box.remove_child(child)
		child.queue_free()
	var stock := _sim.town.stock
	var mkt := _sim.market
	for k: int in Goods.Kind.values():
		var kind := k as Goods.Kind
		if not _sim.town.can_get(kind) and stock.amount(kind) <= 0:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 5)
		_market_box.add_child(row)
		row.add_child(Kit.image(Kit.picture(Kit.GOODS[kind]), 18.0))
		var gname := Kit.label(Goods.NAMES[kind], 12)
		gname.custom_minimum_size.x = 62.0
		row.add_child(gname)
		var mult := mkt.price_multiplier(kind)
		var price_lbl := Kit.label("รับ %.2f (×%.2f)" % [mkt.buy_unit_price(kind), mult], 11, Kit.GOOD if mult >= 1.15 else (Kit.WARN if mult <= 0.78 else Kit.INK))
		price_lbl.custom_minimum_size.x = 104.0
		row.add_child(price_lbl)
		var ovf := stock.overflow_amount(kind)
		var status_text: String = "ล้น +%d!" % ovf if ovf > 0 else Market.QUADRANT_NAMES[mkt.quadrant_of(kind)]
		var status_lbl := Kit.label(status_text, 11, Kit.BAD if ovf > 0 else Kit.SOFT)
		status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(status_lbl)


## ภาพ ชื่ออาชีพ หน้าคนที่ทำ วงว่างของที่ที่เหลือ และจำนวน
func _add_row(box: Container, symbol: Texture2D, text: String, people: Array[Villager], empty: int, count: String) -> void:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = FACE + 2.0
	row.add_theme_constant_override(&"separation", 4)
	box.add_child(row)
	row.add_child(Kit.image(symbol, 26.0))
	var name := Kit.label(text, 14)
	name.custom_minimum_size.x = 100.0
	row.add_child(name)
	var faces := HBoxContainer.new()
	faces.add_theme_constant_override(&"separation", 2)
	faces.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(faces)
	for villager in people.slice(0, MOST_FACES):
		var button := Button.new()
		button.theme_type_variation = &"RoundButton"
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(FACE, FACE)
		button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		button.tooltip_text = "%s  %s\n%s" % [villager.name, Minds.TALENT_NAMES[villager.talent], _sim.minds.thought(villager)]
		button.pressed.connect(person_chosen.emit.bind(villager))
		var face := Kit.portrait(villager, FACE)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(face)
		faces.add_child(button)
	var hidden := people.size() - MOST_FACES
	for i in mini(empty, MOST_FACES - people.size()):
		faces.add_child(_empty_seat())
	if hidden > 0:
		faces.add_child(Kit.label("+%d" % hidden, 13, Kit.SOFT))
	var number := Kit.title(count, 16)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	Kit.tint(number, Kit.SOFT if empty == 0 else Kit.TITLE)
	row.add_child(number)


static func _empty_seat() -> Panel:
	var ring := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(Kit.EDGE, 0.35)
	box.border_color = Kit.EDGE
	box.set_border_width_all(2)
	box.set_corner_radius_all(roundi(FACE))
	ring.add_theme_stylebox_override(&"panel", box)
	ring.custom_minimum_size = Vector2(FACE, FACE) * 0.84
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.tooltip_text = "ยังรับคนได้"
	return ring
