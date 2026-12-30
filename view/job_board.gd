class_name JobBoard
extends PanelContainer
## ใบประกาศอาชีพ: ร้านไหนรับกี่คน วันละกี่เหรียญ ชาวบ้านมาสมัครเองถ้าถูกใจ

const WIDTH := 380.0

var _sim: Simulation
var _rows := VBoxContainer.new()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"WindowPanel"
	hide()
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = WIDTH
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	column.add_child(Kit.header("ใบประกาศอาชีพ", hide, "ปิด", Kit.picture(&"card_notice_board"), Kit.LINE_BROWN))
	_rows.add_theme_constant_override(&"separation", 0)
	column.add_child(_rows)
	sim.shops.changed.connect(_fill)
	sim.town.changed.connect(_fill)
	sim.potions.changed.connect(_fill)


func open() -> void:
	show()
	_fill()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if visible and _until_refresh <= 0.0:
		_fill()


func _fill() -> void:
	if not visible:
		return
	_until_refresh = 1.0
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var all := Shops.SERVICES + Shops.TYPES
	all = all.filter(func(type: StringName) -> bool: return _sim.shops.most(type) > 0) + all.filter(func(type: StringName) -> bool: return _sim.shops.most(type) == 0)
	for i in all.size():
		_rows.add_child(_card(all[i], i > 0))
	reset_size.call_deferred()


func _card(type: StringName, has_line: bool) -> Control:
	var shops := _sim.shops
	var cell := Kit.cell(false, has_line)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	cell.add_child(row)
	row.add_child(Kit.image(Kit.picture(StringName("card_" + type)), 50.0))
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_theme_constant_override(&"separation", 0)
	row.add_child(words)
	var title := Kit.title(Shops.TITLES[type], 16)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.add_child(title)
	if shops.most(type) == 0:
		cell.modulate = Color(1, 1, 1, 0.6)
		words.add_child(Kit.label("ยังไม่มี%s สร้างได้ที่หมวดร้านและเมืองใหญ่" % BuildingTypes.NAMES[type], 12, Kit.SOFT))
		return cell
	var staff := shops.staff_of(type)
	var names: Array = staff.map(func(who: Villager) -> String: return who.name)
	var line := Kit.label(", ".join(names) if staff else "ยังไม่มีคนสมัคร" if shops.wanted(type) > 0 else "ไม่ได้เปิดรับ", 12, Kit.INK if staff else Kit.SOFT)
	words.add_child(line)
	if type in Shops.SERVICES:
		words.add_child(Kit.label(Shops.DUTIES[type], 12, Kit.SOFT))
		if type == BuildingTypes.HERBALIST and _sim.potions.enabled:
			_add_potions(words)
	elif Shops.RECIPES.has(type):
		var stock := 0
		for building: Building in _sim.town.buildings.values():
			if building.type == type:
				stock += int(building.ready)
		words.add_child(Kit.label("มีขาย %d ชิ้น ชิ้นละ %d" % [stock, shops.price_of(type)], 12, Kit.SOFT))
	else:
		words.add_child(Kit.label("แสดงทุกเย็น ตั๋วละ %d" % shops.price_of(type), 12, Kit.SOFT))
	var knobs := VBoxContainer.new()
	knobs.add_theme_constant_override(&"separation", 2)
	row.add_child(knobs)
	knobs.add_child(_stepper(&"people", "รับกี่คน", "%d/%d" % [shops.wanted(type), shops.most(type)],
		func(way: int) -> void: shops.set_wanted(type, shops.wanted(type) + way)))
	knobs.add_child(_stepper(&"coin", "ค่าจ้างต่อวันของแต่ละคน\nราคาตลาดตอนนี้ %d เหรียญ" % shops.recommended(type), str(shops.offer(type)),
		func(way: int) -> void: shops.set_offer(type, shops.offer(type) + way)))
	if shops.wanted(type) > staff.size() and shops.offer(type) < shops.recommended(type):
		words.add_child(Kit.button("ตั้งตามราคาตลาด (%d)" % shops.recommended(type), null, func() -> void: shops.set_offer(type, shops.recommended(type)), 11))
	return cell


## ขวดยาสามชนิด: กดขวดที่ยังไม่รู้สูตรเพื่อคิดค้นอันนั้นก่อน
func _add_potions(words: VBoxContainer) -> void:
	var potions := _sim.potions
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 4)
	words.add_child(row)
	for kind: Potions.Kind in Potions.Kind.values():
		var done := floori(potions.known[kind] * 100.0)
		var text := "%d ขวด" % potions.shelf[kind] if potions.is_known(kind) else "คิด %d%%" % done if potions.project == kind else "ยังไม่รู้" if done == 0 else "ค้าง %d%%" % done
		var bottle := Kit.button(text, Kit.potion(kind), potions.choose.bind(kind), 12)
		bottle.add_theme_constant_override(&"icon_max_width", 20)
		var hint := "%s\n%s\nปรุงหนึ่งขวดใช้%s 1 ขายขวดละ %d เหรียญ" % [Potions.NAMES[kind], Potions.HINTS[kind], Goods.NAMES[Potions.USES[kind]], Potions.PRICES[kind]]
		if not potions.is_known(kind):
			hint += "\n" + ("กำลังคิดค้นอยู่" if potions.project == kind else "คลิกเพื่อคิดค้นอันนี้ก่อน")
			bottle.modulate = Color.WHITE if potions.project == kind else Color(1, 1, 1, 0.55)
		bottle.tooltip_text = hint
		row.add_child(bottle)
	var lack := potions.lacking()
	if lack != -1:
		words.add_child(Kit.label("ต้องมี%sในคลังมากกว่านี้จึงจะทำต่อได้" % Goods.NAMES[lack], 12, Kit.WARN))
	var free := CheckButton.new()
	free.text = "ให้ยานักสู้ของเมืองฟรี"
	free.focus_mode = Control.FOCUS_NONE
	free.add_theme_font_size_override(&"font_size", 12)
	free.button_pressed = potions.is_free_for_fighters
	free.tooltip_text = "ฮีโร่ ยามเมือง คนกล้า และคนที่อยากเป็นฮีโร่ รับยาได้โดยไม่ต้องจ่าย\nเมืองเสียรายได้จากยา แต่ทุกคนมียาติดตัวตอนมีภัย"
	free.toggled.connect(func(on: bool) -> void: potions.is_free_for_fighters = on)
	words.add_child(free)


func _stepper(symbol: StringName, hint: String, text: String, change: Callable) -> Control:
	var box := HBoxContainer.new()
	box.add_theme_constant_override(&"separation", 3)
	box.tooltip_text = hint
	box.add_child(Kit.image(Kit.picture(symbol), 20.0))
	box.add_child(Kit.round_button(&"minus", "ลด", change.bind(-1), 24.0))
	var number := Kit.label(text, 15)
	number.custom_minimum_size.x = 34.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(number)
	box.add_child(Kit.round_button(&"plus", "เพิ่ม", change.bind(1), 24.0))
	return box
