class_name Kit
extends RefCounted
## ชุดหน้าจอ: สี กรอบ ภาพ และชิ้นส่วนที่ทุกหน้าต่างใช้ร่วมกัน
## ไอคอนมาจาก tools/ui/icons.py สัญลักษณ์บนปุ่มมาจาก tools/ui/glyphs.py กรอบขาวทั้งหมดวาดด้วยโค้ดในไฟล์นี้

## สีตัวหนังสือบนพื้นขาว
const INK := Color("37312f")
const SOFT := Color("7d766f")
const TITLE := Color("9a5f0e")
const GOOD := Color("3a8a2f")
const BAD := Color("cf3a2c")
const WARN := Color("b56a06")
const BLUE := Color("2c74b8")
## ตัวหนังสือที่ลอยบนฉาก
const LIGHT := Color("ffffff")
## พื้นขาวของทุกแผ่น วงทองของสิ่งที่เลือก และป้ายเลขสีเข้ม
const PAPER := Color("ffffff")
const PICKED := Color("ffeaa6")
const RING := Color("ffc21f")
const BADGE := Color("16181d")
const EDGE := Color("dfe3e8")
const BARS: Dictionary[StringName, Color] = {&"brass": Color("f7b52c"), &"green": Color("6cc04a"), &"red": Color("e4594b"), &"blue": Color("4a92dc")}

const GOODS: Dictionary[int, StringName] = {
	Goods.Kind.WOOD: &"wood", Goods.Kind.STONE: &"stone", Goods.Kind.CROPS: &"wheat", Goods.Kind.MEAT: &"meat", Goods.Kind.BREAD: &"bread",
	Goods.Kind.WOOL: &"wool", Goods.Kind.CLOTH: &"cloth", Goods.Kind.ALE: &"ale", Goods.Kind.ORE: &"ore", Goods.Kind.TOOLS: &"tools", Goods.Kind.FISH: &"fish", Goods.Kind.FRUIT: &"fruit", Goods.Kind.PELT: &"pelt"}
## ทักษะแสดงด้วยของที่ทักษะนั้นหามาได้
const SKILLS: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"wood", Skills.Kind.PICK: &"stone", Skills.Kind.SICKLE: &"wheat", Skills.Kind.BOW: &"meat", Skills.Kind.CRAFT: &"tools"}
const PLACES: Dictionary[int, StringName] = {
	Region.Place.SALT_BAY: &"scene_lighthouse", Region.Place.SILK_HILL: &"scene_grove", Region.Place.GREY_MINE: &"scene_cliff", Region.Place.GRAIN_PLAIN: &"scene_windmill"}

## สีประจำหน้าต่างแบบสายรถไฟ
const LINE_RED := Color("c2473c")
const LINE_BLUE := Color("2c68ad")
const LINE_GREEN := Color("2c8259")
const LINE_AMBER := Color("c67c17")
const LINE_BROWN := Color("85573a")
const LINE_SLATE := Color("48566a")
const WINDOW_ACROSS := 14.0
const WINDOW_DOWN := 9.0
const WINDOW_ROUND := 12

static var _installed := false
## ภาพแผ่นพื้นที่ตัดที่ว่างรอบๆ ออกแล้ว
static var _tight: Dictionary[StringName, Texture2D] = {}


## ภาพสำหรับวางในแถวหรือหน้าต่าง ภาพแผ่นพื้นตัดที่ว่างรอบๆ ออกให้ ภาพเต็มสำหรับปุ่มวงกลมใช้ tile()
static func picture(name: StringName) -> Texture2D:
	var full := tile(name)
	if full.get_height() == full.get_width():
		return full
	if not _tight.has(name):
		var cut := AtlasTexture.new()
		cut.atlas = full
		cut.region = full.get_image().get_used_rect()
		_tight[name] = cut
	return _tight[name]


static func tile(name: StringName) -> Texture2D:
	return load("res://assets/ui/pictures/%s.png" % name)


static func glyph(name: StringName) -> Texture2D:
	return load("res://assets/ui/glyphs/%s.png" % name)


## ขวดของยาแต่ละชนิด (Potions.Kind)
static func potion(kind: int) -> Texture2D:
	return glyph([&"potion_heal", &"potion_strength", &"potion_stamina"][kind])


static func goods_icon(kind: int, size := 26.0) -> TextureRect:
	var icon := image(picture(GOODS[kind]), size)
	icon.tooltip_text = Goods.NAMES[kind]
	return icon


## ระดับอารมณ์ 0 ถึง 4 จากทุกข์มากไปสุขมาก
static func mood_picture(mood: float) -> Texture2D:
	return picture("mood_%d" % Memories.LEVEL_NAMES.find(Memories.level_name(mood)))


## ไอคอนสี่ฤดู ฤดูที่ปลูกไม่ได้จางลง
static func seasons(grows: Array, side := 15.0) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 1)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for season in Seasons.Kind.size():
		var icon := image(picture("season_%d" % season), side)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.modulate = Color.WHITE if grows[season] else Color(0.62, 0.62, 0.68, 0.42)
		row.add_child(icon)
	return row


static func image(texture: Texture2D, size := 26.0) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(size, size)
	rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rect.mouse_filter = Control.MOUSE_FILTER_PASS
	return rect


static func label(text := "", size := 15, color := INK) -> Label:
	var made := Label.new()
	made.text = text
	made.add_theme_font_size_override(&"font_size", size)
	if color != INK:
		tint(made, color)
	return made


## สีตัวหนังสือ ใช้แทน modulate เพราะตัวหนังสือบนกระดาษเป็นสีเข้ม
static func tint(control: Control, color: Color) -> void:
	if control.get_theme_color(&"font_color") != color:
		control.add_theme_color_override(&"font_color", color)


static func title(text: String, size := 21) -> Label:
	var made := label(text, size, TITLE)
	made.add_theme_font_override(&"font", preload("res://assets/fonts/title.tres"))
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


static func divider(width := 150.0, thin := false) -> ColorRect:
	var line := ColorRect.new()
	line.color = EDGE
	line.custom_minimum_size = Vector2(width, 1.0 if thin else 2.0)
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if thin else Control.SIZE_FILL
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## หัวหน้าต่างแบบป้ายสถานี: แถบสีประจำหน้าต่างเต็มขอบบน ตราโผล่พ้นขอบ ชื่อขาวชิดซ้าย ของเสริม (beside) กับปุ่มปิดชิดขวา
## ใช้ในแผ่น WindowPanel เท่านั้น แผ่น TicketPanel ไม่มีขอบ แถบหัวจะล้นออกข้าง
static func header(text: String, on_close: Callable, tip := "ปิด", symbol: Texture2D = null, line := LINE_SLATE, beside: Array[Control] = []) -> PanelContainer:
	var made := band(line, WINDOW_ACROSS, WINDOW_DOWN, WINDOW_ROUND)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	made.add_child(row)
	if symbol:
		row.add_child(crest(symbol))
	var name := title(text)
	name.name = "Title"
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name.add_theme_color_override(&"font_color", Color.WHITE)
	row.add_child(name)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	for extra in beside:
		extra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(extra)
	if on_close.is_valid():
		var close := round_button(&"close", tip, on_close, 26.0)
		close.set_meta(&"closes", true)
		row.add_child(close)
	# จับหัวลากย้ายหน้าต่างได้ทุกบาน
	made.add_child(WindowGrip.new())
	return made


## แถบสีทึบที่กินออกไปถึงขอบแผ่นที่มันอยู่ across กับ down คือระยะขอบของแผ่น มีเส้นสีอ่อนคาดใต้แถบ
static func band(line: Color, across: float, down: float, radius: int) -> PanelContainer:
	var box := _flat(line, 0, 0, 0)
	box.corner_radius_top_left = radius
	box.corner_radius_top_right = radius
	box.expand_margin_left = across
	box.expand_margin_right = across
	box.expand_margin_top = down
	box.border_width_bottom = 3
	box.border_color = line.lerp(Color.WHITE, 0.55)
	box.content_margin_bottom = 9.0
	var made := PanelContainer.new()
	made.add_theme_stylebox_override(&"panel", box)
	return made


## ช่องในตั๋ว right กับ top คือด้านที่มีเส้นคั่น ช่องริมไม่มีเส้นจึงไม่ล้นมุมมนของตั๋ว
static func cell(right: bool, top := true) -> PanelContainer:
	var box := _flat(Color.TRANSPARENT, 0, 7, 3)
	box.border_width_top = int(top)
	box.border_width_right = int(right)
	box.border_color = EDGE
	var made := PanelContainer.new()
	made.add_theme_stylebox_override(&"panel", box)
	return made


## หัวตั๋วสีทึบด้านซ้าย มีตราในวงกลมขาว หรือหน้าคนถ้าให้ face มา
static func stub(symbol: Texture2D, line: Color, size := 34.0, face: TextureRect = null) -> PanelContainer:
	var box := _flat(line, 0, 9, 7)
	box.corner_radius_top_left = 12
	box.corner_radius_bottom_left = 12
	var made := PanelContainer.new()
	made.add_theme_stylebox_override(&"panel", box)
	var disc := PanelContainer.new()
	disc.add_theme_stylebox_override(&"panel", _flat(Color.WHITE, roundi(size), 0.0 if face else size * 0.17, 0.0 if face else size * 0.17))
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	disc.add_child(face if face else image(symbol, size * 0.66))
	made.add_child(disc)
	return made


## ภาพใหญ่กว่าที่ของมัน จึงโผล่พ้นขอบบนของแผ่นเหมือนปุ่มแถบล่าง
static func crest(symbol: Texture2D, room := 40.0, high := 30.0, grown := 1.35) -> Control:
	var place := Control.new()
	place.custom_minimum_size = Vector2(room, high)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var picture := image(symbol, room * grown)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.position = Vector2(-room * (grown - 1.0) * 0.65, high + 2.0 - room * grown)
	picture.size = Vector2.ONE * room * grown
	place.add_child(picture)
	return place


## หน้าคนในวงกลมขาว โผล่พ้นขอบบนของแถบหัวเหมือนตรา
static func face_crest(face: TextureRect, size: float, high := 34.0) -> Control:
	var place := Control.new()
	place.custom_minimum_size = Vector2(size - 4.0, high)
	place.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring := Panel.new()
	ring.add_theme_stylebox_override(&"panel", _flat(Color.WHITE, roundi(size), 0, 0, 5))
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.position = Vector2(-8.0, high + 5.0 - size)
	ring.size = Vector2.ONE * size
	place.add_child(ring)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 3)
	face.custom_minimum_size = Vector2.ZERO
	ring.add_child(face)
	return place


## ปุ่มวงกลมขาวมีสัญลักษณ์ข้างใน
static func round_button(symbol: StringName, tip: String, action := Callable(), size := 38.0) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"RoundButton"
	dress_round(button, symbol, tip, size)
	if action.is_valid():
		button.pressed.connect(action)
	return button


static func dress_round(button: Button, symbol: StringName, tip: String, size := 38.0) -> void:
	button.theme_type_variation = &"RoundButton"
	button.text = ""
	button.icon = glyph(symbol)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.tooltip_text = tip
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(size, size)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.add_theme_constant_override(&"icon_max_width", roundi(size * 0.64))


## ปุ่มมีภาพนำหน้าข้อความ
static func button(text: String, symbol: Texture2D = null, action := Callable(), size := 16) -> Button:
	var made := Button.new()
	made.text = text
	made.focus_mode = Control.FOCUS_NONE
	made.add_theme_font_size_override(&"font_size", size)
	if symbol:
		made.icon = symbol
		made.add_theme_constant_override(&"icon_max_width", size + 6)
	if action.is_valid():
		made.pressed.connect(action)
	return made


## ภาพของตามด้วยจำนวน เรียงต่อกัน ใช้บอกราคาแทนการเขียนชื่อของ
static func price(cost: Dictionary, size := 13, coins := 0, stock: Stockpile = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 1)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fill_price(row, cost, size, coins, stock)
	return row


## เงินของ SimpleTown แยกเป็นทอง เงิน ทองแดง ภาพละระดับ (Currency) is_full คือบอกระดับที่เป็นศูนย์ด้วย
static func fill_money(row: HBoxContainer, copper: int, size := 14, color := INK, is_full := false) -> void:
	var key := [copper, size, color, is_full]
	if row.get_meta(&"money", []) == key:
		return
	row.set_meta(&"money", key)
	for child in row.get_children():
		row.remove_child(child)
		child.free()
	row.add_theme_constant_override(&"separation", 3)
	add_money(row, copper, size, color, is_full)


static func add_money(row: HBoxContainer, copper: int, size := 14, color := INK, is_full := false) -> void:
	var parts := Currency.split(copper)
	for name in parts:
		if parts[name] > 0 or is_full or (copper <= 0 and name == &"copper"):
			var icon := image(picture("coin_" + name), size + 4)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon)
			row.add_child(label(str(parts[name]), size, color))


## purse คือเงินที่มี ใส่แล้วเงินแยกสามระดับ และเป็นสีแดงเมื่อไม่พอ
static func fill_price(row: HBoxContainer, cost: Dictionary, size := 13, coins := 0, stock: Stockpile = null, purse := -1) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.free()
	if coins > 0 and purse >= 0:
		add_money(row, coins, size, BAD if coins > purse else INK)
	elif coins > 0:
		row.add_child(image(picture(&"coin"), size + 3))
		row.add_child(label(str(coins), size))
	for kind: int in cost:
		var icon := goods_icon(kind, size + 3)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var number := label(str(cost[kind]), size)
		if stock and stock.amount(kind) < cost[kind]:
			tint(number, BAD)
		row.add_child(number)


## แถบความคืบหน้า สี brass green red blue
static func bar(color := &"brass", height := 10.0) -> ProgressBar:
	var made := ProgressBar.new()
	made.max_value = 1.0
	made.step = 0.0
	made.show_percentage = false
	made.custom_minimum_size.y = height
	made.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	made.mouse_filter = Control.MOUSE_FILTER_PASS
	paint_bar(made, color)
	return made


static func paint_bar(made: ProgressBar, color: StringName) -> void:
	if made.get_meta(&"color", &"") == color:
		return
	made.set_meta(&"color", color)
	made.add_theme_stylebox_override(&"fill", _flat(BARS[color], 8))


static func face_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/portrait.gdshader")
	return paint


## ภาพหน้าคนในวงกลม
static func portrait(villager: Villager, size := 44.0) -> TextureRect:
	var rect := image(Portraits.of(villager) if villager else null, size)
	rect.material = face_paint()
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect


## ใส่ชุดกรอบลงในธีมของเกม เรียกครั้งเดียวก่อนสร้างหน้าจอ
static func install() -> void:
	if not _installed:
		_installed = true
		_dress_theme(ThemeDB.get_project_theme())


## แผ่นสีเรียบมุมมนสำหรับช่องหรือปุ่มของหน้าต่างเอง
static func patch(fill: Color, radius: int, across := 0.0, down := 0.0) -> StyleBoxFlat:
	return _flat(fill, radius, across, down)


## แผ่นสีเรียบมุมมน shadow คือความฟุ้งของเงา ring คือความหนาของขอบ
static func _flat(fill: Color, radius: int, across := 0.0, down := 0.0, shadow := 0, ring := 0, edge := EDGE) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.corner_detail = 14
	box.content_margin_left = across
	box.content_margin_right = across
	box.content_margin_top = down
	box.content_margin_bottom = down
	box.shadow_size = shadow
	box.shadow_offset = Vector2(0, shadow * 0.25)
	box.shadow_color = Color(0.05, 0.10, 0.14, 0.20 if shadow > 0 else 0.0)
	box.set_border_width_all(ring)
	box.border_color = edge
	return box


static func _dress_theme(made: Theme) -> void:
	made.set_color(&"font_color", &"Label", INK)
	var sheet := _flat(Color(PAPER, 0.96), 14, 12, 9, 8)
	made.set_stylebox(&"panel", &"PanelContainer", sheet)
	made.set_stylebox(&"panel", &"Panel", sheet)
	_vary(made, &"WindowPanel", &"PanelContainer", _flat(Color(PAPER, 0.985), WINDOW_ROUND, WINDOW_ACROSS, WINDOW_DOWN, 22))
	_vary(made, &"InsetPanel", &"PanelContainer", _flat(Color("f2f4f7"), 14, 12, 8))
	_vary(made, &"CardPanel", &"PanelContainer", _flat(PAPER, 14, 10, 6, 0, 1))
	# ตั๋ว: ช่องในตั๋วชิดขอบเอง
	_vary(made, &"TicketPanel", &"PanelContainer", _flat(Color(PAPER, 0.98), 12, 0, 0, 8))
	_vary(made, &"NotePanel", &"PanelContainer", _flat(Color(PAPER, 0.94), 10, 9, 2, 3))
	_vary(made, &"PillPanel", &"PanelContainer", _flat(Color(PAPER, 0.96), 10, 6, 0, 3))
	_vary(made, &"BadgePanel", &"PanelContainer", _flat(BADGE, 10, 6, 0))
	_vary(made, &"RowPanel", &"PanelContainer", _flat(Color("f5f7f9"), 14, 14, 5))
	_vary(made, &"BarPanel", &"PanelContainer", _flat(Color(PAPER, 0.96), 24, 18, 0, 8))
	made.set_stylebox(&"panel", &"TooltipPanel", _flat(PAPER, 12, 12, 8, 6, 1))
	made.set_color(&"font_color", &"TooltipLabel", INK)
	made.set_color(&"font_shadow_color", &"TooltipLabel", Color.TRANSPARENT)
	made.set_font_size(&"font_size", &"TooltipLabel", 14)
	var fills: Dictionary[StringName, StyleBoxFlat] = {
		&"normal": _flat(PAPER, 13, 12, 5, 0, 1, Color("d3d9e0")), &"hover": _flat(Color("fff8e2"), 13, 12, 5, 0, 1, RING),
		&"pressed": _flat(PICKED, 13, 12, 5, 0, 2, RING), &"disabled": _flat(Color("f1f3f5"), 13, 12, 5, 0, 1)}
	fills[&"hover_pressed"] = fills[&"pressed"]
	for kind: StringName in [&"Button", &"OptionButton", &"MenuButton"]:
		for state in fills:
			made.set_stylebox(state, kind, fills[state])
		made.set_stylebox(&"focus", kind, StyleBoxEmpty.new())
		_ink_button(made, kind)
	# ช่องในตาราง ชิดกันหมด คั่นด้วยเส้นบาง
	made.set_type_variation(&"CellButton", &"Button")
	var cells: Dictionary[StringName, Color] = {&"normal": PAPER, &"hover": Color("fff6da"), &"pressed": PICKED, &"hover_pressed": PICKED, &"disabled": PAPER}
	for state in cells:
		var cell := _flat(cells[state], 0, 8, 3)
		cell.border_width_bottom = 1
		cell.border_width_right = 1
		cell.border_color = EDGE
		made.set_stylebox(state, &"CellButton", cell)
	made.set_type_variation(&"RoundButton", &"Button")
	made.set_type_variation(&"PlainButton", &"Button")
	var rounds: Dictionary[StringName, StyleBoxFlat] = {
		&"normal": _flat(PAPER, 60, 0, 0, 5), &"hover": _flat(Color("fff6da"), 60, 0, 0, 7, 2, Color("ffdf85")),
		&"pressed": _flat(PICKED, 60, 0, 0, 5, 3, RING), &"disabled": _flat(Color(PAPER, 0.72), 60)}
	rounds[&"hover_pressed"] = rounds[&"pressed"]
	for state in rounds:
		made.set_stylebox(state, &"RoundButton", rounds[state])
		made.set_stylebox(state, &"PlainButton", StyleBoxEmpty.new())
	made.set_color(&"icon_disabled_color", &"RoundButton", Color(1, 1, 1, 0.4))
	for kind: StringName in [&"CheckBox", &"CheckButton"]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
			var empty := StyleBoxEmpty.new()
			empty.set_content_margin_all(2.0)
			made.set_stylebox(state, kind, empty)
		_ink_button(made, kind)
	made.set_icon(&"checked", &"CheckBox", _small(&"check_on", 24))
	made.set_icon(&"unchecked", &"CheckBox", _small(&"check_off", 24))
	made.set_icon(&"checked", &"CheckButton", _small(&"switch_on", 46, true))
	made.set_icon(&"unchecked", &"CheckButton", _small(&"switch_off", 46, true))
	made.set_stylebox(&"background", &"ProgressBar", _flat(Color("e4e8ed"), 8))
	made.set_stylebox(&"fill", &"ProgressBar", _flat(BARS[&"brass"], 8))
	made.set_stylebox(&"slider", &"HSlider", _flat(Color("e0e5ea"), 5, 0, 4))
	for state: StringName in [&"grabber_area", &"grabber_area_highlight"]:
		made.set_stylebox(state, &"HSlider", _flat(BARS[&"brass"], 5, 0, 4))
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		made.set_icon(state, &"HSlider", _small(&"knob", 24))
	made.set_stylebox(&"panel", &"ScrollContainer", StyleBoxEmpty.new())
	made.set_stylebox(&"scroll", &"VScrollBar", _flat(Color("eef1f4"), 5, 5, 0))
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		made.set_stylebox(state, &"VScrollBar", _flat(Color("c3cad3"), 5, 5, 0))
	made.set_color(&"font_color", &"LinkButton", INK)
	made.set_color(&"font_hover_color", &"LinkButton", TITLE)


static func _vary(made: Theme, name: StringName, base: StringName, box: StyleBox) -> void:
	made.set_type_variation(name, base)
	made.set_stylebox(&"panel", name, box)


static func _ink_button(made: Theme, kind: StringName) -> void:
	for state: StringName in [&"font_color", &"font_pressed_color", &"font_focus_color", &"font_hover_pressed_color"]:
		made.set_color(state, kind, INK)
	made.set_color(&"font_hover_color", kind, TITLE)
	made.set_color(&"font_disabled_color", kind, Color(SOFT, 0.75))


## ไอคอนในธีมวาดเท่าขนาดภาพเสมอ จึงย่อไว้ก่อน แต่เก็บความละเอียดเดิม
## is_tight ตัดที่ว่างบนล่างออก แถวที่มีสวิตช์จึงไม่สูงเกิน
static func _small(name: StringName, width: int, is_tight := false) -> ImageTexture:
	var source := glyph(name).get_image()
	if is_tight:
		var used := source.get_used_rect()
		source = source.get_region(Rect2i(0, used.position.y, source.get_width(), used.size.y))
		# ภาพที่ตัดมาไม่มีขนาดย่อย ถ้าไม่สร้างใหม่จะวาดออกมาว่าง
		source.generate_mipmaps()
	var made := ImageTexture.create_from_image(source)
	made.set_size_override(Vector2i(width, roundi(width * float(source.get_height()) / source.get_width())))
	return made
