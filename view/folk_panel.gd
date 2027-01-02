class_name FolkPanel
extends PanelContainer
## รายชื่อชาวบ้าน (T164): กำลังทำอะไร เงินในกระเป๋า และความเก่งกับความชอบของแต่ละงาน ที่ยังไม่รู้เป็น ?

signal closed

const WIDE := 640.0
## รายการเตี้ยสุดเมื่อผู้เล่นกำหนดขนาดหน้าต่างเอง
const ROWS_LEAST := 64.0
const LIST_HEIGHT := 400.0
const FACE := 34.0
## เว้นจากแถบเลื่อน
const SCROLL_GAP := 8
const MONEY := 126.0
const KNACK := 138.0
## สีตาม Knacks.Aptitude
const APTITUDE_COLORS: Array[Color] = [Kit.BAD, Kit.INK, Kit.GOOD, Kit.TITLE]


class Row:
	extends HBoxContainer
	var who: Villager
	var doing := Kit.label("", 12, Kit.SOFT)
	var money := HBoxContainer.new()
	var cheque := Kit.label("", 12, Kit.BLUE)
	var knacks: Array[Label] = []


	func _init(of: Villager) -> void:
		who = of
		add_theme_constant_override(&"separation", 8)
		add_child(Kit.portrait(who, FACE))
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override(&"separation", -3)
		add_child(words)
		words.add_child(Kit.label(who.name, 15))
		doing.clip_text = true
		doing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		words.add_child(doing)
		var purse := VBoxContainer.new()
		purse.custom_minimum_size.x = MONEY
		purse.alignment = BoxContainer.ALIGNMENT_CENTER
		purse.add_theme_constant_override(&"separation", -2)
		purse.add_child(money)
		purse.add_child(cheque)
		cheque.tooltip_text = "เช็คเมืองที่ยังไม่ได้ใช้ ใช้ที่ร้านของเมืองได้ และเป็นเงินสดเมื่อเมืองจ่ายเช็ค"
		cheque.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(purse)
		for work in Knacks.ROLLED:
			var label := Kit.label("", 14)
			label.custom_minimum_size.x = KNACK
			label.mouse_filter = Control.MOUSE_FILTER_PASS
			label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			knacks.append(label)
			add_child(label)


	func refresh(crew: PlotCrew) -> void:
		doing.text = crew.doing(who)
		Kit.fill_money(money, who.wallet_copper, 14)
		var held := crew.orders.cheques.get_total_cheque_copper(who.id)
		cheque.text = "เช็ค %s" % Currency.text(held)
		cheque.visible = held > 0
		for i in knacks.size():
			var work := Knacks.ROLLED[i]
			var is_known := Knacks.is_known(who, work)
			var trips := "ส่งของ %d/%d เที่ยว" % [Knacks.trips_of(who, work), EconomyConfig.DISCOVERY_TRIPS_REQUIRED]
			knacks[i].text = Knacks.text(who, work) if is_known else "?   %s" % trips if Knacks.trips_of(who, work) > 0 else "?"
			Kit.tint(knacks[i], APTITUDE_COLORS[Knacks.aptitude_of(who, work)] if is_known else Kit.SOFT)
			knacks[i].tooltip_text = "ทำงาน%sเร็ว %d%% ของคนทั่วไป\nความชอบยังไม่มีผลกับความเร็ว" % [Knacks.NAMES[work], roundi(Knacks.speed_of(who, work) * 100.0)] if is_known else "ยังไม่รู้ว่าถนัดไหม %s แล้วจะรู้" % trips


var _sim: Simulation
var _list := VBoxContainer.new()
var _is_stretched := false
var _scroll := ScrollContainer.new()
var _listed: Array[Villager] = []


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDE
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	column.add_child(Kit.header("ชาวบ้าน", func() -> void:
		hide()
		closed.emit(), "ปิด", Kit.picture(&"people"), Kit.LINE_BLUE))
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override(&"separation", 8)
	column.add_child(heads)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heads.add_child(gap)
	for head: Array in [["กระเป๋าเงิน", MONEY]] + Knacks.ROLLED.map(func(work: Knacks.Work) -> Array: return [Knacks.NAMES[work], KNACK]):
		var label := Kit.label(head[0], 13, Kit.SOFT)
		label.custom_minimum_size.x = head[1]
		heads.add_child(label)
	# ที่ของแถบเลื่อน หัวตารางจึงตรงกับแถว
	var bar := Control.new()
	bar.custom_minimum_size.x = _scroll.get_v_scroll_bar().get_combined_minimum_size().x
	heads.add_child(bar)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(_scroll)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override(&"separation", 4)
	var room := MarginContainer.new()
	room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	room.add_theme_constant_override(&"margin_right", SCROLL_GAP)
	_scroll.add_child(room)
	room.add_child(_list)
	hide()


func _process(_delta: float) -> void:
	if visible:
		refresh()


## ผู้เล่นกำหนดขนาดเอง รายการยืดหดตามหน้าต่าง
func stretch(on: bool) -> void:
	_is_stretched = on
	refresh()


func refresh() -> void:
	if _listed != _sim.villagers:
		_listed = _sim.villagers.duplicate()
		for row in _list.get_children():
			_list.remove_child(row)
			row.free()
		for who in _listed:
			_list.add_child(Row.new(who))
	for row: Row in _list.get_children():
		row.refresh(_sim.simple.works.crew)
	var high := minf(_list.get_combined_minimum_size().y, ROWS_LEAST if _is_stretched else LIST_HEIGHT)
	if _scroll.custom_minimum_size.y != high:
		_scroll.custom_minimum_size.y = high
		reset_size()
