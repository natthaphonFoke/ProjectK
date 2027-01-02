class_name BuildBar
extends VBoxContainer
## สมุดก่อสร้าง: ชื่อหมวดเรียงทางซ้าย กดหรือใช้เลข 1 ถึง 8 หน้าขวาเป็นรายการของหมวดนั้น บอกชื่อ ราคา และใช้ทำอะไร
## เลือกแล้วสมุดพับเหลือแถบเล็กบอกว่ากำลังวางอะไร วางเสร็จกดคลิกขวาหรือ Esc สมุดกางกลับมาหน้าเดิม

## เปิดหมวดหรือหยิบเครื่องมือจากปุ่มลัด
signal opened
signal closed

const TAB := Vector2(182.0, 35.0)
const ITEM := Vector2(264.0, 62.0)
const COLUMNS := 2
const PAGE_HEIGHT := 334.0
## การ์ดใหญ่ของ SimpleTown (T158 ตามภาพที่เจ้าของส่งมา) หน้าหนึ่งเห็นหกใบพอดี
const CARD := Vector2(264.0, 136.0)
## การ์ดแคบสุดเมื่อผู้เล่นปรับขนาดสมุดเอง กว้างกว่านี้ยืดเต็มแถว
const CARD_LEAST := 250.0
const CARD_GAP := 10
## ระหว่างรายชื่อหมวดกับการ์ด
const BODY_GAP := 12
const CARD_PAGE := CARD.y * 3.0 + CARD_GAP * 2.0
const CARD_EDGE := Color("e6ddd0")
const BOOK_PAPER := Color("fdf9f2")
const CHIP := Color("f4ece1")
const TAG := Color("e8dbc8")
const TAG_INK := Color("6b5038")
const DANGER := Color("d9574a")
const DANGER_FILL := Color("fdeeec")
const DANGER_EDGE := Color("e3968d")
## ป้ายมุมซ้ายบนของการ์ด
const TAGS: Dictionary[StringName, String] = {BuildingTypes.HOMESTEAD: "ขนาด 3x3", BuildingTypes.VILLAGE_WELL: "ขนาด 2x2", BuildingTypes.LUMBER_CAMP: "ผลิตไม้", BuildingTypes.STONE_YARD: "ผลิตหิน", BuildingTypes.WAREHOUSE: "เก็บของ", BuildingTypes.MARKET_SQUARE: "ขนาด 6x6", BuildingTypes.MEETING_HALL: "ขนาด 6x6", BuildingTypes.ORE_MINE: "ขนาด 4x4"}
## ที่ว่างข้างล่างสำหรับปุ่มใหญ่ (ModeBar)
const ABOVE_BUTTON := 98.0
## หน้าที่เปิดครั้งแรก
const FIRST_PAGE := 1
const TAB_FILL := Color("f3ede4")
## ชื่อหมวด ภาพ และสิ่งที่อยู่ในหมวด ตัวเลขคือเครื่องมือ ชื่อคืออาคารหรือของตกแต่ง หมวดแรกมีทางเดินนำหน้า (MAIN_ROADS)
const GROUPS: Array[Array] = [
	["ถนนและทางเดิน", &"road", [BuildController.Tool.DEMOLISH]],
	["บ้านเมือง", &"homes", [BuildController.Tool.HOMES, BuildController.Tool.UPGRADE, Decor.WELL, Decor.CAMPFIRE, BuildingTypes.STOREHOUSE, BuildingTypes.TAVERN, BuildingTypes.TRAINING_YARD]],
	["ไม้และหิน", &"wood", [BuildController.Tool.ZONE_WOOD, BuildController.Tool.ZONE_STONE, BuildController.Tool.ZONE_CLEAR, BuildingTypes.WOODCUTTER, BuildingTypes.QUARRY, BuildingTypes.MINE]],
	["อาหารและงานช่าง", &"wheat", [BuildController.Tool.WORKS, BuildingTypes.FARM, BuildingTypes.HUNTER, BuildController.Tool.HUNT, BuildingTypes.FISHERY, BuildingTypes.ORCHARD, BuildingTypes.BAKERY, BuildingTypes.PASTURE, BuildingTypes.WEAVER, BuildingTypes.SMITHY]],
	["ร้านและเมืองใหญ่", &"city", [BuildingTypes.KITCHEN, BuildingTypes.CARVER, BuildingTypes.TAILOR, BuildingTypes.ARMORY, BuildingTypes.INFIRMARY, BuildingTypes.HERBALIST, BuildingTypes.POTION_SHOP, BuildingTypes.BELL_HALL, BuildingTypes.GUARD_HALL, BuildingTypes.GUILD_HALL, BuildingTypes.ARENA, BuildingTypes.SCHOOL, BuildingTypes.CHAPEL, BuildingTypes.FOUNTAIN, BuildingTypes.THEATER, BuildingTypes.WATCHTOWER, BuildingTypes.RAMPART, BuildingTypes.CASTLE]],
	["ปรับที่ดิน", &"land", [BuildController.Tool.RAISE, BuildController.Tool.LOWER, BuildController.Tool.DIG, BuildController.Tool.FILL, BuildController.Tool.RESTORE]],
	["ต้นไม้และของตกแต่ง", &"decor", [BuildController.Tool.TREES, Decor.FLOWERS, Decor.TREE, Decor.SEAT, Decor.LAMP, Decor.TOPIARY, Decor.BANNER, Decor.STATUE, Decor.FENCE_WOOD, Decor.FENCE_STONE, Decor.PLANTER, Decor.VEGETABLES, Decor.WATTLE_GARDEN, Decor.NOTICE_BOARD, Decor.MARKET_STALL, Decor.FESTIVAL_ARCH, Decor.HERO_STATUE, Decor.ROSE_ARCH, Decor.SIGNPOST, Decor.BARRELS, Decor.BEEHIVE, Decor.LAUNDRY, Decor.FIREWOOD, Decor.CRATES, Decor.WAGON]],
	["ของขวัญเพื่อนบ้าน", &"gift", [Decor.LIGHTHOUSE, Decor.SILK_ARCH, Decor.CRYSTAL, Decor.WINDMILL]],
]
## เมืองที่มีแค่บ้านกับทางเดิน (SimpleTown)
const SIMPLE_GROUPS: Array[Array] = [["ทางเดิน", &"road", [BuildController.Tool.DEMOLISH]], ["บ้าน", &"homes", [BuildController.Tool.HOMES]]]
## แปลงบ้าน บ่อน้ำ โรงตัดไม้ โรงหิน โกดัง ตลาด และเหมืองแร่ (SimpleTown.has_plots) ศาลากลางมีมาให้ตั้งแต่เริ่มเมือง
const PLOT_GROUP: Array = ["บ้านและอาคาร", &"homestead", [BuildingTypes.HOMESTEAD, BuildingTypes.VILLAGE_WELL, BuildingTypes.LUMBER_CAMP, BuildingTypes.STONE_YARD, BuildingTypes.WAREHOUSE, BuildingTypes.MARKET_SQUARE, BuildingTypes.ORE_MINE, BuildController.Tool.DEMOLISH]]
## ลากพื้นที่ให้ชาวบ้านไปเก็บ (T164)
const GATHER_GROUP: Array = ["เก็บไม้และหิน", &"wood", [BuildController.Tool.ZONE_WOOD, BuildController.Tool.ZONE_STONE, BuildController.Tool.ZONE_CLEAR]]
const ZONE_NAMES: Dictionary[int, String] = {BuildController.Tool.ZONE_WOOD: "พื้นที่ตัดไม้", BuildController.Tool.ZONE_STONE: "พื้นที่ขุดหิน", BuildController.Tool.ZONE_CLEAR: "ยกเลิกพื้นที่"}
const ZONE_HINTS: Dictionary[int, String] = {
	BuildController.Tool.ZONE_WOOD: "ลากคลุมป่าให้คนว่างไปตัดไม้\nชาวบ้านขนไม้มากองที่ศาลากลาง กดรับซื้อแล้วไม้จึงเข้าคลัง",
	BuildController.Tool.ZONE_STONE: "ลากคลุมก้อนหินให้คนว่างไปขุด\nชาวบ้านขนหินมากองที่ศาลากลาง กดรับซื้อแล้วหินจึงเข้าคลัง",
	BuildController.Tool.ZONE_CLEAR: "ลากคลุมพื้นที่ที่ไม่ให้เก็บแล้ว\nคนที่กำลังไปจะหยุด ของที่แบกอยู่ยังเอามาส่ง"}
const ZONE_KEYS := "กดค้างแล้วลากเป็นกรอบ"
const FRAME_HINT := "กดค้างแล้วลากเป็นกรอบ เห็นก่อนว่าได้บ้านกี่หลัง อยู่ได้กี่คน\nปล่อยเมาส์แล้วบ้านขึ้นเต็มกรอบทันที กด Shift ค้างแล้วลากเพื่อเอาบ้านออก"
const FRAME_KEYS := "กดค้างแล้วลากเป็นกรอบ   Shift เอาบ้านออก"
## ชื่อสั้นใต้วงของแต่ละทาง
const ROAD_NAMES: Array[String] = ["ทางดิน", "ทางไม้", "ทางหิน", "ถนนใหญ่", "ลานหิน"]
## ทางที่เลือกวางได้ ถนนใหญ่กับลานหินเป็นขนาดของทางหิน (R)
const MAIN_ROADS: Array[int] = [0, 1, 2]
const TREES_HINT := "กดค้างแล้วลากเพื่อปลูกต้นไม้ ไม่เสียของ แต่ตัดแล้วได้ไม้น้อยกว่าป่าเดิม\nกด R เปลี่ยนขนาด, Shift ค้างเพื่อถอน"
const HUNT_HINT := "กดค้างแล้วลากบนป่าให้พรานไปล่าตรงนั้น ป่า 40 ช่องต่อกระท่อมได้สัตว์เต็มที่\nหลายกระท่อมใช้เขตเดียวกันได้แต่แบ่งสัตว์กัน ตัดไม้ในเขตแล้วสัตว์ลดลง"
const ROAD_HINT := "กดค้างแล้วลากตามช่อง\nกด R เปลี่ยนขนาด เล็ก กลาง ใหญ่"
## ของเมืองที่มีแปลงบ้าน รื้อบ้านกับบ่อน้ำได้ด้วย
const TAKE_HINT := "คลิกหรือลากคลุมของที่วางผิด\nเห็นเป็นสีแดงก่อน ปล่อยเมาส์แล้วจึงหายไป กด 9 หยิบได้ทุกเมื่อ"
const TAKE_KEYS := "คลิกหรือลากคลุมของที่จะรื้อ"
const DEMOLISH_HINT := "ลากคลุมทางที่วางผิด ปล่อยแล้วจึงรื้อ ไม่โดนอาคารและของตกแต่ง\nกด 9 หยิบได้ทุกเมื่อ"
const TOOL_NAMES: Dictionary[int, String] = {
	BuildController.Tool.ROAD: "ทางเดิน", BuildController.Tool.DEMOLISH: "รื้อทาง", BuildController.Tool.UPGRADE: "ยกระดับบ้าน", BuildController.Tool.HOMES: "ที่ดินให้เช่า", BuildController.Tool.WORKS: "ระบายย่านงาน", BuildController.Tool.TREES: "ระบายต้นไม้", BuildController.Tool.HUNT: "เขตล่าสัตว์",
	BuildController.Tool.RAISE: "ยกเนิน", BuildController.Tool.LOWER: "ลดเนิน", BuildController.Tool.DIG: "ขุดน้ำ", BuildController.Tool.FILL: "ถมน้ำ", BuildController.Tool.RESTORE: "ลบที่ปรับ",
	BuildController.Tool.ZONE_WOOD: "ตัดตรงนี้ก่อน", BuildController.Tool.ZONE_STONE: "ขุดตรงนี้ก่อน", BuildController.Tool.ZONE_CLEAR: "เลิกที่สั่งไว้",
}
const TOOL_PICTURES: Dictionary[int, StringName] = {
	BuildController.Tool.DEMOLISH: &"demolish", BuildController.Tool.UPGRADE: &"upgrade", BuildController.Tool.HOMES: &"homes", BuildController.Tool.WORKS: &"works", BuildController.Tool.TREES: &"trees", BuildController.Tool.HUNT: &"zone_hunt",
	BuildController.Tool.RAISE: &"raise", BuildController.Tool.LOWER: &"lower", BuildController.Tool.DIG: &"dig", BuildController.Tool.FILL: &"fill", BuildController.Tool.RESTORE: &"restore",
	BuildController.Tool.ZONE_WOOD: &"zone_wood", BuildController.Tool.ZONE_STONE: &"zone_stone", BuildController.Tool.ZONE_CLEAR: &"zone_clear",
}

## ปุ่มที่ใช้ตอนกำลังวาง บอกในแถบเล็ก
## กำแพงราคาตามความยาว บอกข้างเมาส์แทน
const WALL_KEYS := "กดค้างแล้วลากเป็นแนว   คลิกวางขนาดปกติ   R หมุน"
const DRAG_KEYS := "กดค้างแล้วลาก   R ขนาด   Shift ลบ"
const KEYS: Dictionary[int, String] = {
	BuildController.Tool.DEMOLISH: "คลิกหรือลากคลุมทางที่จะรื้อ",
	BuildController.Tool.ROAD: "กดค้างแล้วลาก   R ขนาด   Shift เส้นตรง", BuildController.Tool.BUILDING: "คลิกเพื่อวาง   R หมุน", BuildController.Tool.DECOR: "คลิกหรือลากเพื่อวาง   R หมุน",
	BuildController.Tool.UPGRADE: "คลิกบ้านที่จะยกระดับ",
	BuildController.Tool.HOMES: DRAG_KEYS, BuildController.Tool.WORKS: DRAG_KEYS, BuildController.Tool.TREES: DRAG_KEYS, BuildController.Tool.HUNT: DRAG_KEYS,
	BuildController.Tool.RAISE: "กดค้างแล้วลาก   R ขนาด", BuildController.Tool.LOWER: "กดค้างแล้วลาก   R ขนาด", BuildController.Tool.DIG: "กดค้างแล้วลาก   R ขนาด", BuildController.Tool.FILL: "กดค้างแล้วลาก   R ขนาด", BuildController.Tool.RESTORE: "กดค้างแล้วลาก   R ขนาด",
	BuildController.Tool.ZONE_WOOD: "ชาวบ้านตัดไม้ใกล้ๆ เองอยู่แล้ว ลากคลุมต้นที่อยากให้ตัดก่อน", BuildController.Tool.ZONE_STONE: "ชาวบ้านขุดหินใกล้ๆ เองอยู่แล้ว ลากคลุมก้อนที่อยากให้ขุดก่อน", BuildController.Tool.ZONE_CLEAR: "ลากคลุมที่ที่สั่งไว้"}

const HOMES_HINT := "กดค้างแล้วลากเหมือนระบายสี เพื่อเปิดที่ดินให้เช่า ไม่เสียของในคลัง\nคนที่ยังไม่มีบ้านมากางเต็นท์และจ่ายค่าเช่าทุกเย็น เก็บเงินพอแล้วซื้อไม้หินสร้างบ้านเอง\nระบายกว้างได้หลังใหญ่และมีซอยกับลาน วางถนนหรืออาคารทับได้"
const WORKS_HINT := "ระบายที่ข้างถนนไว้ให้คนทำงาน ชาวบ้านที่มีฝีมือและอยากมีร้านจะมาเปิดเอง\nเลือกจากสิ่งที่เมืองยังขาดกับสิ่งที่คนถนัด วันละร้าน เมื่อของในคลังเหลือพอ"

## หนึ่งหมวดทางซ้ายของสมุด: ภาพ ชื่อ และเลขปุ่มลัด
class Tab:
	extends Button
	var is_picked := false:
		set(on):
			is_picked = on
			_dress()
	## กะพริบให้ผู้เล่นใหม่เห็น
	var is_pointed := false


	func _init(picture: Texture2D, title: String, key: String) -> void:
		focus_mode = Control.FOCUS_NONE
		custom_minimum_size = TAB
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 5.0
		row.offset_right = -7.0
		row.add_theme_constant_override(&"separation", 6)
		add_child(row)
		row.add_child(Kit.image(picture, 32.0))
		var name := Kit.label(title, 13)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name)
		var badge := PanelContainer.new()
		badge.add_theme_stylebox_override(&"panel", Kit.patch(Color(Kit.SOFT, 0.16), 6, 6, 0))
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		badge.add_child(Kit.label(key, 12, Kit.SOFT))
		row.add_child(badge)
		for part: Control in [row, row.get_child(0), name, badge]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dress()


	func _dress() -> void:
		var plain := Kit.patch(Kit.PICKED if is_picked else Color.TRANSPARENT, 9)
		if is_picked:
			plain.border_width_left = 4
			plain.border_color = Kit.RING
		for state: StringName in [&"normal", &"pressed", &"hover_pressed"]:
			add_theme_stylebox_override(state, plain)
		add_theme_stylebox_override(&"hover", plain if is_picked else Kit.patch(Color("ffffff"), 9))


	func _process(_delta: float) -> void:
		self_modulate = Color.WHITE
		modulate = Color(1.0, 0.86, 0.45).lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)) if is_pointed else Color.WHITE


## หนึ่งรายการในหน้าสมุด: ภาพ ชื่อ ราคา และประโยคเดียวว่าใช้ทำอะไร
class Item:
	extends Button
	var tool: BuildController.Tool
	var type: StringName
	## ลำดับทางเดินใน BuildController.ROADS เฉพาะรายการทาง
	var choice := -1
	var price := HBoxContainer.new()
	## ความคืบหน้าของสิ่งที่ปลดล็อกด้วยไมตรี
	var progress := Kit.bar(&"red", 6.0)
	var line := Kit.label("", 12, Kit.SOFT)
	var under := HBoxContainer.new()
	var is_pointed := false
	var picture: TextureRect
	var name_label: Label
	var _lock := Kit.image(Kit.glyph(&"lock"), 20.0)


	func _init(texture: Texture2D, title: String) -> void:
		toggle_mode = true
		focus_mode = Control.FOCUS_NONE
		clip_contents = true
		_lay_out(texture, title)


	func _lay_out(texture: Texture2D, title: String) -> void:
		custom_minimum_size = ITEM
		add_theme_stylebox_override(&"normal", Kit.patch(Color("faf7f2"), 11))
		add_theme_stylebox_override(&"disabled", Kit.patch(Color("f3f3f3"), 11))
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6.0
		row.offset_right = -8.0
		row.add_theme_constant_override(&"separation", 8)
		add_child(row)
		picture = Kit.image(texture, 52.0)
		row.add_child(picture)
		picture.add_child(_lock)
		_lock.position = Vector2(30.0, 28.0)
		_lock.hide()
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		words.add_theme_constant_override(&"separation", -1)
		row.add_child(words)
		var top := HBoxContainer.new()
		words.add_child(top)
		name_label = Kit.label(title, 15)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.clip_text = true
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		top.add_child(name_label)
		price.add_theme_constant_override(&"separation", 1)
		top.add_child(price)
		line.clip_text = true
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		under.add_theme_constant_override(&"separation", 4)
		under.add_child(line)
		words.add_child(under)
		progress.hide()
		words.add_child(progress)
		for part: Control in [row, picture, _lock, words, top, name_label, price, under, line, progress]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE


	func show_price(cost: Dictionary, coins: int, stock: Stockpile, purse: int) -> void:
		Kit.fill_price(price, cost, 12, coins, stock)
		if coins > purse:
			Kit.tint(price.get_child(1), Kit.BAD)


	func set_locked(on: bool) -> void:
		disabled = on
		_lock.visible = on
		price.visible = not on
		picture.self_modulate = Color(1, 1, 1, 0.45) if on else Color.WHITE
		Kit.tint(name_label, Kit.SOFT if on else Kit.INK)


	func _process(_delta: float) -> void:
		modulate = Color(1.0, 0.86, 0.45).lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 180.0)) if is_pointed else Color.WHITE


## การ์ดใหญ่ของ SimpleTown: ป้ายมุมซ้ายบน ภาพ ชื่อ ราคาเป็นเม็ด และคำอธิบาย เรียงกลาง
class Card:
	extends Item
	var tag := Kit.label("", 12, TAG_INK)
	var _corner := PanelContainer.new()


	func _lay_out(texture: Texture2D, title: String) -> void:
		custom_minimum_size = CARD
		var column := VBoxContainer.new()
		column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override(&"separation", 2)
		add_child(column)
		picture = Kit.image(texture)
		picture.custom_minimum_size = Vector2(96.0, 54.0)
		picture.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		picture.add_child(_lock)
		_lock.position = Vector2(58.0, 32.0)
		_lock.hide()
		name_label = Kit.label(title, 16)
		name_label.add_theme_font_override(&"font", preload("res://assets/fonts/title.tres"))
		price.add_theme_constant_override(&"separation", 5)
		price.alignment = BoxContainer.ALIGNMENT_CENTER
		line.clip_text = true
		line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		for words: Label in [name_label, line]:
			words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		progress.hide()
		for part: Control in [picture, name_label, price, line, progress]:
			column.add_child(part)
		_corner.position = Vector2(8.0, 8.0)
		_corner.add_child(tag)
		add_child(_corner)
		# ไม่มีของต่อท้ายคำอธิบายในการ์ดแบบนี้
		add_child(under)
		under.hide()
		for part: Control in [column, picture, _lock, name_label, price, line, progress, _corner, tag, under]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dress("", false)


	## is_danger คือการ์ดรื้อถอน สีแดงอ่อนทั้งใบ
	func dress(text: String, is_danger: bool) -> void:
		tag.text = text
		_corner.visible = text != ""
		_corner.add_theme_stylebox_override(&"panel", Kit.patch(DANGER if is_danger else TAG, 6, 7, 1))
		Kit.tint(tag, Color.WHITE if is_danger else TAG_INK)
		var fill := DANGER_FILL if is_danger else Color.WHITE
		_frame([&"normal", &"disabled"], fill, DANGER_EDGE if is_danger else CARD_EDGE, 1)
		_frame([&"hover"], Color("fbdfdb") if is_danger else Color("fffaf0"), DANGER if is_danger else Kit.RING, 2)
		_frame([&"pressed", &"hover_pressed"], Kit.PICKED, Kit.RING, 2)


	func _frame(states: Array[StringName], fill: Color, edge: Color, wide: int) -> void:
		var box := Kit.patch(fill, 10)
		box.set_border_width_all(wide)
		box.border_color = edge
		box.shadow_size = 2
		box.shadow_offset = Vector2(0.0, 1.0)
		box.shadow_color = Color(0.25, 0.16, 0.08, 0.10)
		for state in states:
			add_theme_stylebox_override(state, box)


	func show_price(cost: Dictionary, coins: int, stock: Stockpile, purse: int) -> void:
		for child in price.get_children():
			price.remove_child(child)
			child.free()
		price.visible = coins > 0 or not cost.is_empty()
		if coins > 0:
			Kit.add_money(_add_chip(), coins, 14, Kit.INK if coins <= purse else Kit.BAD)
		for kind: int in cost:
			var row := _add_chip()
			row.add_child(Kit.image(Kit.picture(Kit.GOODS[kind]), 17.0))
			row.add_child(Kit.label(str(cost[kind]), 14, Kit.INK if stock.amount(kind) >= cost[kind] else Kit.BAD))
		for part: Control in price.find_children("*", "Control", true, false):
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE


	## เม็ดเปล่าหนึ่งเม็ด คืนแถวข้างใน ของไม่พอเป็นตัวเลขแดง
	func _add_chip() -> HBoxContainer:
		var chip := PanelContainer.new()
		chip.add_theme_stylebox_override(&"panel", Kit.patch(CHIP, 7, 7, 1))
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		chip.add_child(row)
		price.add_child(chip)
		return row


## ของในเมืองเปลี่ยนแล้วแต่รายการยังไม่ได้เขียนใหม่
var _is_due := false
## หมวดที่มีในเมืองนี้
var _groups := GROUPS
## หมวดที่เปิดอยู่ -1 คือไม่ได้เปิด
var group := -1
## มีรายการที่ชี้ให้ผู้เล่นใหม่เห็นอยู่ไหม
var is_pointing: bool:
	get:
		return _pointed != null
var _controller: BuildController
## ทุกรายการที่เลือกเครื่องมือได้
var _cards: Array[Item] = []
var _tabs: Array[Tab] = []
## รายการของแต่ละหมวด
var _members: Array[Array] = []
var _pages: Array[GridContainer] = []
var _book := PanelContainer.new()
## ผู้เล่นกำหนดขนาดสมุดเอง
var _is_stretched := false
var _scroll := ScrollContainer.new()
## แถบเล็กตอนกำลังวาง
var _strip := PanelContainer.new()
var _strip_picture := Kit.image(null, 34.0)
var _strip_name := Kit.label("", 15, StockBar.CREAM)
var _strip_price := HBoxContainer.new()
var _strip_keys := Kit.label("", 13, StockBar.DIM)
var _strip_seasons: HBoxContainer
var _undo: Button
var _redo: Button
## ปุ่มรื้อในแถบเล็กตอนวางทาง บ้าน และบ่อน้ำ กำลังรื้ออยู่เป็นปุ่มกลับไปวางของเดิม
var _erase: Button
var _back: Button
## หน้าที่เปิดล่าสุด เปิดสมุดครั้งหน้าอยู่ที่เดิม
var _last := FIRST_PAGE
## รายการที่กำลังชี้ให้ผู้เล่นใหม่เห็น
var _pointed: Item


func setup(controller: BuildController) -> void:
	_controller = controller
	if controller.sim.simple:
		_groups = simple_groups()
		# เมืองใหม่เริ่มจากหาไม้และหิน
		_last = maxi(_groups.find(GATHER_GROUP), 0)
	alignment = BoxContainer.ALIGNMENT_END
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 0)
	_create_book()
	_create_strip()
	var gap := Control.new()
	gap.custom_minimum_size.y = ABOVE_BUTTON
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(gap)
	controller.tool_changed.connect(_refresh)
	# ของในเมืองเปลี่ยนได้หลายครั้งในเฟรมเดียว เขียนรายการใหม่ครั้งเดียวพอ
	for news: Signal in [controller.town.stock.changed, controller.town.changed, controller.sim.region.changed, controller.sim.trade.changed]:
		news.connect(func() -> void: _is_due = true)
	show_group(-1)


func _create_book() -> void:
	_book.theme_type_variation = &"WindowPanel"
	# ชื่อที่ WindowGrip ใช้จำที่วาง
	_book.set_meta(&"key", "BuildBook")
	_book.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_book)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	_book.add_child(column)
	column.add_child(Kit.header("สมุดก่อสร้าง", closed.emit, "ปิดสมุด (Esc)", Kit.picture(&"mode_build"), Kit.LINE_BROWN))
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", BODY_GAP)
	column.add_child(body)
	var side := VBoxContainer.new()
	side.add_theme_constant_override(&"separation", 2)
	var shelf := PanelContainer.new()
	var board := Kit.patch(TAB_FILL, 11, 5, 5)
	if _controller.sim.simple:
		board.set_border_width_all(1)
		board.border_color = CARD_EDGE
		var paper := _book.get_theme_stylebox(&"panel", &"WindowPanel").duplicate() as StyleBoxFlat
		if paper:
			paper.bg_color = BOOK_PAPER
			_book.add_theme_stylebox_override(&"panel", paper)
	shelf.add_theme_stylebox_override(&"panel", board)
	shelf.add_child(side)
	body.add_child(shelf)
	_scroll.custom_minimum_size = Vector2(CARD.x * COLUMNS + CARD_GAP, CARD_PAGE) if _controller.sim.simple else Vector2(ITEM.x * COLUMNS + 22.0, PAGE_HEIGHT)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(_scroll)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_book.resized.connect(_lay_cards)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(pages)
	for i in _groups.size():
		var tab := Tab.new(Kit.picture("tile_" + _groups[i][1]), _groups[i][0], str(i + 1))
		tab.pressed.connect(show_group.bind(i))
		side.add_child(tab)
		_tabs.append(tab)
		_add_choices(pages, i)


## แถบไม้เข้มแบบเดียวกับแถบของ
func _create_strip() -> void:
	var wood := Kit.patch(StockBar.WOOD, 16, 12, 5)
	wood.set_border_width_all(1)
	wood.border_color = StockBar.RIM
	_strip.add_theme_stylebox_override(&"panel", wood)
	_strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	_strip.add_child(row)
	row.add_child(_strip_picture)
	row.add_child(_strip_name)
	row.add_child(_strip_price)
	_strip_seasons = Kit.seasons([true, true, true, false], 18.0)
	row.add_child(_strip_seasons)
	row.add_child(_strip_keys)
	_undo = Kit.round_button(&"undo", "ยกเลิกแผนล่าสุด (Ctrl+Z)", _controller.step_land.bind(false), 30.0)
	_redo = Kit.round_button(&"redo", "ทำซ้ำ (Ctrl+Y)", _controller.step_land.bind(true), 30.0)
	for step: Button in [_undo, _redo]:
		step.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(step)
	_controller.town.land_log.changed.connect(func() -> void: _is_due = true)
	_controller.sim.groundwork.changed.connect(func() -> void: _is_due = true)
	_erase = Kit.button("รื้อ (9)", Kit.picture(&"card_demolish"), _controller.toggle_demolish, 13)
	_erase.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_erase)
	_back = Kit.button("", null, _controller.select_tool.bind(BuildController.Tool.NONE), 13)
	_back.tooltip_text = "คลิกขวาหรือ Esc"
	_back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_back)


## แผ่นสมุด ใช้กับ WindowDesk
func book() -> PanelContainer:
	return _book


## ผู้เล่นกำหนดขนาดสมุดเอง: การ์ดเรียงเต็มความกว้าง
func stretch_book(on: bool) -> void:
	_is_stretched = on
	for card in _cards:
		card.custom_minimum_size.x = CARD_LEAST if on else CARD.x
	_scroll.custom_minimum_size = Vector2(CARD_LEAST, CARD.y) if on else Vector2(CARD.x * COLUMNS + CARD_GAP, CARD_PAGE)
	_lay_cards()


func _lay_cards() -> void:
	var bar := _scroll.get_v_scroll_bar()
	# วัดจากแผ่นสมุด เพราะที่เลื่อนไม่ยอมแคบกว่าการ์ดที่เรียงอยู่
	var shelf := _scroll.get_parent().get_child(0) as Control
	var wide := _book.size.x - Kit.WINDOW_ACROSS * 2.0 - shelf.size.x - BODY_GAP - (bar.size.x if bar.visible else 0.0)
	var columns := maxi(floori((wide + CARD_GAP + 1.0) / (CARD_LEAST + CARD_GAP)), 1) if _is_stretched else COLUMNS
	for page: GridContainer in _pages:
		page.columns = columns


## หมวดของ SimpleTown ตามสวิตช์ที่เปิดอยู่
static func simple_groups() -> Array[Array]:
	var found := SIMPLE_GROUPS.slice(0, 2 if SimpleTown.has_homes else 1)
	if SimpleTown.has_plots:
		found.append(PLOT_GROUP)
		if SimpleTown.has_works:
			found.append(GATHER_GROUP)
	return found


## ทางที่มีให้เลือกในเมืองนี้
func roads() -> Array[int]:
	if not _controller.sim.simple:
		return MAIN_ROADS
	return MAIN_ROADS.filter(func(i: int) -> bool:
		var way: Streets.Way = BuildController.ROADS[i][1]
		return (SimpleTown.has_boards or way != Streets.Way.BOARDS) and (SimpleTown.has_stones or way != Streets.Way.COBBLE))


func _add_choices(pages: Control, index: int) -> void:
	var page := GridContainer.new()
	page.columns = COLUMNS
	for way: StringName in [&"h_separation", &"v_separation"]:
		page.add_theme_constant_override(way, CARD_GAP if _controller.sim.simple else 6)
	pages.add_child(page)
	_pages.append(page)
	var members: Array[Item] = []
	if index == 0:
		for i: int in roads():
			var road := _new_item(Kit.picture("card_road_%d" % i), ROAD_NAMES[i], "ทางเดิน")
			road.tool = BuildController.Tool.ROAD
			road.choice = i
			members.append(_add_card(page, road))
	for item: Variant in _groups[index][2]:
		var is_type := item is StringName
		# ปราสาทเป็นของเมืองใหญ่เมืองอื่น เมืองเก่าที่เริ่มสร้างไว้แล้วยังเห็นอยู่
		if is_type and item == BuildingTypes.CASTLE and _controller.sim.eras.is_endless and _controller.sim.eras.castle() == null:
			continue
		var is_danger: bool = not is_type and item == BuildController.Tool.DEMOLISH
		var picture: String = item if is_type else "take_down" if is_danger and _controller.sim.simple else TOOL_PICTURES[item]
		var tag: String = TAGS.get(item, "") if is_type else "เครื่องมือ"
		var card := _new_item(Kit.picture("card_" + picture), _name_of(item) if is_type else _tool_name(item), tag, is_danger)
		card.tool = item if not is_type else BuildController.Tool.DECOR if Decor.NAMES.has(item) else BuildController.Tool.BUILDING
		card.type = item if is_type else &""
		if card.type in Crops.GROWERS:
			card.under.add_child(Kit.seasons([true, true, true, false]))
		members.append(_add_card(page, card))
	_members.append(members)


## SimpleTown ใช้การ์ดใหญ่ เกมเต็มมีของหลายสิบอย่างจึงใช้แถวเล็กแบบเดิม
func _new_item(texture: Texture2D, title: String, tag: String, is_danger := false) -> Item:
	if not _controller.sim.simple:
		return Item.new(texture, title)
	var card := Card.new(texture, title)
	card.dress(tag, is_danger)
	return card


func _add_card(page: Control, card: Item) -> Item:
	card.pressed.connect(_choose.bind(card))
	if _controller.sim.simple:
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_child(card)
	_cards.append(card)
	return card


func _choose(card: Item) -> void:
	if _is_active(card):
		_controller.select_tool(BuildController.Tool.NONE)
	elif card.choice >= 0:
		_controller.select_road(card.choice)
	else:
		_controller.select_tool(card.tool, card.type)


## ปุ่มเลข: กำลังวางอยู่ก็กลับมาที่สมุดหน้านั้น
func toggle_group(index: int) -> void:
	if _controller.tool != BuildController.Tool.NONE:
		_controller.select_tool(BuildController.Tool.NONE)
	show_group(index)


## เปิดสมุดที่หน้าล่าสุด
func open() -> void:
	show_group(_last)


func show_group(index: int) -> void:
	var is_new := index != group
	group = index
	if index >= 0:
		_last = index
		opened.emit()
	for i in _pages.size():
		_pages[i].visible = i == group
	if is_new:
		_scroll.scroll_vertical = 0
	_refresh()


## กะพริบรายการนี้ ถ้ายังไม่เปิดหน้านั้นจะกะพริบที่ชื่อหมวด ไม่ใส่อะไรคือเลิกชี้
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
	if number >= 0 and number < _groups.size():
		toggle_group(number)
	elif key.physical_keycode == KEY_9:
		_controller.toggle_demolish()
		if _controller.tool != BuildController.Tool.NONE:
			opened.emit()


func _process(_delta: float) -> void:
	if _is_due and visible:
		_refresh()


func _tool_name(tool: BuildController.Tool) -> String:
	if _controller.sim.simple and tool == BuildController.Tool.HOMES:
		return "สร้างบ้าน"
	if _controller.sim.simple and ZONE_NAMES.has(tool):
		return ZONE_NAMES[tool]
	return "รื้อถอน" if _takes_plots() and tool == BuildController.Tool.DEMOLISH else TOOL_NAMES.get(tool, "")


## เครื่องมือรื้อของเมืองนี้ใช้กับแปลงบ้านและบ่อน้ำด้วยไหม
func _takes_plots() -> bool:
	return _controller.sim.simple != null and SimpleTown.has_plots


static func _name_of(type: StringName) -> String:
	return Decor.NAMES[type] if Decor.NAMES.has(type) else BuildingTypes.name_of(type)


## ราคาของแปลงใน SimpleTown null ถ้าไม่ใช่แปลงหรือเมืองนี้วางฟรี
func _plot_price(type: StringName) -> PlotWorks.Price:
	var works := _controller.town.works
	return works.price_of(type) if works and type in BuildingTypes.PLOTS else null


## ของที่ต้องใช้กับเครื่องมือนี้
static func cost_of(tool: BuildController.Tool, type: StringName, town: Town) -> Dictionary[int, int]:
	if tool == BuildController.Tool.HOMES:
		return {}
	if BuildController.LAND_WORKS.has(tool):
		return Earthworks.cost_of(BuildController.LAND_WORKS[tool], 1)
	if tool == BuildController.Tool.UPGRADE:
		return BuildingTypes.upgrade_cost(1)
	if tool == BuildController.Tool.DECOR:
		return Decor.cost_of(type)
	if type:
		return town.price_of(type)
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
	if tool == BuildController.Tool.DEMOLISH:
		return DEMOLISH_HINT
	if BuildController.LAND_WORKS.has(tool):
		return BuildController.LAND_HINTS[tool]
	if tool == BuildController.Tool.DECOR:
		return Decor.HINTS[type]
	return BuildingTypes.HINTS.get(type if type else &"upgrade" if tool == BuildController.Tool.UPGRADE else &"", "")


## ไม่ได้ถือเครื่องมืออะไรอยู่
func is_free() -> bool:
	return _controller.tool == BuildController.Tool.NONE


func _is_active(card: Item) -> bool:
	return card.tool == _controller.tool and card.type == _controller.building_type and (card.choice < 0 or card.choice == _controller.road_choice)


func _refresh() -> void:
	_is_due = false
	var is_placing := _controller.tool != BuildController.Tool.NONE
	_book.visible = group >= 0 and not is_placing
	_strip.visible = is_placing
	for i in _tabs.size():
		_tabs[i].is_picked = i == group
		_tabs[i].is_pointed = _pointed != null and i != group and _pointed in _members[i]
	for card in _cards:
		card.set_pressed_no_signal(_is_active(card))
		card.is_pointed = card == _pointed
		_fill(card)
	if is_placing:
		_fill_strip()
	reset_size()


func _fill_strip() -> void:
	var tool := _controller.tool
	var type := _controller.building_type
	var cost: Dictionary[int, int] = {}
	_strip_name.text = "ย้ายไปที่ใหม่" if _controller.is_moving() else _tool_name(tool)
	_strip_picture.texture = null
	for card in _cards:
		if _is_active(card):
			_strip_picture.texture = card.picture.texture
			_strip_name.text = ("ย้าย" if _controller.is_moving() else "") + card.name_label.text
			cost = cost_of(tool, type, _controller.town)
	var coins := 0
	var plot_price := _plot_price(type) if tool == BuildController.Tool.BUILDING else null
	if plot_price:
		cost = plot_price.goods
		coins = plot_price.coins
	_strip_picture.visible = _strip_picture.texture != null
	_back.text = "ไม่ย้าย" if _controller.is_moving() else "กลับไปที่สมุด"
	_erase.visible = _controller.can_toggle_demolish()
	_erase.text = "วางต่อ (9)" if tool == BuildController.Tool.DEMOLISH else "รื้อ (9)"
	_erase.tooltip_text = "กลับไปวางของที่ถืออยู่ก่อนหน้า" if tool == BuildController.Tool.DEMOLISH else "วางผิดก็รื้อได้ แล้วกด 9 กลับมาวางต่อ"
	if tool == BuildController.Tool.ROAD:
		_strip_name.text = BuildController.ROADS[_controller.road_choice][0]
	_strip_price.visible = (not cost.is_empty() or coins > 0) and not _controller.is_moving()
	Kit.fill_price(_strip_price, cost, 14, coins, _controller.town.stock, _controller.sim.trade.coins if plot_price else -1)
	if coins > _controller.sim.trade.coins and plot_price == null:
		Kit.tint(_strip_price.get_child(1), Kit.BAD)
	for part in _strip_price.get_children():
		if part is Label:
			Kit.tint(part, StockBar.ON_WOOD[Kit.BAD if part.get_theme_color(&"font_color") == Kit.BAD else Kit.INK])
	_strip_seasons.visible = type in Crops.GROWERS and tool == BuildController.Tool.BUILDING
	_strip_keys.text = FRAME_KEYS if _controller.frames_homes() else TAKE_KEYS if _takes_plots() and tool == BuildController.Tool.DEMOLISH else ZONE_KEYS if _controller.sim.simple and ZONE_NAMES.has(tool) else KEYS.get(tool, "")
	var is_land := BuildController.LAND_WORKS.has(tool)
	_undo.visible = is_land
	_redo.visible = is_land
	var work := _controller.sim.groundwork
	_undo.disabled = not (work.can_undo() if work.enabled else _controller.town.land_log.can_undo())
	_redo.disabled = not (work.can_redo() if work.enabled else _controller.town.land_log.can_redo())
	if _controller.draws_wall():
		_strip_keys.text = WALL_KEYS
		Kit.fill_price(_strip_price, {}, 14, 0, _controller.town.stock)


func _fill(card: Item) -> void:
	var cost := cost_of(card.tool, card.type, _controller.town)
	var name: String = BuildController.ROADS[card.choice][0] if card.choice >= 0 else _name_of(card.type) if card.type else _tool_name(card.tool)
	var note := ""
	var coins := 0
	var is_locked := false
	var plot_price := _plot_price(card.type)
	if plot_price:
		cost = plot_price.goods
		coins = plot_price.coins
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
		is_locked = card.type != &"" and not _controller.town.is_known(card.type)
		if card.choice >= 0:
			var way: Streets.Way = BuildController.ROADS[card.choice][1]
			is_locked = not _controller.town.is_way_known(way)
			era = BuildingLevels.WAYS.get(way, BuildingLevels.VILLAGE) - BuildingLevels.VILLAGE
		elif card.tool == BuildController.Tool.UPGRADE and _controller.town.has_levels:
			era = Eras.Era.TOWN
			is_locked = _controller.town.era < era
		if is_locked:
			var gate := _controller.sim.unlocks.text_of(card.type)
			note = gate if gate else "เปิดหลังค่ายเป็นหมู่บ้าน" if _controller.town.is_camp and era == 0 else "สร้างได้เมื่อเป็น%s" % Eras.NAMES[era]
	card.set_locked(is_locked)
	if not is_locked:
		card.show_price(cost, coins, _controller.town.stock, _controller.sim.trade.coins)
	var words := PackedStringArray([name])
	if not cost.is_empty():
		words[0] += "  %s%s" % ["เริ่มที่ " if card.tool == BuildController.Tool.HOMES else "ช่องละ " if BuildController.LAND_WORKS.has(card.tool) else "", Goods.describe(cost)]
	if plot_price:
		words[0] = "%s  %s  สร้าง %d วินาที" % [name, PlotWorks.describe(plot_price), ceili(plot_price.seconds)]
	elif coins > 0:
		words[0] += "  " + Decor.describe_cost(card.type)
	if note:
		words.append(note)
	var hint := FRAME_HINT if _controller.sim.simple and card.tool == BuildController.Tool.HOMES else TAKE_HINT if _takes_plots() and card.tool == BuildController.Tool.DEMOLISH else ZONE_HINTS[card.tool] if _controller.sim.simple and ZONE_HINTS.has(card.tool) else _hint(card.tool, card.type)
	if hint:
		words.append(hint)
	card.line.text = note if note else hint.get_slice("\n", 0)
	Kit.tint(card.line, Kit.WARN if is_locked else Kit.SOFT)
	if BuildingTypes.NAMES.has(card.type):
		words.append("ดี: " + Tips.good_of(card.type))
		words.append("ควรเลี่ยง: " + Tips.bad_of(card.type))
	card.tooltip_text = "\n".join(words)
