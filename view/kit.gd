class_name Kit
extends RefCounted
## ชุดหน้าจอ: สี กรอบ ภาพ และชิ้นส่วนที่ทุกหน้าต่างใช้ร่วมกัน ภาพมาจาก tools/ui/make_ui.py

## สีหมึกบนกระดาษ
const INK := Color("4a3a2c")
const SOFT := Color("7f6c57")
const TITLE := Color("875427")
const GOOD := Color("4a7730")
const BAD := Color("b3392a")
const WARN := Color("a8620a")
const BLUE := Color("3d6a93")
## ตัวหนังสือที่ลอยบนฉาก
const LIGHT := Color("fdf6e6")

const GOODS: Dictionary[int, StringName] = {
	Goods.Kind.WOOD: &"wood", Goods.Kind.STONE: &"stone", Goods.Kind.CROPS: &"wheat", Goods.Kind.MEAT: &"meat", Goods.Kind.BREAD: &"bread",
	Goods.Kind.WOOL: &"wool", Goods.Kind.CLOTH: &"cloth", Goods.Kind.ALE: &"ale", Goods.Kind.ORE: &"ore", Goods.Kind.TOOLS: &"tools"}
## ทักษะแสดงด้วยของที่ทักษะนั้นหามาได้
const SKILLS: Dictionary[int, StringName] = {
	Skills.Kind.AXE: &"wood", Skills.Kind.PICK: &"stone", Skills.Kind.SICKLE: &"wheat", Skills.Kind.BOW: &"meat", Skills.Kind.CRAFT: &"tools"}
const PLACES: Dictionary[int, StringName] = {
	Region.Place.SALT_BAY: &"scene_lighthouse", Region.Place.SILK_HILL: &"scene_grove", Region.Place.GREY_MINE: &"scene_cliff", Region.Place.GRAIN_PLAIN: &"scene_windmill"}

static var _installed := false


static func picture(name: StringName) -> Texture2D:
	return load("res://assets/ui/pictures/%s.png" % name)


static func glyph(name: StringName) -> Texture2D:
	return load("res://assets/ui/glyphs/%s.png" % name)


static func frame(name: StringName) -> Texture2D:
	return load("res://assets/ui/frames/%s.png" % name)


static func goods_icon(kind: int, size := 26.0) -> TextureRect:
	var icon := image(picture(GOODS[kind]), size)
	icon.tooltip_text = Goods.NAMES[kind]
	return icon


## ระดับอารมณ์ 0 ถึง 4 จากทุกข์มากไปสุขมาก
static func mood_picture(mood: float) -> Texture2D:
	return picture("mood_%d" % Memories.LEVEL_NAMES.find(Memories.level_name(mood)))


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
	made.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return made


static func divider(width := 150.0, thin := false) -> TextureRect:
	var line := image(frame(&"divider_thin" if thin else &"divider"))
	line.custom_minimum_size = Vector2(width, width * line.texture.get_height() / line.texture.get_width())
	line.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


## หัวหน้าต่าง: ชื่อกลาง ปุ่มปิดขวา เส้นลายใต้ชื่อ
static func header(text: String, on_close: Callable, tip := "ปิด") -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	var row := HBoxContainer.new()
	column.add_child(row)
	var gap := Control.new()
	gap.custom_minimum_size.x = 30.0
	row.add_child(gap)
	var name := title(text)
	name.name = "Title"
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name)
	row.add_child(round_button(&"close", tip, on_close, 30.0))
	column.add_child(divider(170.0))
	return column


## ปุ่มกลมขอบทองมีสัญลักษณ์ข้างใน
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
	button.add_theme_constant_override(&"icon_max_width", roundi(size * 0.52))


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


static func fill_price(row: HBoxContainer, cost: Dictionary, size := 13, coins := 0, stock: Stockpile = null) -> void:
	for child in row.get_children():
		row.remove_child(child)
		child.free()
	if coins > 0:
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


## แถบความคืบหน้าขอบเหล็ก สี brass green red blue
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
	made.add_theme_stylebox_override(&"fill", FrameBox.create(frame("fill_" + color), Vector4(30, 12, 1, 12), 0.36, Vector4.ZERO))


## ภาพหน้าคนในวงกลม
static func portrait(villager: Villager, size := 44.0) -> TextureRect:
	var rect := image(Portraits.of(villager) if villager else null, size)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://view/portrait.gdshader")
	rect.material = paint
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	return rect


## ใส่ชุดกรอบลงในธีมของเกม เรียกครั้งเดียวก่อนสร้างหน้าจอ
static func install() -> void:
	if not _installed:
		_installed = true
		_dress_theme(ThemeDB.get_project_theme())


static func _box(name: StringName, corner: float, zoom: float, across: float, down: float) -> FrameBox:
	return FrameBox.create(frame(name), Vector4.ONE * corner, zoom, Vector4(across, down, across, down))


static func _dress_theme(made: Theme) -> void:
	made.set_color(&"font_color", &"Label", INK)
	made.set_stylebox(&"panel", &"PanelContainer", _box(&"panel", 44, 0.5, 18, 12))
	made.set_stylebox(&"panel", &"Panel", _box(&"panel", 44, 0.5, 18, 12))
	_vary(made, &"WindowPanel", &"PanelContainer", _box(&"window", 64, 0.62, 28, 20))
	_vary(made, &"InsetPanel", &"PanelContainer", _box(&"inset", 24, 0.5, 12, 8))
	_vary(made, &"CardPanel", &"PanelContainer", _box(&"card", 24, 0.5, 10, 6))
	_vary(made, &"NotePanel", &"PanelContainer", _box(&"note", 16, 0.5, 9, 2))
	_vary(made, &"RowPanel", &"PanelContainer", FrameBox.create(frame(&"row"), Vector4(39, 38, 39, 38), 0.5, Vector4(14, 4, 14, 4)))
	_vary(made, &"BarPanel", &"PanelContainer", FrameBox.create(frame(&"bar"), Vector4(45, 43, 45, 43), 0.5, Vector4(16, 0, 18, 0)))
	var tray := FrameBox.create(frame(&"tray"), Vector4(130, 131, 130, 1), 0.62, Vector4(56, 14, 56, 4))
	tray.crest = frame(&"tray_crest")
	# ปีกสองข้างของถาดยื่นออกนอกเนื้อที่
	tray.spread = Vector4(16, 0, 16, 0)
	_vary(made, &"TrayPanel", &"PanelContainer", tray)
	made.set_stylebox(&"panel", &"TooltipPanel", _box(&"note", 16, 0.55, 12, 7))
	made.set_color(&"font_color", &"TooltipLabel", INK)
	made.set_color(&"font_shadow_color", &"TooltipLabel", Color.TRANSPARENT)
	made.set_font_size(&"font_size", &"TooltipLabel", 14)
	for kind: StringName in [&"Button", &"OptionButton", &"MenuButton"]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
			made.set_stylebox(state, kind, _box(&"button" if state == &"normal" else StringName("button_" + state), 16, 0.5, 11, 4))
		made.set_stylebox(&"hover_pressed", kind, _box(&"button_pressed", 16, 0.5, 11, 4))
		made.set_stylebox(&"focus", kind, StyleBoxEmpty.new())
		_ink_button(made, kind)
	made.set_type_variation(&"RoundButton", &"Button")
	made.set_type_variation(&"PlainButton", &"Button")
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed"]:
		var look: StringName = {&"normal": &"round", &"hover_pressed": &"round_pressed"}.get(state, StringName("round_" + state))
		made.set_stylebox(state, &"RoundButton", FrameBox.create(frame(look), Vector4(78, 78, 78, 78), 0.5, Vector4.ZERO))
		made.set_stylebox(state, &"PlainButton", StyleBoxEmpty.new())
	made.set_color(&"icon_disabled_color", &"RoundButton", Color(1, 1, 1, 0.45))
	for kind: StringName in [&"CheckBox", &"CheckButton"]:
		for state: StringName in [&"normal", &"hover", &"pressed", &"disabled", &"hover_pressed", &"focus"]:
			var empty := StyleBoxEmpty.new()
			empty.set_content_margin_all(2.0)
			made.set_stylebox(state, kind, empty)
		_ink_button(made, kind)
	made.set_icon(&"checked", &"CheckBox", _small(&"check_on", 22))
	made.set_icon(&"unchecked", &"CheckBox", _small(&"check_off", 22))
	made.set_icon(&"checked", &"CheckButton", _small(&"switch_on", 46))
	made.set_icon(&"unchecked", &"CheckButton", _small(&"switch_off", 46))
	made.set_stylebox(&"background", &"ProgressBar", FrameBox.create(frame(&"track"), Vector4(30, 12, 30, 12), 0.36, Vector4.ZERO))
	made.set_stylebox(&"fill", &"ProgressBar", FrameBox.create(frame(&"fill_brass"), Vector4(30, 12, 1, 12), 0.36, Vector4.ZERO))
	made.set_stylebox(&"slider", &"HSlider", FrameBox.create(frame(&"groove"), Vector4(31, 10, 31, 10), 0.5, Vector4(0, 5, 0, 5)))
	for state: StringName in [&"grabber_area", &"grabber_area_highlight"]:
		made.set_stylebox(state, &"HSlider", FrameBox.create(frame(&"groove_full"), Vector4(31, 10, 1, 10), 0.5, Vector4(0, 5, 0, 5)))
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		made.set_icon(state, &"HSlider", _small(&"knob", 20))
	var clear := StyleBoxEmpty.new()
	made.set_stylebox(&"panel", &"ScrollContainer", clear)
	made.set_stylebox(&"scroll", &"VScrollBar", FrameBox.create(frame(&"scroll"), Vector4(5, 8, 5, 8), 0.8, Vector4(5, 0, 5, 0)))
	(made.get_stylebox(&"scroll", &"VScrollBar") as FrameBox).color = Color(1, 1, 1, 0.25)
	for state: StringName in [&"grabber", &"grabber_highlight", &"grabber_pressed"]:
		made.set_stylebox(state, &"VScrollBar", FrameBox.create(frame(&"scroll"), Vector4(5, 8, 5, 8), 0.8, Vector4(5, 0, 5, 0)))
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
static func _small(name: StringName, width: int) -> ImageTexture:
	var source := frame(name)
	var made := ImageTexture.create_from_image(source.get_image())
	made.set_size_override(Vector2i(width, roundi(width * float(source.get_height()) / source.get_width())))
	return made
