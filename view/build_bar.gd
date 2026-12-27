class_name BuildBar
extends VBoxContainer
## แถบเลือกเครื่องมือก่อสร้างแบ่งเป็นหมวด ถนนและรื้อเลือกได้เสมอ กดปุ่มเดิมซ้ำเพื่อยกเลิก

const ACTIVE_TAB := Color("ffd98a")
## ชื่อหมวดและสิ่งที่อยู่ในหมวด ตัวเลขคือเครื่องมือ ชื่อคืออาคาร
const GROUPS: Array[Array] = [
	["บ้านเมือง", [BuildController.Tool.HOMES, BuildController.Tool.UPGRADE, BuildingTypes.STOREHOUSE, BuildingTypes.TAVERN, BuildingTypes.TRAINING_YARD]],
	["ไม้และหิน", [BuildController.Tool.ZONE_WOOD, BuildController.Tool.ZONE_STONE, BuildController.Tool.ZONE_CLEAR, BuildingTypes.WOODCUTTER, BuildingTypes.QUARRY, BuildingTypes.MINE]],
	["อาหารและงานช่าง", [BuildingTypes.FARM, BuildingTypes.HUNTER, BuildingTypes.BAKERY, BuildingTypes.PASTURE, BuildingTypes.WEAVER, BuildingTypes.SMITHY]],
	["เมืองใหญ่", [BuildingTypes.SCHOOL, BuildingTypes.CHAPEL, BuildingTypes.FOUNTAIN, BuildingTypes.WATCHTOWER, BuildingTypes.CASTLE]],
	["ปรับที่ดิน", [BuildController.Tool.RAISE, BuildController.Tool.LOWER, BuildController.Tool.DIG, BuildController.Tool.FILL]],
	["ตกแต่ง", [Decor.FLOWERS, Decor.TREE, Decor.SEAT, Decor.LAMP, Decor.TOPIARY, Decor.BANNER, Decor.WELL, Decor.STATUE]],
	["ของขวัญ", [Decor.LIGHTHOUSE, Decor.SILK_ARCH, Decor.CRYSTAL, Decor.WINDMILL]],
]
const TOOL_NAMES: Dictionary[int, String] = {
	BuildController.Tool.ROAD: "ทางเดิน", BuildController.Tool.DEMOLISH: "รื้อ", BuildController.Tool.UPGRADE: "ยกระดับบ้าน", BuildController.Tool.HOMES: "ระบายบ้าน",
	BuildController.Tool.RAISE: "ยกเนิน", BuildController.Tool.LOWER: "ลดเนิน", BuildController.Tool.DIG: "ขุดน้ำ", BuildController.Tool.FILL: "ถมน้ำ",
	BuildController.Tool.ZONE_WOOD: "เขตตัดไม้", BuildController.Tool.ZONE_STONE: "เขตขุดหิน", BuildController.Tool.ZONE_CLEAR: "ยกเลิกเขต",
}

const HOMES_HINT := "กดค้างแล้วลากเหมือนระบายสี บ้านจะขึ้นเองตามรูปที่ระบาย\nระบายน้อยได้กระท่อมหลังเล็ก ระบายกว้างได้หลังใหญ่และเป็นชุมชนที่มีซอยและลาน\nวางถนนหรืออาคารทับได้ บ้านจะเปลี่ยนรูปตามที่ที่เหลือ"

var group := 0
var _controller: BuildController
var _buttons: Array[Button] = []
var _tabs: Array[Button] = []
## ปุ่มของแต่ละหมวด
var _members: Array[Array] = []
## ปุ่มที่กำลังชี้ให้ผู้เล่นใหม่เห็น
var _pointed: Button


func setup(controller: BuildController) -> void:
	_controller = controller
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(tabs)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	_add_button(row, BuildController.Tool.ROAD)
	for i in GROUPS.size():
		var tab := Button.new()
		tab.text = GROUPS[i][0]
		tab.toggle_mode = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_size_override(&"font_size", 14)
		tab.custom_minimum_size = Vector2(120, 28)
		tab.pressed.connect(show_group.bind(i))
		tabs.add_child(tab)
		_tabs.append(tab)
		var members: Array[Button] = []
		for item: Variant in GROUPS[i][1]:
			if item is StringName:
				members.append(_add_button(row, BuildController.Tool.DECOR if Decor.NAMES.has(item) else BuildController.Tool.BUILDING, item))
			else:
				members.append(_add_button(row, item))
		_members.append(members)
	_add_button(row, BuildController.Tool.DEMOLISH)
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
		_tabs[i].self_modulate = ACTIVE_TAB if i == group else Color.WHITE
		for button: Button in _members[i]:
			button.visible = i == group


## กะพริบปุ่มนี้ ถ้าอยู่หมวดอื่นจะกะพริบชื่อหมวด ไม่ใส่อะไรคือเลิกชี้
func point_at(tool := BuildController.Tool.NONE, type: StringName = &"") -> void:
	_pointed = null
	for button in _buttons:
		if button.get_meta(&"tool") == tool and button.get_meta(&"type") == type:
			_pointed = button
	show_group(group)
	_refresh()


func _process(_delta: float) -> void:
	if _pointed == null:
		return
	var glow := Color("ffe08a").lerp(Color(1.5, 1.3, 0.8), 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0))
	for i in _tabs.size():
		if _pointed in _members[i] and i != group:
			_tabs[i].self_modulate = glow
			return
	_pointed.modulate = glow


static func _name_of(type: StringName) -> String:
	return Decor.NAMES[type] if Decor.NAMES.has(type) else BuildingTypes.NAMES[type]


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


func _add_button(row: Control, tool: BuildController.Tool, type: StringName = &"") -> Button:
	var button := Button.new()
	button.text = _name_of(type) if type else TOOL_NAMES[tool]
	var cost := _cost(tool, type)
	if not cost.is_empty():
		button.text += "\n%s%s" % ["เริ่มที่ " if tool == BuildController.Tool.HOMES else "ช่องละ " if BuildController.LAND_WORKS.has(tool) else "", Goods.describe(cost)]
	button.tooltip_text = HOMES_HINT if tool == BuildController.Tool.HOMES else BuildController.LAND_HINTS[tool] if BuildController.LAND_WORKS.has(tool) else Decor.HINTS[type] if tool == BuildController.Tool.DECOR else BuildingTypes.HINTS.get(type if type else &"upgrade" if tool == BuildController.Tool.UPGRADE else &"", "")
	button.add_theme_font_size_override(&"font_size", 14)
	button.toggle_mode = true
	# ไม่รับโฟกัส เพื่อให้ปุ่มลูกศรใช้เลื่อนกล้องได้เสมอ
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(112, 52)
	button.set_meta(&"tool", tool)
	button.set_meta(&"type", type)
	button.pressed.connect(func() -> void:
		if _is_active(button):
			_controller.select_tool(BuildController.Tool.NONE)
		else:
			_controller.select_tool(tool, type))
	row.add_child(button)
	_buttons.append(button)
	return button


func _is_active(button: Button) -> bool:
	return button.get_meta(&"tool") == _controller.tool \
		and button.get_meta(&"type") == _controller.building_type


func _refresh() -> void:
	for button in _buttons:
		button.set_pressed_no_signal(_is_active(button))
		var type: StringName = button.get_meta(&"type")
		var cost := _cost(button.get_meta(&"tool"), type)
		var era: int = Decor.ERAS.get(type, BuildingTypes.ERAS.get(type, 0))
		button.disabled = era > _controller.town.era
		if era > 0:
			button.text = "%s\n%s" % [_name_of(type), "เมื่อเป็น%s" % Eras.NAMES[era] if button.disabled else Goods.describe(cost)]
		if Decor.GIFTS.has(type):
			var region := _controller.sim.region
			button.disabled = not region.is_close(Decor.GIFTS[type])
			button.text = "%s\n%s" % [_name_of(type), "ไมตรี%s %d/%d" % [Region.NAMES[Decor.GIFTS[type]], floori(region.friendship[Decor.GIFTS[type]] * 100.0), roundi(Region.LEVELS[-1] * 100.0)]
				if button.disabled else Decor.describe_cost(type)]
			button.modulate = Color(1.0, 0.55, 0.5) if _controller.sim.trade.coins < Decor.COINS[type] else Color.WHITE
			continue
		if button.disabled:
			button.modulate = Color(1, 1, 1, 0.6)
			continue
		button.modulate = Color.WHITE if _controller.town.stock.missing(cost).is_empty() else Color(1.0, 0.55, 0.5)
