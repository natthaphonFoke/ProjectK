class_name PurseBar
extends PanelContainer
## แถบบนกลางของ SimpleTown (T153): คน ไม้ หิน และเหรียญ หน้าตาเดียวกับ StockBar ของเกมเต็ม
## ตอนเลือกแปลงที่จะวาง บอกว่าต้องใช้เท่าไร ที่ไม่พอเป็นสีแดง

const TOP := 10.0
const GOODS: Array[Goods.Kind] = [Goods.Kind.WOOD, Goods.Kind.STONE]

var _sim: Simulation
var _build: BuildController
var _people := StockBar.Cell.new(Kit.picture(&"people"), 20.0)
var _coins := StockBar.Cell.new(Kit.picture(&"coin"), 30.0)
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
	cells.append(_coins)
	for cell in cells:
		if cell != _people:
			StockBar._divide(row)
		cell.trend.hide()
		row.add_child(cell)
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
		_show(_goods[kind], stock.amount(kind), need, "/%d" % stock.capacity, stock.free_space(kind) == 0)
		_goods[kind].tooltip_text = "%s %d เก็บได้ %d\n%s" % [Goods.NAMES[kind], stock.amount(kind), stock.capacity, "เต็มแล้ว สร้างโกดังเพิ่มเพื่อเก็บต่อ" if stock.free_space(kind) == 0 else "ได้จาก%s เก็บได้มากขึ้นเมื่อมีโกดัง" % BuildingTypes.PLOTS[PlotCrew.MAKES.find_key(kind)]]
	_show(_coins, _sim.trade.coins, price.coins if price else 0, "  +%d/นาที" % roundi(works.income()), false)
	_coins.tooltip_text = "เหรียญ %d\nค่าเช่าบ้านนาทีละ %d เหรียญ มาจากคนในบ้านทุกคน ใช้เป็นค่าก่อสร้าง" % [_sim.trade.coins, roundi(works.income())]
	reset_size()


static func _show(cell: StockBar.Cell, have: int, need: int, usual: String, is_full: bool) -> void:
	StockBar._put(cell.number, str(have))
	StockBar._put(cell.rest, "  ใช้ %d" % need if need > 0 else usual)
	Kit.tint(cell.number, StockBar.ON_WOOD[Kit.BAD if have < need else Kit.WARN if is_full else Kit.INK])
