class_name PlotPanel
extends PanelContainer
## การ์ดของบ้านหรืออาคารที่คลิก (T150, T153, T159): ภาพ ความคืบหน้าของการก่อสร้าง ใครอยู่หรือใครทำงาน ปุ่มอัปเกรดพร้อมราคา และปุ่มย้าย

## plot เป็น null เมื่อปิด
signal chosen(plot: Building)
signal move_requested(plot: Building)
## ศาลากลาง: เปิดหน้ารับซื้อ ตลาดมีแผงรายได้ร้านค้า (ShopRevenuePanel)
signal buying_requested

const WIDTH := 292.0
const PICTURE := Vector2(132, 116)
const FACE := 30.0
## ภาพการ์ดของเลเวล 1 และ 2 แปลงบ้านมีภาพของแต่ละแบบ (HOMES ตาม Building.variant เรียงเดียวกับ HomesteadModel)
const PICTURES: Dictionary[StringName, Array] = {
	BuildingTypes.VILLAGE_WELL: [&"card_village_well"],
	BuildingTypes.LUMBER_CAMP: [&"card_lumber_camp", &"card_lumber_camp_2"],
	BuildingTypes.STONE_YARD: [&"card_stone_yard", &"card_stone_yard_2"],
	BuildingTypes.WAREHOUSE: [&"card_warehouse"],
	BuildingTypes.MARKET_SQUARE: [&"card_market_square"],
	BuildingTypes.MEETING_HALL: [&"card_meeting_hall"],
	BuildingTypes.ORE_MINE: [&"card_ore_mine"],
}
const HOMES: Array[Array] = [[&"card_homestead_a", &"card_house2_lv2"], [&"card_homestead_b", &"card_house1_lv2"], [&"card_homestead_c", &"card_house3_lv2"], [&"card_homestead", &"card_house4_lv2"]]

var plot: Building
var _sim: Simulation
var _build: BuildController
var _title: Label
var _sides: Array[VBoxContainer] = []
var _pictures: Array[TextureRect] = []
var _names: Array[Label] = []
var _arrow := Kit.image(Kit.glyph(&"arrow"), 20.0)
var _bar := Kit.bar(&"green", 9.0)
var _state := Kit.label("", 13)
## ดาวคืออัปเกรดได้ รูปบ้านคืออาคารที่ไม่มีเลเวล
var _crest: TextureRect
## หนึ่งแถวต่อคน: หน้า ชื่อ และกำลังทำอะไร
var _people := VBoxContainer.new()
var _listed: Array[Villager] = []
var _price := HBoxContainer.new()
var _go: Button
var _buy: Button
var _revenue: ShopRevenuePanel
var _note := Kit.label("", 12, Kit.SOFT)
var _seen := -1


func setup(sim: Simulation, build: BuildController) -> void:
	_sim = sim
	_build = build
	theme_type_variation = &"WindowPanel"
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -12.0
	offset_right = -12.0
	offset_top = 12.0
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 6)
	add_child(column)
	var header := Kit.header("โรง", close, "ปิด", Kit.glyph(&"star"), Kit.LINE_GREEN)
	column.add_child(header)
	_crest = header.find_children("*", "TextureRect", true, false)[0]
	_title = column.find_child("Title", true, false)
	var pair := HBoxContainer.new()
	pair.alignment = BoxContainer.ALIGNMENT_CENTER
	pair.add_theme_constant_override(&"separation", 2)
	column.add_child(pair)
	for i in 2:
		if i == 1:
			pair.add_child(_arrow)
		var side := VBoxContainer.new()
		side.add_theme_constant_override(&"separation", -2)
		pair.add_child(side)
		_sides.append(side)
		var picture := TextureRect.new()
		picture.custom_minimum_size = PICTURE
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		side.add_child(picture)
		_pictures.append(picture)
		var name := Kit.title("เลเวล %d" % (i + 1), 15)
		side.add_child(name)
		_names.append(name)
	column.add_child(_bar)
	column.add_child(_state)
	_people.add_theme_constant_override(&"separation", 3)
	column.add_child(_people)
	_price.alignment = BoxContainer.ALIGNMENT_CENTER
	_price.add_theme_constant_override(&"separation", 3)
	column.add_child(_price)
	_go = Kit.button("", Kit.glyph(&"star"), _improve)
	_go.custom_minimum_size.y = 36.0
	column.add_child(_go)
	column.add_child(_note)
	_buy = Kit.button(ProcurementPanel.TITLE, Kit.picture(&"coin"), func() -> void: buying_requested.emit())
	_buy.custom_minimum_size.y = 36.0
	column.add_child(_buy)
	if sim.simple and sim.simple.works:
		_revenue = ShopRevenuePanel.new()
		_revenue.setup(sim.simple.works.shops)
		column.add_child(_revenue)
	var move := Kit.button("ย้ายไปที่อื่น", Kit.glyph(&"map"), func() -> void: move_requested.emit(plot))
	move.custom_minimum_size.y = 36.0
	move.tooltip_text = "ย้ายฟรี งานที่สร้างไปแล้วและคนในบ้านไปด้วย"
	column.add_child(move)
	for line: Label in [_state, _note]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hide()


## คลิกที่อื่นหรืออาคารที่ไม่มีการ์ดคือปิด
func open(target: Building) -> void:
	if target == null or pictures_of(target).is_empty():
		close()
		return
	plot = target
	_refresh()
	show()
	chosen.emit(plot)


## ชื่อและภาพของอาคารในการ์ด ใช้ตอนย่อเป็นวงกลม
func title() -> String:
	return _title.text


func picture() -> Texture2D:
	return _pictures[plot.tier].texture if plot else null


static func pictures_of(target: Building) -> Array:
	return HOMES[target.variant % HOMES.size()] if target.type == BuildingTypes.HOMESTEAD else PICTURES.get(target.type, [])


func close() -> void:
	hide()
	if plot:
		plot = null
		chosen.emit(null)


func _process(_delta: float) -> void:
	if plot == null:
		return
	if not _sim.town.buildings.has(plot.id) or _build.tool != BuildController.Tool.NONE:
		close()
		return
	var is_changed := _seen != _sim.town.version
	# ความคืบหน้า คนงาน และราคาที่จ่ายไหวเปลี่ยนได้ตลอด
	if is_changed or _sim.town.works:
		_refresh()
	if is_changed:
		chosen.emit(plot)


func _refresh() -> void:
	_seen = _sim.town.version
	var works := _sim.town.works
	var error := _sim.town.check_improve(plot)
	var pictures := pictures_of(plot)
	var can_grow := error not in [Town.ImproveError.FINISHED, Town.ImproveError.NOT_A_WORKPLACE] and (plot.is_done() or plot.is_rising) and not plot.awaits_ground
	_title.text = _sim.town.name_of(plot)
	# ไม่มีเลเวลถัดไปแล้วเห็นแต่ภาพของตอนนี้
	for i in 2:
		_sides[i].visible = can_grow or i == plot.tier
		if i < pictures.size():
			_pictures[i].texture = Kit.picture(pictures[i])
		_names[i].visible = pictures.size() > 1
	_arrow.visible = can_grow
	_names[0].add_theme_color_override(&"font_color", Kit.SOFT if can_grow else Kit.INK)
	_bar.visible = not plot.is_done()
	_bar.value = plot.progress()
	_put(_state, _state_text())
	_state.visible = not _state.text.is_empty()
	_list_people()
	_crest.texture = Kit.glyph(&"star" if BuildingTypes.PLOT_TIERS.has(plot.type) else &"home")
	var is_offered := can_grow and plot.is_done()
	_go.visible = is_offered
	_go.text = "อัปเกรดเป็นเลเวล %d" % (plot.tier + 2)
	_go.disabled = error != Town.ImproveError.OK
	_price.visible = is_offered and works != null
	_buy.visible = works != null and plot.type == BuildingTypes.MEETING_HALL and plot.is_open()
	if _revenue:
		_revenue.visible = plot.type == BuildingTypes.MARKET_SQUARE and plot.is_open()
		_revenue.show_shop(str(plot.id))
	if _price.visible:
		_fill_price(works)
	Kit.tint(_note, Kit.BAD if error in [Town.ImproveError.CANT_AFFORD, Town.ImproveError.NO_COINS] else Kit.SOFT)
	_put(_note, _note_text(error))
	_note.visible = not _note.text.is_empty()
	reset_size()


func _fill_price(works: PlotWorks) -> void:
	var price := works.price_of(plot.type, plot.tier + 1)
	var key := [plot.type, plot.tier, _sim.town.stock.lacks(price.goods), _sim.trade.coins >= price.coins]
	if _price.get_meta(&"key", []) == key:
		return
	_price.set_meta(&"key", key)
	Kit.fill_price(_price, price.goods, 14, price.coins, _sim.town.stock, _sim.trade.coins)
	_price.add_child(Kit.label("  สร้าง %d วินาที" % ceili(price.seconds), 13, Kit.SOFT))


## คนในบ้าน หรือคนที่ทำงานประจำที่นี่
func people() -> Array[Villager]:
	if plot.type in [BuildingTypes.HOMESTEAD, BuildingTypes.MEETING_HALL]:
		return _sim.villagers.filter(func(who: Villager) -> bool: return who.home == plot.id)
	if _sim.town.works and PlotCrew.is_employer(plot):
		return _sim.town.works.crew.workers_of(plot)
	return []


func _list_people() -> void:
	var now := people()
	if now != _listed:
		_listed = now
		for row in _people.get_children():
			_people.remove_child(row)
			row.free()
		for who in now:
			var row := HBoxContainer.new()
			row.add_theme_constant_override(&"separation", 8)
			row.add_child(Kit.portrait(who, FACE))
			row.add_child(Kit.label(who.name, 14))
			var doing := Kit.label("", 12, Kit.SOFT)
			doing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			doing.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			doing.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			row.add_child(doing)
			_people.add_child(row)
	_people.visible = not now.is_empty()
	for i in now.size():
		_put(_people.get_child(i).get_child(2) as Label, _sim.town.works.crew.doing(now[i]) if _sim.town.works else "")


## กำลังสร้างถึงไหน หรือใครทำงานอยู่และติดอะไร
func _state_text() -> String:
	var works := _sim.town.works
	if works and (plot.awaits_ground or not plot.is_done()):
		var after := "" if plot.is_done() else "" if plot.type != BuildingTypes.HOMESTEAD else "\nเสร็จแล้วอยู่ได้ %d คน" % Strollers.places_at(plot.tier + 1) if plot.is_rising else "\nเสร็จแล้วจะมีคนย้ายเข้ามา %d คน" % Strollers.PER_HOME
		return building_text(works, plot) + after
	if plot.type == BuildingTypes.HOMESTEAD:
		return "คนในบ้าน %d/%d" % [people().size(), Strollers.places_at(plot.tier)]
	if works and plot.type == BuildingTypes.WAREHOUSE:
		return "ของในคลังทั้งเมือง\n" + _store_text()
	if works and plot.type == BuildingTypes.MEETING_HALL:
		var owed := works.cheques.total_unpaid()
		return "%s\n%s" % [_store_text(), "เช็คค้างจ่าย " + Currency.text(owed) if owed else "ไม่มีเช็คค้างจ่าย"]
	if works and plot.type == BuildingTypes.MARKET_SQUARE:
		var sellers := people().size()
		return "คนขาย %d/%d%s" % [sellers, PlotCrew.places_at(plot), "" if sellers else "\nยังไม่มีคนว่างมาขาย สร้างบ้านเพิ่ม"]
	if works == null or not PlotCrew.is_maker(plot):
		return ""
	var trouble := works.crew.trouble_of(plot)
	return "คนงาน %d/%d\n%s" % [works.crew.workers_of(plot).size(), PlotCrew.WORKERS[plot.tier], trouble if trouble else "กำลังหา%sมาขาย" % Goods.NAMES[PlotCrew.MAKES[plot.type]]]


func _store_text() -> String:
	var stock := _sim.town.stock
	return "   ".join(ResourceRegistry.ids().map(func(id: StringName) -> String: return "%s %d/%d" % [ResourceRegistry.name_of(id), stock.amount(ResourceRegistry.kind_of(id)), stock.capacity_of(ResourceRegistry.kind_of(id))]))


static func building_text(works: PlotWorks, site: Building) -> String:
	if site.awaits_ground:
		var cutting := works.crew.clearers_of(site)
		return "รอตัดต้นไม้และหินอีก %d ช่อง%s\n%s" % [works.crew.in_the_way_of(site), "" if site.is_done() else " แล้วจึงเริ่มสร้าง", "กำลังทำอยู่ %d คน" % cutting if cutting else "คนเดินเข้าไปไม่ถึง ทำทางหรือสะพานก่อน" if works.crew.is_out_of_reach(site) else "คนว่างจะมาทำ หรือกดป้ายจ้างด่วน"]
	var helpers := works.crew.helpers_of(site)
	return "%s %d%%  เหลือราว %d วินาที%s" % ["กำลังอัปเกรด" if site.is_rising else "กำลังก่อสร้าง", floori(site.progress() * 100.0), ceili(works.time_left(site)), "\nคนในเมืองมาช่วย %d คน" % helpers if helpers else ""]


func _note_text(error: Town.ImproveError) -> String:
	match error:
		Town.ImproveError.CANT_AFFORD, Town.ImproveError.NO_COINS:
			return "ยังขาด %s" % _sim.town.works.lack_text(_sim.town.works.price_of(plot.type, plot.tier + 1))
		Town.ImproveError.BUSY, Town.ImproveError.NOT_A_WORKPLACE:
			return ""
		Town.ImproveError.FINISHED:
			return "เลเวลสูงสุดแล้ว"
	if plot.type == BuildingTypes.HOMESTEAD:
		return "อยู่ได้ %d คน ได้ค่าเช่าเพิ่มตามจำนวนคน" % Strollers.places_at(plot.tier + 1)
	return "คนงาน %d คน ทำงานได้ไกลขึ้น" % PlotCrew.WORKERS[plot.tier + 1] if _sim.town.works else ""


static func _put(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text


func _improve() -> void:
	if plot:
		_sim.town.improve(plot)
		_refresh()
