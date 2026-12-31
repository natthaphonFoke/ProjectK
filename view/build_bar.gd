class_name BuildBar
extends VBoxContainer
## เครื่องมือของโหมดสร้างเมือง: แปดหมวดกดด้วยเลข 1 ถึง 8 แล้วตัวเลือกย่อยลอยขึ้นเหนือหมวดนั้น กดซ้ำเพื่อยกเลิก
## แบ่งซ้ายขวาเท่ากัน ริมซ้ายคือจัดตามช่อง ริมขวาคือรื้อ เว้นกลางไว้ให้ปุ่มโหมด (ModeBar)

## เปิดหมวดหรือหยิบเครื่องมือจากปุ่มลัด
signal opened

const TILE := 62.0
const CHOICE := 58.0
const SMALL := 54.0
## ที่ว่างเหนือหมวดสำหรับตัวเลือกย่อย
const SHELF := 134.0
## ตัวเลือกย่อยลอยพ้นปุ่มโหมดที่สูงกว่าหมวดข้างๆ
const LIFT := 26.0
const EDGE_GAP := 12.0
## ชื่อหมวด ภาพ และสิ่งที่อยู่ในหมวด ตัวเลขคือเครื่องมือ ชื่อคืออาคารหรือของตกแต่ง หมวดแรกมีทางเดินนำหน้า (MAIN_ROADS)
const GROUPS: Array[Array] = [
	["ทางเดินและต้นไม้", &"road", [BuildController.Tool.TREES]],
	["บ้านเมือง", &"homes", [BuildController.Tool.HOMES, BuildController.Tool.UPGRADE, Decor.WELL, BuildingTypes.STOREHOUSE, BuildingTypes.TAVERN, BuildingTypes.TRAINING_YARD]],
	["ไม้และหิน", &"wood", [BuildController.Tool.ZONE_WOOD, BuildController.Tool.ZONE_STONE, BuildController.Tool.ZONE_CLEAR, BuildingTypes.WOODCUTTER, BuildingTypes.QUARRY, BuildingTypes.MINE]],
	["อาหารและงานช่าง", &"wheat", [BuildController.Tool.WORKS, BuildingTypes.FARM, BuildingTypes.HUNTER, BuildController.Tool.HUNT, BuildingTypes.FISHERY, BuildingTypes.ORCHARD, BuildingTypes.BAKERY, BuildingTypes.PASTURE, BuildingTypes.WEAVER, BuildingTypes.SMITHY]],
	["ร้านและเมืองใหญ่", &"city", [BuildingTypes.KITCHEN, BuildingTypes.CARVER, BuildingTypes.TAILOR, BuildingTypes.ARMORY, BuildingTypes.HERBALIST, BuildingTypes.INFIRMARY, BuildingTypes.BELL_HALL, BuildingTypes.GUARD_HALL, BuildingTypes.GUILD_HALL, BuildingTypes.SCHOOL, BuildingTypes.CHAPEL, BuildingTypes.FOUNTAIN, BuildingTypes.THEATER, BuildingTypes.WATCHTOWER, BuildingTypes.CASTLE]],
	["ปรับที่ดิน", &"land", [BuildController.Tool.RAISE, BuildController.Tool.LOWER, BuildController.Tool.DIG, BuildController.Tool.FILL]],
	["ตกแต่ง", &"decor", [Decor.FLOWERS, Decor.TREE, Decor.SEAT, Decor.LAMP, Decor.TOPIARY, Decor.BANNER, Decor.STATUE, Decor.FENCE_WOOD, Decor.FENCE_STONE, Decor.PLANTER, Decor.VEGETABLES, Decor.WATTLE_GARDEN, Decor.NOTICE_BOARD, Decor.MARKET_STALL, Decor.FESTIVAL_ARCH, Decor.CAMPFIRE, Decor.HERO_STATUE, Decor.ROSE_ARCH, Decor.SIGNPOST, Decor.BARRELS, Decor.BEEHIVE, Decor.LAUNDRY, Decor.FIREWOOD, Decor.CRATES, Decor.WAGON]],
	["ของขวัญจากเมืองพี่เมืองน้อง", &"gift", [Decor.LIGHTHOUSE, Decor.SILK_ARCH, Decor.CRYSTAL, Decor.WINDMILL]],
]
## ชื่อสั้นใต้วงของแต่ละทาง
const ROAD_NAMES: Array[String] = ["ทางดิน", "ทางขอบไม้", "ทางกรวด", "ถนนหิน", "ถนนใหญ่", "ลานหิน", "ทางเดินไม้", "ทางแผ่นหิน", "หินแผ่น"]
## ทางที่เห็นทันที ทางที่เหลืออยู่ใต้ปุ่มแบบอื่น ถนนใหญ่กับลานหินไม่มีวงของตัวเอง เพราะเป็นขนาดของถนนหิน (R)
const MAIN_ROADS: Array[int] = [0, 6, 3]
const MORE_ROADS: Array[int] = [1, 2, 7, 8]
const TREES_HINT := "กดค้างแล้วลากเพื่อปลูกต้นไม้ ไม่เสียของ แต่ตัดแล้วได้ไม้น้อยกว่าป่าเดิม\nกด R เปลี่ยนขนาด, Shift ค้างเพื่อถอน"
const HUNT_HINT := "กดค้างแล้วลากบนป่าให้พรานไปล่าตรงนั้น ป่า 40 ช่องต่อกระท่อมได้สัตว์เต็มที่\nหลายกระท่อมใช้เขตเดียวกันได้แต่แบ่งสัตว์กัน ตัดไม้ในเขตแล้วสัตว์ลดลง"
const ROAD_HINT := "กดค้างแล้วลากเหมือนระบายสี\nกด R เปลี่ยนขนาด เล็ก กลาง ใหญ่"
const TOOL_NAMES: Dictionary[int, String] = {
	BuildController.Tool.ROAD: "ทางเดิน", BuildController.Tool.DEMOLISH: "รื้อ", BuildController.Tool.UPGRADE: "ยกระดับบ้าน", BuildController.Tool.HOMES: "ที่ดินให้เช่า", BuildController.Tool.WORKS: "ระบายย่านงาน", BuildController.Tool.TREES: "ระบายต้นไม้", BuildController.Tool.HUNT: "เขตล่าสัตว์",
	BuildController.Tool.RAISE: "ยกเนิน", BuildController.Tool.LOWER: "ลดเนิน", BuildController.Tool.DIG: "ขุดน้ำ", BuildController.Tool.FILL: "ถมน้ำ",
	BuildController.Tool.ZONE_WOOD: "เขตตัดไม้", BuildController.Tool.ZONE_STONE: "เขตขุดหิน", BuildController.Tool.ZONE_CLEAR: "ยกเลิกเขต",
}
const TOOL_PICTURES: Dictionary[int, StringName] = {
	BuildController.Tool.DEMOLISH: &"demolish", BuildController.Tool.UPGRADE: &"upgrade", BuildController.Tool.HOMES: &"homes", BuildController.Tool.WORKS: &"works", BuildController.Tool.TREES: &"trees", BuildController.Tool.HUNT: &"zone_hunt",
	BuildController.Tool.RAISE: &"raise", BuildController.Tool.LOWER: &"lower", BuildController.Tool.DIG: &"dig", BuildController.Tool.FILL: &"fill",
	BuildController.Tool.ZONE_WOOD: &"zone_wood", BuildController.Tool.ZONE_STONE: &"zone_stone", BuildController.Tool.ZONE_CLEAR: &"zone_clear",
}

const HOMES_HINT := "กดค้างแล้วลากเหมือนระบายสี เพื่อเปิดที่ดินให้เช่า ไม่เสียของในคลัง\nคนที่ยังไม่มีบ้านมากางเต็นท์และจ่ายค่าเช่าทุกเย็น เก็บเงินพอแล้วซื้อไม้หินสร้างบ้านเอง\nระบายกว้างได้หลังใหญ่และมีซอยกับลาน วางถนนหรืออาคารทับได้"
const WORKS_HINT := "ระบายที่ข้างถนนไว้ให้คนทำงาน ชาวบ้านที่มีฝีมือและอยากมีร้านจะมาเปิดเอง\nเลือกจากสิ่งที่เมืองยังขาดกับสิ่งที่คนถนัด วันละร้าน เมื่อของในคลังเหลือพอ"

## หมวดที่เปิดอยู่ -1 คือไม่ได้เปิด
## ของในเมืองเปลี่ยนแล้วแต่การ์ดยังไม่ได้เขียนใหม่
var _is_due := false
var group := -1
## มีการ์ดที่ชี้ให้ผู้เล่นใหม่เห็นอยู่ไหม
var is_pointing: bool:
	get:
		return _pointed != null
var _controller: BuildController
## ทุกวงที่เลือกเครื่องมือได้
var _cards: Array[ToolCard] = []
var _tabs: Array[ToolCard] = []
## ตัวเลือกย่อยของแต่ละหมวด
var _members: Array[Array] = []
var _rows: Array[HBoxContainer] = []
var _shelf := Control.new()
var _grid: ToolCard
## ปุ่มแบบอื่นของทางเดิน และทางที่ซ่อนอยู่ใต้ปุ่มนี้
var _more: ToolCard
var _more_roads: Array[ToolCard] = []
## การ์ดที่กำลังชี้ให้ผู้เล่นใหม่เห็น
var _pointed: ToolCard


func setup(controller: BuildController) -> void:
	_controller = controller
	add_theme_constant_override(&"separation", 0)
	_shelf.custom_minimum_size.y = SHELF
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shelf)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	_grid = _add_small(row, Kit.tile(&"tile_grid"), "G", controller.toggle_grid)
	if not controller.pick_point.is_valid():
		# ยังกินที่เท่าเดิม กลางแถบจึงตรงกับปุ่มโหมด
		_grid.modulate.a = 0.0
		_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in GROUPS.size():
		if i == GROUPS.size() / 2:
			var gap := Control.new()
			gap.custom_minimum_size.x = ModeBar.GAP
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(gap)
		var tab := ToolCard.new(Kit.tile("tile_" + GROUPS[i][1]), TILE, str(i + 1))
		tab.toggle_mode = false
		tab.tooltip_text = "%s (%d)" % [GROUPS[i][0], i + 1]
		tab.pressed.connect(toggle_group.bind(i))
		row.add_child(tab)
		_tabs.append(tab)
		_add_choices(i)
	var eraser := ToolCard.new(Kit.tile(&"card_demolish"), SMALL, "9")
	eraser.tool = BuildController.Tool.DEMOLISH
	_add_card(row, eraser)
	controller.tool_changed.connect(_refresh)
	# ของในเมืองเปลี่ยนได้หลายครั้งในเฟรมเดียว เขียนการ์ดใหม่ครั้งเดียวพอ
	for news: Signal in [controller.town.stock.changed, controller.town.changed, controller.sim.region.changed, controller.sim.trade.changed]:
		news.connect(func() -> void: _is_due = true)
	show_group(-1)
	_refresh()


func _add_choices(index: int) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.add_child(row)
	_rows.append(row)
	var members: Array[ToolCard] = []
	if index == 0:
		for i: int in MAIN_ROADS + MORE_ROADS:
			var road := ToolCard.new(Kit.tile("card_road_%d" % i), CHOICE, "", ROAD_NAMES[i])
			road.tool = BuildController.Tool.ROAD
			road.choice = i
			members.append(_add_card(row, road))
			if i in MORE_ROADS:
				road.hide()
				_more_roads.append(road)
			if i == MAIN_ROADS[-1]:
				_more = ToolCard.new(Kit.tile(&"card_road_7"), CHOICE, "", "แบบอื่น")
				_more.toggle_mode = false
				_more.size_flags_vertical = Control.SIZE_SHRINK_END
				_more.tooltip_text = "ทางขอบไม้ ทางกรวด ทางแผ่นหิน และหินแผ่น"
				_more.pressed.connect(_show_more_roads.bind(true))
				_more.fit()
				row.add_child(_more)
	for item: Variant in GROUPS[index][2]:
		var is_type := item is StringName
		# ปราสาทเป็นของเมืองใหญ่เมืองอื่น เมืองเก่าที่เริ่มสร้างไว้แล้วยังเห็นอยู่
		if is_type and item == BuildingTypes.CASTLE and _controller.sim.eras.is_endless and _controller.sim.eras.castle() == null:
			continue
		var title: String = _name_of(item) if is_type else TOOL_NAMES[item]
		var card := ToolCard.new(Kit.tile("card_" + (item if is_type else TOOL_PICTURES[item])), CHOICE, "", title)
		card.tool = item if not is_type else BuildController.Tool.DECOR if Decor.NAMES.has(item) else BuildController.Tool.BUILDING
		card.type = item if is_type else &""
		members.append(_add_card(row, card))
	_members.append(members)


func _add_card(row: Control, card: ToolCard) -> ToolCard:
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	card.pressed.connect(_choose.bind(card))
	row.add_child(card)
	_cards.append(card)
	return card


func _add_small(row: Control, picture: Texture2D, key: String, action: Callable) -> ToolCard:
	var card := ToolCard.new(picture, SMALL, key)
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	card.toggle_mode = false
	if action.is_valid():
		card.pressed.connect(action)
	row.add_child(card)
	return card


func _choose(card: ToolCard) -> void:
	if _is_active(card):
		_controller.select_tool(BuildController.Tool.NONE)
	elif card.choice >= 0:
		_controller.select_road(card.choice)
	else:
		_controller.select_tool(card.tool, card.type)


## กดหมวดที่เปิดอยู่ซ้ำคือปิดและวางเครื่องมือลง
func toggle_group(index: int) -> void:
	if group == index:
		if _members[index].any(_is_active):
			_controller.select_tool(BuildController.Tool.NONE)
		show_group(-1)
	else:
		show_group(index)


## กางทางแบบอื่นแทนปุ่ม เปิดหมวดใหม่แล้วพับกลับ เว้นแต่กำลังใช้แบบนั้นอยู่
func _show_more_roads(is_open: bool) -> void:
	_more.visible = not is_open
	for card in _more_roads:
		card.visible = is_open


func show_group(index: int) -> void:
	_show_more_roads(_more_roads.any(_is_active))
	group = index
	if index >= 0:
		opened.emit()
	for i in _rows.size():
		_rows[i].visible = i == group
	_refresh()


## กะพริบตัวเลือกนี้ ถ้าหมวดยังไม่เปิดจะกะพริบที่หมวด ไม่ใส่อะไรคือเลิกชี้
func point_at(tool := BuildController.Tool.NONE, type: StringName = &"") -> void:
	_pointed = null
	for card in _cards:
		if _pointed == null and tool != BuildController.Tool.NONE and card.tool == tool and card.type == type:
			_pointed = card
	_refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or key.ctrl_pressed:
		return
	var number := key.physical_keycode - KEY_1
	if number >= 0 and number < GROUPS.size():
		toggle_group(number)
	elif key.physical_keycode == KEY_9:
		_choose(_cards.back())
		opened.emit()
	elif key.keycode == KEY_ESCAPE and _controller.tool == BuildController.Tool.NONE:
		# กดครั้งแรกวางเครื่องมือลง กดอีกครั้งปิดตัวเลือก
		show_group(-1)


func _process(_delta: float) -> void:
	if _is_due:
		_refresh()
	if group < 0:
		return
	# กลางตัวเลือกตรงกับหมวด แต่ไม่ล้นจอ
	var row := _rows[group]
	row.reset_size()
	var left := _shelf.global_position.x
	var middle := _tabs[group].global_position.x + _tabs[group].size.x / 2.0
	var from := clampf(middle - row.size.x / 2.0, EDGE_GAP, maxf(get_viewport_rect().size.x - row.size.x - EDGE_GAP, EDGE_GAP))
	row.position = Vector2(from - left, SHELF - row.size.y - LIFT)


static func _name_of(type: StringName) -> String:
	return Decor.NAMES[type] if Decor.NAMES.has(type) else BuildingTypes.NAMES[type]


## ของที่ต้องใช้กับเครื่องมือนี้
static func cost_of(tool: BuildController.Tool, type: StringName) -> Dictionary[int, int]:
	if tool == BuildController.Tool.HOMES:
		return {}
	if BuildController.LAND_WORKS.has(tool):
		return Earthworks.cost_of(BuildController.LAND_WORKS[tool], 1)
	if tool == BuildController.Tool.UPGRADE:
		return BuildingTypes.upgrade_cost(1)
	if tool == BuildController.Tool.DECOR:
		return Decor.cost_of(type)
	if type:
		return BuildingTypes.cost_of(type)
	return {}


static func _hint(tool: BuildController.Tool, type: StringName) -> String:
	if tool == BuildController.Tool.HOMES:
		return HOMES_HINT
	if tool == BuildController.Tool.WORKS:
		return WORKS_HINT
	if tool == BuildController.Tool.HUNT:
		return HUNT_HINT
	if tool == BuildController.Tool.TREES:
		return TREES_HINT
	if tool == BuildController.Tool.ROAD:
		return ROAD_HINT
	if BuildController.LAND_WORKS.has(tool):
		return BuildController.LAND_HINTS[tool]
	if tool == BuildController.Tool.DECOR:
		return Decor.HINTS[type]
	return BuildingTypes.HINTS.get(type if type else &"upgrade" if tool == BuildController.Tool.UPGRADE else &"", "")


func _is_active(card: ToolCard) -> bool:
	return card.tool == _controller.tool and card.type == _controller.building_type and (card.choice < 0 or card.choice == _controller.road_choice)


func _refresh() -> void:
	_is_due = false
	for i in _tabs.size():
		_tabs[i].is_picked = i == group or _members[i].any(_is_active)
		_tabs[i].is_pointed = _pointed != null and i != group and _pointed in _members[i]
	_grid.is_picked = _controller.on_grid
	_grid.tooltip_text = "จัดตามช่อง (G)\n%s" % ("ตอนนี้วางตรงตามช่อง กดเพื่อวางอิสระ" if _controller.on_grid else "ตอนนี้วางอิสระ กดเพื่อวางตรงตามช่อง")
	for card in _cards:
		card.set_pressed_no_signal(_is_active(card))
		card.is_pointed = card == _pointed
		_fill(card)


func _fill(card: ToolCard) -> void:
	var cost := cost_of(card.tool, card.type)
	var name: String = BuildController.ROADS[card.choice][0] if card.choice >= 0 else _name_of(card.type) if card.type else TOOL_NAMES[card.tool]
	if card.tool == BuildController.Tool.DEMOLISH:
		name += " (9)\nลากคลุมสิ่งที่จะรื้อ"
	var note := ""
	var coins := 0
	var is_locked := false
	card.progress.hide()
	if Decor.GIFTS.has(card.type):
		var place := Decor.GIFTS[card.type]
		var region := _controller.sim.region
		coins = Decor.COINS[card.type]
		is_locked = not region.is_close(place)
		if is_locked:
			card.progress.value = region.friendship[place] / Region.LEVELS[-1]
			card.progress.show()
			note = "ไมตรีกับ%s %d/%d" % [Region.NAMES[place], floori(region.friendship[place] * 100.0), roundi(Region.LEVELS[-1] * 100.0)]
	else:
		var era: int = Decor.ERAS.get(card.type, BuildingTypes.ERAS.get(card.type, 0))
		is_locked = era > _controller.town.era
		if is_locked:
			note = "สร้างได้เมื่อเป็น%s" % Eras.NAMES[era]
	card.set_locked(is_locked)
	if card.tool != BuildController.Tool.DEMOLISH:
		if not is_locked:
			Kit.fill_price(card.price, cost, 12, coins, _controller.town.stock)
			if coins > _controller.sim.trade.coins:
				Kit.tint(card.price.get_child(1), Kit.BAD)
		card.fit()
	var words := PackedStringArray([name])
	if not cost.is_empty():
		words[0] += "  %s%s" % ["เริ่มที่ " if card.tool == BuildController.Tool.HOMES else "ช่องละ " if BuildController.LAND_WORKS.has(card.tool) else "", Goods.describe(cost)]
	if coins > 0:
		words[0] += "  " + Decor.describe_cost(card.type)
	if note:
		words.append(note)
	var hint := _hint(card.tool, card.type)
	if hint:
		words.append(hint)
	card.tooltip_text = "\n".join(words)
