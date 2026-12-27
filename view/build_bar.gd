class_name BuildBar
extends VBoxContainer
## ถาดเครื่องมือก่อสร้างล่างจอ เหรียญกลมด้านบนคือหมวด ทางเดินและรื้อเลือกได้เสมอ กดการ์ดเดิมซ้ำเพื่อยกเลิก

const TAB_SIZE := 50.0
## ชื่อหมวด ภาพ และสิ่งที่อยู่ในหมวด ตัวเลขคือเครื่องมือ ชื่อคืออาคาร
const GROUPS: Array[Array] = [
	["บ้านเมือง", &"house", [BuildController.Tool.HOMES, BuildController.Tool.UPGRADE, BuildingTypes.STOREHOUSE, BuildingTypes.TAVERN, BuildingTypes.TRAINING_YARD]],
	["ไม้และหิน", &"forest", [BuildController.Tool.ZONE_WOOD, BuildController.Tool.ZONE_STONE, BuildController.Tool.ZONE_CLEAR, BuildingTypes.WOODCUTTER, BuildingTypes.QUARRY, BuildingTypes.MINE]],
	["อาหารและงานช่าง", &"field", [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.BAKERY, BuildingTypes.PASTURE, BuildingTypes.WEAVER, BuildingTypes.SMITHY]],
	["เมืองใหญ่", &"castle", [BuildingTypes.SCHOOL, BuildingTypes.CHAPEL, BuildingTypes.FOUNTAIN, BuildingTypes.WATCHTOWER, BuildingTypes.CASTLE]],
	["ปรับที่ดิน", &"cliff", [BuildController.Tool.RAISE, BuildController.Tool.LOWER, BuildController.Tool.DIG, BuildController.Tool.FILL]],
	["ตกแต่ง", &"flowers", [Decor.FLOWERS, Decor.TREE, Decor.SEAT, Decor.LAMP, Decor.TOPIARY, Decor.BANNER, Decor.WELL, Decor.STATUE]],
	["ของขวัญจากเมืองพี่เมืองน้อง", &"gift", [Decor.LIGHTHOUSE, Decor.SILK_ARCH, Decor.CRYSTAL, Decor.WINDMILL]],
]
const TOOL_NAMES: Dictionary[int, String] = {
	BuildController.Tool.ROAD: "ทางเดิน", BuildController.Tool.DEMOLISH: "รื้อ", BuildController.Tool.UPGRADE: "ยกระดับบ้าน", BuildController.Tool.HOMES: "ระบายบ้าน",
	BuildController.Tool.RAISE: "ยกเนิน", BuildController.Tool.LOWER: "ลดเนิน", BuildController.Tool.DIG: "ขุดน้ำ", BuildController.Tool.FILL: "ถมน้ำ",
	BuildController.Tool.ZONE_WOOD: "เขตตัดไม้", BuildController.Tool.ZONE_STONE: "เขตขุดหิน", BuildController.Tool.ZONE_CLEAR: "ยกเลิกเขต",
}
const TOOL_PICTURES: Dictionary[int, StringName] = {
	BuildController.Tool.ROAD: &"road", BuildController.Tool.DEMOLISH: &"demolish", BuildController.Tool.UPGRADE: &"upgrade", BuildController.Tool.HOMES: &"homes",
	BuildController.Tool.RAISE: &"raise", BuildController.Tool.LOWER: &"lower", BuildController.Tool.DIG: &"dig", BuildController.Tool.FILL: &"fill",
	BuildController.Tool.ZONE_WOOD: &"zone_wood", BuildController.Tool.ZONE_STONE: &"zone_stone", BuildController.Tool.ZONE_CLEAR: &"zone_clear",
}

const HOMES_HINT := "กดค้างแล้วลากเหมือนระบายสี บ้านจะขึ้นเองตามรูปที่ระบาย\nระบายน้อยได้กระท่อมหลังเล็ก ระบายกว้างได้หลังใหญ่และเป็นชุมชนที่มีซอยและลาน\nวางถนนหรืออาคารทับได้ บ้านจะเปลี่ยนรูปตามที่ที่เหลือ"

var group := 0
var _controller: BuildController
var _cards: Array[ToolCard] = []
var _tabs: Array[Button] = []
## การ์ดของแต่ละหมวด
var _members: Array[Array] = []
## การ์ดที่กำลังชี้ให้ผู้เล่นใหม่เห็น
var _pointed: ToolCard


func setup(controller: BuildController) -> void:
	_controller = controller
	add_theme_constant_override(&"separation", -13)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override(&"separation", 8)
	tabs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tabs)
	var tray := PanelContainer.new()
	tray.theme_type_variation = &"TrayPanel"
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# เหรียญหมวดทับขอบถาด
	tray.z_index = -1
	add_child(tray)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", 3)
	tray.add_child(row)
	_add_card(row, BuildController.Tool.ROAD)
	row.add_child(_line())
	for i in GROUPS.size():
		var tab := Button.new()
		tab.theme_type_variation = &"PlainButton"
		tab.icon = Kit.picture(GROUPS[i][1])
		tab.expand_icon = true
		tab.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tab.tooltip_text = GROUPS[i][0]
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.custom_minimum_size = Vector2(TAB_SIZE, TAB_SIZE)
		tab.pivot_offset = Vector2(TAB_SIZE * 0.5, TAB_SIZE)
		tab.pressed.connect(show_group.bind(i))
		tab.draw.connect(_draw_tab.bind(tab))
		tabs.add_child(tab)
		_tabs.append(tab)
		var members: Array[ToolCard] = []
		for item: Variant in GROUPS[i][2]:
			if item is StringName:
				members.append(_add_card(row, BuildController.Tool.DECOR if Decor.NAMES.has(item) else BuildController.Tool.BUILDING, item))
			else:
				members.append(_add_card(row, item))
		_members.append(members)
	row.add_child(_line())
	_add_card(row, BuildController.Tool.DEMOLISH)
	controller.tool_changed.connect(_refresh)
	controller.town.stock.changed.connect(_refresh)
	controller.town.changed.connect(_refresh)
	controller.sim.region.changed.connect(_refresh)
	controller.sim.trade.changed.connect(_refresh)
	show_group(0)
	_refresh()


func show_group(index: int) -> void:
	group = index
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == group)
		_tabs[i].queue_redraw()
		for card: ToolCard in _members[i]:
			card.visible = i == group


## กะพริบการ์ดนี้ ถ้าอยู่หมวดอื่นจะกะพริบเหรียญหมวด ไม่ใส่อะไรคือเลิกชี้
func point_at(tool := BuildController.Tool.NONE, type: StringName = &"") -> void:
	_pointed = null
	for card in _cards:
		card.is_pointed = card.tool == tool and card.type == type
		if card.is_pointed:
			_pointed = card
	show_group(group)
	_refresh()


func _process(delta: float) -> void:
	for i in _tabs.size():
		var is_pointed := _pointed != null and i != group and _pointed in _members[i]
		var want := 1.14 if i == group else 1.08 if _tabs[i].is_hovered() else 1.0
		if is_pointed:
			want = 1.12 + 0.12 * sin(Time.get_ticks_msec() / 180.0)
		_tabs[i].scale = _tabs[i].scale.lerp(Vector2.ONE * want, minf(delta * 16.0, 1.0))
		_tabs[i].self_modulate = Color.WHITE if i == group or is_pointed or _tabs[i].is_hovered() else Color(0.9, 0.88, 0.85)


## หมวดที่เปิดอยู่มีวงทองรอบเหรียญ
func _draw_tab(tab: Button) -> void:
	if tab.button_pressed:
		tab.draw_circle(tab.size / 2.0, TAB_SIZE * 0.5 - 1.0, ToolCard.GLOW, false, 3.5, true)


static func _line() -> Control:
	var line := ColorRect.new()
	line.color = Color(Kit.SOFT, 0.3)
	line.custom_minimum_size = Vector2(1.5, 66.0)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


static func _name_of(type: StringName) -> String:
	return Decor.NAMES[type] if Decor.NAMES.has(type) else BuildingTypes.NAMES[type]


static func picture_of(tool: BuildController.Tool, type: StringName) -> StringName:
	return type if type else TOOL_PICTURES[tool]


static func _cost(tool: BuildController.Tool, type: StringName) -> Dictionary[int, int]:
	if tool == BuildController.Tool.HOMES:
		return Quarter.cost_of(1)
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
	if BuildController.LAND_WORKS.has(tool):
		return BuildController.LAND_HINTS[tool]
	if tool == BuildController.Tool.DECOR:
		return Decor.HINTS[type]
	return BuildingTypes.HINTS.get(type if type else &"upgrade" if tool == BuildController.Tool.UPGRADE else &"", "")


func _add_card(row: Control, tool: BuildController.Tool, type: StringName = &"") -> ToolCard:
	var card := ToolCard.new(picture_of(tool, type))
	card.tool = tool
	card.type = type
	card.pressed.connect(func() -> void:
		if _is_active(card):
			_controller.select_tool(BuildController.Tool.NONE)
		else:
			_controller.select_tool(tool, type))
	row.add_child(card)
	_cards.append(card)
	return card


func _is_active(card: ToolCard) -> bool:
	return card.tool == _controller.tool and card.type == _controller.building_type


func _refresh() -> void:
	for card in _cards:
		card.set_pressed_no_signal(_is_active(card))
		card.queue_redraw()
		var cost := _cost(card.tool, card.type)
		var name := _name_of(card.type) if card.type else TOOL_NAMES[card.tool]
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
		if not is_locked:
			Kit.fill_price(card.price, cost, 13 if cost.size() < 3 else 11, coins, _controller.town.stock)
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
