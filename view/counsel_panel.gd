class_name CounselPanel
extends PanelContainer
## ใบเรื่องจากหัวหน้าหมู่บ้าน ทีละเรื่อง: จะซื้อขายอะไรกับพ่อค้า เรื่องด่วนที่ต้องสร้าง และของที่ชาวบ้านขอ
## หัวใบเป็นหน้าหัวหน้า แต่ละข้อบอกว่ามีกี่บ้านเห็นด้วยและเหตุผล

signal look_requested(cell: Vector2i)
signal move_requested(item: Dictionary)

const WIDTH := 320.0
const REFRESH_SECONDS := 0.3
const LINES: Array[Color] = [Kit.LINE_AMBER, Kit.LINE_RED, Kit.LINE_BROWN, Kit.LINE_RED, Kit.LINE_BLUE, Kit.LINE_GREEN, Kit.LINE_BROWN, Kit.LINE_BROWN, Kit.LINE_AMBER, Kit.LINE_GREEN]
const TOPICS: Array[String] = ["เรื่องค้าขาย", "เรื่องด่วน", "ชาวบ้านขอมา", "เรื่องต่อสู้", "คาราวานค้าขาย", "ชาวบ้านขออาชีพ", "ชาวบ้านขอทาง", "ชาวบ้านขอปูทาง", "คลังใกล้เต็ม", "ดูแลคนในหมู่บ้าน"]
## ภาพของทางแต่ละแบบ ใช้ใบเดียวกับสมุดก่อสร้าง
const WAY_CARDS: Dictionary[Streets.Way, int] = {Streets.Way.PATH: 0, Streets.Way.LOGS: 0, Streets.Way.PLANKS: 6, Streets.Way.STEPS: 7, Streets.Way.COBBLE: 3}
## หน้าคนขอที่โชว์ได้กี่คน
const MOST_FACES := 4

var _sim: Simulation
var _face := Kit.portrait(null, 40.0)
var _head: PanelContainer
var _head_slot := VBoxContainer.new()
var _time := Kit.bar(&"brass", 5.0)
var _body := VBoxContainer.new()
var _until_refresh := 0.0
var _shown: Dictionary = {}
var _price: HBoxContainer
var _yes: Button


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	size_flags_horizontal = Control.SIZE_SHRINK_END
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_head_slot.add_theme_constant_override(&"separation", 0)
	column.add_child(_head_slot)
	column.add_child(_time)
	_body.add_theme_constant_override(&"separation", 0)
	column.add_child(_body)
	sim.counsel.changed.connect(_fill)
	sim.elder.chosen.connect(func(_who: Villager) -> void: _fill())
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	_refresh()


## บอกผลในแถบข้อความ ว่างคือไม่ต้องบอก
static func result_text(card: Dictionary, choice: Counsel.Choice, by_self: bool) -> String:
	var who := "%s " % card.who_name if card.has("who_name") else "หัวหน้าหมู่บ้าน"
	match card.kind as Counsel.Kind:
		Counsel.Kind.TRADE:
			if choice != Counsel.Choice.YES:
				return ""
			var parts := PackedStringArray()
			for line: Dictionary in card.lines:
				parts.append("%s%s %d" % ["ขาย" if line.is_sale else "ซื้อ", Goods.NAMES[line.kind], line.lots * Trade.LOT])
			if card.order != -1:
				parts.append("ฝากหา%s" % Goods.NAMES[card.order])
			var profit := Counsel.profit_of(card)
			return "%sจัดการกับพ่อค้าแล้ว: %s%s" % [who, " ".join(parts), " เหรียญ %+d" % profit if profit else ""] if parts else ""
		Counsel.Kind.URGENT:
			var place: String = BuildingTypes.NAMES[card.target]
			if card.get("has_no_room", false):
				return "ยังไม่มีที่ว่างติดถนนให้สร้าง%s วางเองได้จากเมนูสร้าง" % place
			if choice == Counsel.Choice.SELF:
				return "ของยังไม่พอสร้าง%s ชาวบ้านกำลังหามาให้ครบ" % place
			return "%sสั่งสร้าง%sทันที ทุกคนมาช่วยหลังนี้ก่อน" % [who if by_self else "", place] if choice == Counsel.Choice.YES else ""
		Counsel.Kind.JOB:
			var place: String = BuildingTypes.NAMES[card.target]
			if card.get("has_no_room", false):
				return "ยังไม่มีที่ว่างให้สร้าง%s วางเองได้จากเมนูสร้าง" % place
			if choice == Counsel.Choice.SELF:
				return "ของยังไม่พอสร้าง%s ชาวบ้านกำลังหามาให้ครบ" % place
			return "%sเริ่มสร้าง%sแล้ว คนที่ขอมาจะได้ทำงานที่ถนัด" % [who if by_self else "", place] if choice == Counsel.Choice.YES else ""
		Counsel.Kind.CARE:
			if card.get("has_no_room", false):
				return "ยังไม่มีที่ว่างให้สร้าง%s วางเองได้จากเมนูสร้าง" % BuildingTypes.NAMES[card.target]
			if choice == Counsel.Choice.SELF:
				return "ของยังไม่พอสร้าง%s ชาวบ้านกำลังหามาให้ครบ" % BuildingTypes.NAMES[card.target]
			return "%sเริ่มสร้าง%sแล้ว" % [who if by_self else "", BuildingTypes.NAMES[card.target]] if choice == Counsel.Choice.YES else ""
		Counsel.Kind.STORE:
			if card.get("has_no_room", false):
				return "ยังไม่มีที่ว่างให้สร้างคลัง วางเองได้จากเมนูสร้าง"
			if choice == Counsel.Choice.SELF:
				return "ของยังไม่พอสร้างคลัง ชาวบ้านกำลังหามาให้ครบ"
			return "%sเริ่มสร้างคลังแล้ว" % (who if by_self else "") if choice == Counsel.Choice.YES else ""
		Counsel.Kind.ROAD, Counsel.Kind.PAVE:
			if card.get("has_no_room", false):
				return "มีของมาขวางแนวทางแล้ว ลากทางเองได้จากเมนูสร้าง"
			if choice == Counsel.Choice.SELF:
				return "ไม้ยังไม่พอทำทาง ชาวบ้านกำลังหามาให้ครบ"
			if choice != Counsel.Choice.YES:
				return ""
			return "ชาวบ้านไปโค่นต้นไม้ที่ขวางก่อน แล้วจะปู%s" % Streets.WAY_NAMES[card.way] if card.trees > 0 else "ปู%sเสร็จแล้ว" % Streets.WAY_NAMES[card.way]
		Counsel.Kind.FIGHT:
			return "ติดประกาศล่า%sแล้ว ชนะแล้วได้ทั้งเงินและของ" % Foe.NAMES[card.foe] if choice == Counsel.Choice.YES else "ไม่ออกไปล่า ทุกคนระวังตัวรอรับมืออยู่ในหมู่บ้าน"
		Counsel.Kind.CARAVAN:
			return "ติดประกาศหาคนไป%sแล้ว" % Region.NAMES[card.target] if choice == Counsel.Choice.YES else ""
	if choice != Counsel.Choice.YES:
		return ""
	if card.goods == -1:
		return "ขึ้นค่าจ้างให้ชาวบ้านแล้ว"
	return "สั่งทำ%sเพิ่มแล้ว" % Goods.NAMES[card.goods] if card.is_made else "ฝากพ่อค้าคนต่อไปหา%sมาขาย" % Goods.NAMES[card.goods]


func _fill() -> void:
	var card := _sim.counsel.top()
	visible = not card.is_empty()
	_shown = card
	for box: Control in [_head_slot, _body]:
		for child in box.get_children():
			box.remove_child(child)
			child.queue_free()
	if not visible:
		return
	_price = null
	_yes = null
	var who := _sim.elder.head()
	var face := Kit.portrait(who, 40.0)
	_head = Kit.header("", Callable(), "", null, LINES[card.kind])
	var top := _head.get_child(0)
	var title: Label = _head.find_child("Title", true, false)
	title.text = who.name if who else "ชาวบ้าน"
	title.tooltip_text = "หัวหน้าหมู่บ้าน"
	top.add_child(Kit.face_crest(face, 48.0))
	top.move_child(top.get_child(-1), 0)
	var tag := Kit.label("%s\n%s" % ["หัวหน้าหมู่บ้าน" if who else "ช่วยกันคิด", TOPICS[card.kind]], 12, Color.WHITE)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(tag)
	_head_slot.add_child(_head)
	match card.kind as Counsel.Kind:
		Counsel.Kind.TRADE:
			_fill_trade(card)
		Counsel.Kind.URGENT:
			_fill_urgent(card)
		Counsel.Kind.WISH:
			_fill_wish(card)
		Counsel.Kind.FIGHT:
			_fill_fight(card)
		Counsel.Kind.CARAVAN:
			_fill_caravan(card)
		Counsel.Kind.JOB:
			_fill_job(card)
		Counsel.Kind.STORE:
			_fill_store(card)
		Counsel.Kind.CARE:
			_fill_care(card)
		Counsel.Kind.ROAD, Counsel.Kind.PAVE:
			_fill_road(card)
	_time.max_value = maxf(_time_left(), 1.0)
	_refresh()
	reset_size.call_deferred()


func _time_left() -> float:
	return _sim.trade.time_left if _shown.kind == Counsel.Kind.TRADE else float(_shown.get("time_left", 0.0))


func _refresh() -> void:
	_time.value = _time_left()
	if _shown.get("kind", -1) in [Counsel.Kind.URGENT, Counsel.Kind.JOB, Counsel.Kind.STORE, Counsel.Kind.CARE]:
		if _price:
			Kit.fill_price(_price, _sim.counsel.price_of(_shown), 15, 0, _sim.town.stock)
		if _yes:
			_yes.text = "สร้างเลย" if _sim.counsel.can_do(_shown) else "หาของแล้วสร้าง"


func _say(text: String, size := 14, color := Kit.INK) -> Label:
	var cell := Kit.cell(false, _body.get_child_count() > 0)
	_body.add_child(cell)
	var words := Kit.label(text, size, color)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.x = WIDTH - 24.0
	cell.add_child(words)
	return words


func _fill_trade(card: Dictionary) -> void:
	var lines: Array = card.lines
	_say("คุยกับพ่อค้าจาก%sแล้ว %s" % [Region.NAMES[card.place], "ชาวบ้านส่วนใหญ่อยากให้ทำตามนี้" if lines or card.order != -1 else "รอบนี้ชาวบ้านไม่เห็นว่าต้องซื้อขายอะไร"])
	for line: Dictionary in lines:
		var cell := Kit.cell(false)
		_body.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 5)
		cell.add_child(row)
		row.add_child(Kit.goods_icon(line.kind, 32.0))
		var words := VBoxContainer.new()
		words.add_theme_constant_override(&"separation", -3)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		var what := Kit.title("%s%s %d" % ["ขาย" if line.is_sale else "ซื้อ", Goods.NAMES[line.kind], line.lots * Trade.LOT], 15)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words.add_child(what)
		words.add_child(Kit.label("%s เห็นด้วย %d จาก %d หลัง" % [line.reason, line.votes, card.homes], 12, Kit.SOFT))
		var coins := Kit.title("%+d" % (line.lots * line.price * (1 if line.is_sale else -1)), 16)
		Kit.tint(coins, Kit.GOOD if line.is_sale else Kit.WARN)
		row.add_child(coins)
		row.add_child(Kit.image(Kit.picture(&"coin"), 22.0))
	if card.order != -1:
		_say("พ่อค้าคนนี้ไม่มี%s ขอฝากคนต่อไปหามาขาย" % Goods.NAMES[card.order], 13, Kit.SOFT)
	var is_useful: bool = lines or card.order != -1
	_add_buttons([["ตามนี้เลย", Counsel.Choice.YES], ["เลือกเอง", Counsel.Choice.SELF], ["ไม่เอา", Counsel.Choice.NO]] if is_useful
		else [["เลือกเอง", Counsel.Choice.SELF], ["ให้พ่อค้ากลับ", Counsel.Choice.NO]])
	var cell := Kit.cell(false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	cell.add_child(row)
	var trust := CheckButton.new()
	trust.text = "ให้หัวหน้าซื้อขายเองทุกครั้ง"
	trust.add_theme_font_size_override(&"font_size", 12)
	trust.focus_mode = Control.FOCUS_NONE
	trust.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trust.button_pressed = _sim.counsel.is_trusted
	trust.tooltip_text = "ปิดได้ที่หน้าซื้อขายตอนพ่อค้ามา"
	trust.toggled.connect(func(on: bool) -> void: _sim.counsel.is_trusted = on)
	row.add_child(trust)
	var most := Kit.button("", null, Callable(), 12)
	most.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tell := func() -> void: most.text = "ซื้อไม่เกิน %d" % _sim.counsel.limit
	tell.call()
	most.tooltip_text = "เหรียญที่หัวหน้าใช้ซื้อเองได้ต่อเที่ยว กดเพื่อเปลี่ยน"
	most.pressed.connect(func() -> void:
		_sim.counsel.limit = Counsel.LIMITS[(Counsel.LIMITS.find(_sim.counsel.limit) + 1) % Counsel.LIMITS.size()]
		tell.call())
	row.add_child(most)


func _fill_urgent(card: Dictionary) -> void:
	_say("%s %s" % [card.what, card.why])
	if _sim.medicine.enabled and card.target in [BuildingTypes.INFIRMARY, BuildingTypes.HERBALIST]:
		_body.add_child(CareSteps.new(_sim.town, card.target))
	var cell := Kit.cell(false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	var name := Kit.title("ขอสร้าง%s" % BuildingTypes.NAMES[card.target], 16)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	_price = HBoxContainer.new()
	_price.add_theme_constant_override(&"separation", 2)
	row.add_child(_price)
	var buttons := _add_buttons([["สร้างเลย", Counsel.Choice.YES], ["ยังก่อน", Counsel.Choice.NO]])
	_yes = buttons.get_child(0)
	_yes.tooltip_text = "คนมาช่วยหลังนี้ก่อนงานอื่น ไม่ตอบภายในเวลา หัวหน้าสั่งให้เอง"
	if card.cell != Town.NOWHERE:
		var look := Kit.button("ดูจุด", null, look_requested.emit.bind(card.cell), 13)
		buttons.add_child(look)
		buttons.move_child(look, 1)
	else:
		_say("หาที่ติดถนนให้ไม่ได้ ช่วยเลือกที่ให้หน่อย")
	var move := Kit.button("ย้ายที่" if card.cell != Town.NOWHERE else "เลือกที่", null, move_requested.emit.bind(card), 13)
	buttons.add_child(move)
	buttons.move_child(move, buttons.get_child_count() - 2)


func _fill_wish(card: Dictionary) -> void:
	var share := "%d จาก %d หลัง" % [card.votes, card.homes]
	if card.goods == -1:
		_say("ถามมาแล้ว %s มีเงินติดตัวแทบไม่พอซื้อข้าว ตอนนี้เงินเมืองพอ ขอขึ้นค่าจ้างได้ไหม" % share)
		_add_buttons([["ขึ้นค่าจ้าง", Counsel.Choice.YES], ["ไว้ก่อน", Counsel.Choice.NO]])
		return
	var cell := Kit.cell(false, false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	row.add_child(Kit.goods_icon(card.goods, 40.0))
	var name: String = Goods.NAMES[card.goods]
	var words := Kit.label("ถามมาแล้ว %s อยากได้%s ตอนนี้%s %s" % [share, name, "ไม่มีเลย" if _sim.town.stock.amount(card.goods) == 0 else "เหลือ %d" % _sim.town.stock.amount(card.goods),
		"เมืองเราทำเองได้ แค่สั่งให้ทำเพิ่ม" if card.is_made else "เมืองเรายังทำเองไม่ได้ ต้องฝากพ่อค้าหามา"], 14)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_add_buttons([["สั่งทำเพิ่ม" if card.is_made else "ฝากพ่อค้า", Counsel.Choice.YES], ["ไว้ก่อน", Counsel.Choice.NO]])


func _fill_fight(card: Dictionary) -> void:
	var pack := _sim.packs.find(card.target)
	if pack == null:
		return
	var cell := Kit.cell(false, false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	cell.add_child(row)
	var face := Kit.portrait(null, 62.0)
	face.texture = Portraits.of_foe(pack.kind)
	row.add_child(face)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", 1)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var name := Kit.title(Foe.many(pack.kind, pack.count), 17)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(name)
	words.add_child(Kit.label("พักอยู่นอกหมู่บ้าน %sจะบุก" % TeamPanel.time_left(_sim), 12, Kit.WARN))
	var prize := HBoxContainer.new()
	prize.add_theme_constant_override(&"separation", 3)
	words.add_child(prize)
	prize.add_child(Kit.label("ล่าได้", 12, Kit.SOFT))
	prize.add_child(Kit.price(Packs.loot_of(pack.kind, pack.count), 14, Packs.coins_of(pack.kind, pack.count)))
	var level := Expeditions.odds_level(card.odds)
	var advice: String = "ออกไปจัดการก่อนดีกว่า รับ %d คน จ่ายคนละ %d" % [card.want, card.pay] if card.odds >= Postings.GOOD_ODDS \
		else "คนที่น่าจะไปยังสู้ยาก รอตั้งรับในหมู่บ้านดีกว่า"
	_say(advice)
	var odds := _say("โอกาสชนะ: %s" % Expeditions.ODDS_NAMES[level], 13, TeamPanel.ODDS_COLORS[level].darkened(0.28))
	odds.tooltip_text = "คิดจากคนที่น่าจะมาลงชื่อ %d คน" % card.likely
	var buttons := _add_buttons([["ติดประกาศล่า", Counsel.Choice.YES], ["เฝ้าระวัง", Counsel.Choice.NO]])
	var look := Kit.button("ดูจุด", null, look_requested.emit.bind(card.cell), 13)
	buttons.add_child(look)
	buttons.move_child(look, 1)


func _fill_caravan(card: Dictionary) -> void:
	_say("ของในคลังเหลือใช้ ขนไปขาย%sได้ราคา" % Region.NAMES[card.target])
	for part: Array in [["ขนไป", card.cargo, card.worth], ["เอากลับ", {card.buy: 0} if card.buy != -1 else {}, 0]]:
		if part[1].is_empty():
			continue
		var cell := Kit.cell(false)
		_body.add_child(cell)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 6)
		cell.add_child(row)
		var name := Kit.label(part[0], 14, Kit.SOFT)
		name.custom_minimum_size.x = 52.0
		row.add_child(name)
		for goods: int in part[1]:
			row.add_child(Kit.goods_icon(goods, 28.0))
			row.add_child(Kit.title(str(part[1][goods]) if part[1][goods] else Goods.NAMES[goods], 15))
		if part[2] > 0:
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(gap)
			var coins := Kit.title("%+d" % part[2], 16)
			Kit.tint(coins, Kit.GOOD)
			row.add_child(coins)
			row.add_child(Kit.image(Kit.picture(&"coin"), 22.0))
	_say("ใช้คน %d คน จ่ายคนละ %d น่าจะมีคนสนใจ %d คน" % [card.want, card.pay, card.likely], 13, Kit.SOFT)
	_add_buttons([["ติดประกาศหาคน", Counsel.Choice.YES], ["ไว้ก่อน", Counsel.Choice.NO]])


## หน้าและชื่อคนที่มาขอ คนพูดอยู่หน้าสุด
func _show_people(ids: Array) -> void:
	var cell := Kit.cell(false, _body.get_child_count() > 0)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	for id: int in ids.slice(0, MOST_FACES):
		var who := _sim.battle.villager(id)
		if who == null:
			continue
		var box := VBoxContainer.new()
		box.add_theme_constant_override(&"separation", 0)
		box.add_child(Kit.portrait(who, 44.0))
		var name := Kit.label(who.name, 12)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name)
		box.tooltip_text = "ถนัดใช้%s ระดับ %d" % [Skills.NAMES[who.gift], who.skill_level(who.gift)] if who.gift != -1 else who.name
		row.add_child(box)
	if ids.size() > MOST_FACES:
		var more := Kit.label("+%d" % (ids.size() - MOST_FACES), 15, Kit.SOFT)
		more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(more)


func _fill_job(card: Dictionary) -> void:
	var place: String = BuildingTypes.NAMES[card.target]
	_show_people(card.people)
	var many: int = card.people.size()
	_say("%sถนัดใช้%s อยากเป็น%s%s" % ["%d คนนี้" % many if many > 1 else "คนนี้", Skills.NAMES[card.skill], Petitions.WORK_NAMES[card.target],
		" แต่เมืองเรายังไม่มี%s" % place if card.have == 0 else " แต่%sที่มีอยู่คนเต็มแล้ว" % place])
	_add_plan("สร้าง%s" % place)
	_add_place_buttons(card)


func _fill_store(card: Dictionary) -> void:
	var stock := _sim.town.stock
	_say("%sมี %d จากที่เก็บได้ %d ถ้าล้นจะขายได้ถูกลงและคนจะหยุดหา" % [Goods.NAMES[card.goods], stock.amount(card.goods), stock.capacity])
	_say("คลังใหม่เก็บได้เพิ่มชนิดละ %d" % card.more, 13, Kit.SOFT)
	_add_plan("สร้างคลัง")
	_add_place_buttons(card)


## สายยา: ขั้นไหนทำแล้ว ขั้นไหนกำลังขอ
func _fill_care(card: Dictionary) -> void:
	_say(card.what)
	_say(card.why, 13, Kit.SOFT)
	if card.target != BuildingTypes.TRAINING_YARD:
		_body.add_child(CareSteps.new(_sim.town, card.target))
	_add_plan("สร้าง%s" % BuildingTypes.NAMES[card.target])
	_add_place_buttons(card)


## สร้างตรงที่หาไว้ให้ ดู หรือย้ายที่ ไม่มีที่ก็ให้เลือกเอง
func _add_place_buttons(card: Dictionary) -> void:
	if card.cell == Town.NOWHERE:
		_say("หาที่ติดถนนให้ไม่ได้ ช่วยเลือกที่ให้หน่อย", 13, Kit.SOFT)
		var picks := _add_buttons([["ไว้ก่อน", Counsel.Choice.NO]])
		var pick := Kit.button("เลือกที่", null, move_requested.emit.bind(card), 13)
		pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picks.add_child(pick)
		picks.move_child(pick, 0)
		return
	var buttons := _add_buttons([["สร้างเลย", Counsel.Choice.YES], ["ไว้ก่อน", Counsel.Choice.NO]])
	_yes = buttons.get_child(0)
	var look := Kit.button("ดูจุด", null, look_requested.emit.bind(card.cell), 13)
	buttons.add_child(look)
	buttons.move_child(look, 1)
	var move := Kit.button("ย้ายที่", null, move_requested.emit.bind(card), 13)
	buttons.add_child(move)
	buttons.move_child(move, 2)


## ชื่อสิ่งที่จะสร้างกับราคา
func _add_plan(text: String) -> void:
	var cell := Kit.cell(false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	var name := Kit.title(text, 16)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	_price = HBoxContainer.new()
	_price.add_theme_constant_override(&"separation", 2)
	row.add_child(_price)


func _fill_road(card: Dictionary) -> void:
	_show_people(card.people)
	var way: String = Streets.WAY_NAMES[card.way]
	if card.kind == Counsel.Kind.PAVE:
		var many: int = card.people.size()
		_say("%sเดินเส้นนี้ไปทำงานทุกวัน พื้นเดินช้าจนเสียเวลาหาเงิน ถ้าปู%sจะถึงไวขึ้น %d%%" % ["%d คน" % many if many > 1 else "", way, card.faster])
	else:
		var place: String = BuildingTypes.NAMES[card.place]
		_say("%sยังไม่ติดถนน เดินเข้าออกและขนของลำบาก ขอ%sจากหน้า%sไปต่อกับถนนในเมือง%s" % [place, way, place, " ต้องโค่นต้นไม้ที่ขวาง %d ต้นก่อน" % card.trees if card.trees else ""])
	var cell := Kit.cell(false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	row.add_child(Kit.image(Kit.picture("card_road_%d" % WAY_CARDS[card.way]), 46.0))
	var name := Kit.title("%s %d ช่อง" % [way, card.steps], 16)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	var cost := _sim.counsel.price_of(card)
	if cost.is_empty():
		row.add_child(Kit.label("ไม่เสียของ", 13, Kit.GOOD))
	else:
		var price := HBoxContainer.new()
		Kit.fill_price(price, cost, 15, 0, _sim.town.stock)
		row.add_child(price)
	var buttons := _add_buttons([["ปูเลย", Counsel.Choice.YES], ["ไว้ก่อน", Counsel.Choice.NO]])
	var look := Kit.button("ดูแนวทาง", null, look_requested.emit.bind(card.cell), 13)
	look.tooltip_text = "แนวที่ขอขึ้นเป็นช่องสีเขียวอยู่บนพื้นแล้ว"
	buttons.add_child(look)
	buttons.move_child(look, 1)


func _add_buttons(choices: Array) -> HBoxContainer:
	var cell := Kit.cell(false)
	_body.add_child(cell)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 5)
	cell.add_child(row)
	var card := _shown
	for i in choices.size():
		var button := Kit.button(choices[i][0], null, func() -> void: _sim.counsel.answer(card, choices[i][1]), 13)
		if i == 0:
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(button)
	return row
