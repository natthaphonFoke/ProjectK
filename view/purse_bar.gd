class_name PurseBar
extends PanelContainer
## แถบบนกลางของ SimpleTown (T153, T164): คน ไม้ หิน และเงินสามระดับ และวันที่ หน้าตาเดียวกับ StockBar ของเกมเต็ม กดคนดูรายชื่อ กดของหรือเงินเปิดหน้ารับซื้อ
## ตอนเลือกแปลงที่จะวาง บอกว่าต้องใช้เท่าไร ที่ไม่พอเป็นสีแดง

signal people_pressed
signal goods_pressed

const TOP := 10.0
const GOODS: Array[Goods.Kind] = [Goods.Kind.WOOD, Goods.Kind.STONE]

var _sim: Simulation
var _build: BuildController
var _people := StockBar.Cell.new(Kit.picture(&"people"), 20.0)
var _coins := StockBar.Cell.new(Kit.picture(&"coin_gold"))
var _money := HBoxContainer.new()
var _day := StockBar.Cell.new(Kit.glyph(&"time"))
var _goods: Dictionary[int, StockBar.Cell] = {}


func setup(sim: Simulation, build: BuildController) -> void:
	_sim = sim
	_build = build
	var wood := Kit.patch(StockBar.WOOD, 18, 8, 0)
	wood.set_border_width_all(1)
	wood.border_color = StockBar.RIM
	wood.shadow_size = 5
	wood.shadow_color = Color(0.05, 0.04, 0.03, 0.22)
	add_theme_stylebox_override(&"panel", wood)
	custom_minimum_size.y = StockBar.HEIGHT
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	offset_top = TOP
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 3)
	add_child(row)
	var cells: Array[StockBar.Cell] = [_people]
	for kind in GOODS:
		_goods[kind] = StockBar.Cell.new(Kit.picture(Kit.GOODS[kind]), 30.0)
		cells.append(_goods[kind])
	cells.append_array([_coins, _day] as Array[StockBar.Cell])
	for cell in cells:
		if cell != _people:
			StockBar._divide(row)
		cell.trend.hide()
		row.add_child(cell)
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.mouse_entered.connect(cell.light.bind(true))
		cell.mouse_exited.connect(cell.light.bind(false))
		var pressed := people_pressed if cell == _people else goods_pressed
		cell.gui_input.connect(func(event: InputEvent) -> void:
			var button := event as InputEventMouseButton
			if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
				cell.accept_event()
				pressed.emit())
	# เงินมีภาพของแต่ละระดับแทนภาพเดียวหน้าช่อง
	_coins.line.get_child(0).hide()
	_coins.line.add_child(_money)
	_coins.line.move_child(_money, 0)
	_money.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coins.number.hide()
	_refresh()


func _process(_delta: float) -> void:
	_refresh()


## ราคาของแปลงที่ถืออยู่ null ถ้าไม่ได้กำลังวาง
func _price() -> PlotWorks.Price:
	if _build.tool != BuildController.Tool.BUILDING or _build.building_type not in BuildingTypes.PLOTS or _build.is_moving():
		return null
	return _sim.simple.works.price_of(_build.building_type)


func _refresh() -> void:
	var works := _sim.simple.works
	var stock := _sim.town.stock
	var price := _price()
	var busy := _sim.villagers.filter(func(who: Villager) -> bool: return who.employer != 0).size()
	StockBar._put(_people.number, str(_sim.villagers.size()))
	StockBar._put(_people.rest, "  ว่าง %d" % (_sim.villagers.size() - busy))
	_people.tooltip_text = "คนในเมือง %d คน ทำงานประจำ %d คน\nบ้านหนึ่งหลังอยู่ %d คน เลเวล 2 อยู่ %d คน มีโรงแล้วคนไปทำงานเอง คนว่างช่วยสร้างอาคาร" % [_sim.villagers.size(), busy, Strollers.PER_HOME, Strollers.places_at(1)]
	for kind: Goods.Kind in _goods:
		var need: int = price.goods.get(kind, 0) if price else 0
		var coming := works.orders.needs(kind)
		var is_full := stock.free_space(kind) == 0
		_show(_goods[kind], stock.amount(kind), need, "/%d%s%s" % [stock.capacity_of(kind), "  รอส่ง %d" % coming if coming else "", "  เต็ม" if is_full else ""], is_full)
		_goods[kind].tooltip_text = "%s %d เก็บได้ %d%s\n%s\nกดเพื่อรับซื้อ" % [Goods.NAMES[kind], stock.amount(kind), stock.capacity_of(kind), " สั่งไว้และยังไม่ได้ส่งอีก %d" % coming if coming else "", works.crew.idle_text(kind) if works.crew.idle_text(kind) else "ลากพื้นที่ให้ชาวบ้านไปเก็บ หรือสร้าง%s เก็บได้มากขึ้นเมื่อมีโกดัง" % BuildingTypes.PLOTS[PlotCrew.MAKES.find_key(kind)]]
	var need := price.coins if price else 0
	var money := works.treasury.total_copper
	Kit.fill_money(_money, money, 16, StockBar.ON_WOOD[Kit.BAD if money < need else Kit.INK], true)
	var shops := works.shops.total_pending()
	StockBar._put(_coins.rest, "  ใช้ %s" % Currency.text(need) if need > 0 else "  รอรับ %s" % Currency.text(shops) if shops > 0 else "  +%d/นาที" % roundi(works.income()))
	var owed := works.cheques.total_unpaid()
	StockBar._put(_day.number, "วัน %d" % works.days.day)
	_day.tooltip_text = "วันที่ %d วันหนึ่งยาว %d นาที\n%s" % [works.days.day, roundi(EconomyConfig.DAY_SECONDS / 60.0), "เช็คค้างจ่าย %s ใบแรก%s" % [Currency.text(owed), "เกินกำหนดแล้ว" if works.cheques.is_on_strike else "ครบกำหนดวันที่ %d" % works.cheques.unpaid()[0].due_day] if owed else "ไม่มีเช็คค้างจ่าย"]
	_coins.tooltip_text = "เงินเมือง %s\nค่าเช่าบ้านนาทีละ %s จากคนที่มีบ้านอยู่ ใช้จ่ายเช็คค่าไม้ค่าหินและเป็นค่าก่อสร้าง\n%sกดเพื่อรับซื้อ" % [Currency.full_text(money), Currency.text(roundi(works.income())), "รายได้ร้านค้ารอรับ %s คลิกที่ตลาดเพื่อรับเงิน\n" % Currency.text(shops) if shops > 0 else ""]
	reset_size()


static func _show(cell: StockBar.Cell, have: int, need: int, usual: String, is_full: bool) -> void:
	StockBar._put(cell.number, str(have))
	StockBar._put(cell.rest, "  ใช้ %d" % need if need > 0 else usual)
	Kit.tint(cell.number, StockBar.ON_WOOD[Kit.BAD if have < need else Kit.WARN if is_full else Kit.INK])
