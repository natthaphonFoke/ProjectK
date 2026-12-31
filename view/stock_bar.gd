class_name StockBar
extends VBoxContainer
## แถบบนกลางแถวเดียว 5 หมวด: คน เงิน อาหาร วัสดุก่อสร้าง และของอื่น ชี้ที่หมวดแล้วเห็นของแต่ละชนิด กดแล้วเปิดหน้าต่างคลัง
## ตอนเลือกสิ่งก่อสร้าง ของที่ต้องใช้บอกว่ามีเท่าไร ต้องใช้เท่าไร และขาดเท่าไร

signal money_pressed
## กดที่จำนวนคน และกดที่ของ
signal people_pressed
signal store_pressed

enum Group { PEOPLE, MONEY, FOOD, MATERIALS, OTHERS }

const BLOCKER_TEXT: Dictionary[int, String] = {
	Migration.Blocker.NONE: "",
	Migration.Blocker.NO_HOUSING: "สร้างบ้านเพิ่มเพื่อให้มีคนย้ายเข้ามา",
	Migration.Blocker.NO_FOOD: "อาหารน้อย จึงยังไม่มีใครย้ายเข้ามา",
	Migration.Blocker.CROWDED: "คนเต็มยุคนี้แล้ว ทำเป้าหมายมุมขวาให้ครบเพื่อเติบโตต่อ",
}
const BLOCKER_PICTURES: Dictionary[int, StringName] = {
	Migration.Blocker.NO_HOUSING: &"tile_homes", Migration.Blocker.NO_FOOD: &"bread", Migration.Blocker.CROWDED: &"card_castle"}
const COINS_TIP := "เหรียญ\nได้จากการขายของ ภาษี และคำขอของเพื่อนบ้าน จ่ายเป็นค่าจ้างทุกเย็น\n%s\nกดเพื่อดูงานและเงิน"
## วัสดุที่เห็นตลอด
const MATERIALS: Array[int] = [Goods.Kind.WOOD, Goods.Kind.STONE]
const ICON := 24.0
const HEIGHT := 36.0
## อาหารพอกินไม่ถึงกี่วันจึงเป็นสีแดง และเกินกี่วันจึงเลิกนับ
const FEW_DAYS := 3
const MANY_DAYS := 30
## ได้มากกว่าใช้วันละเกินเท่านี้จึงขึ้นลูกศร ของที่พอๆ กันไม่ต้องขึ้น
const CALM := 2
## ใบของหมวดหุบหลังเมาส์ออกไปนานเท่านี้
const LINGER := 0.18
const SHEET_GAP := 6.0
const SHEET_COLUMNS := 6
## แถบไม้เข้มโปร่งแสง ตัวหนังสือสีครีม
const WOOD := Color(0.17, 0.13, 0.10, 0.84)
const RIM := Color(0.80, 0.63, 0.40, 0.55)
const CREAM := Color("fbf3e2")
const DIM := Color("cdbfa8")
const HOVER := Color(1.0, 0.92, 0.74, 0.16)
const UP := Color("a8d977")
const DOWN := Color("ffb469")
## สีเตือนของหน้าต่างขาว กับสีที่อ่านออกบนแถบเข้ม
const ON_WOOD: Dictionary[Color, Color] = {Kit.INK: CREAM, Kit.WARN: Color("ffc56b"), Kit.BAD: Color("ff9180")}


## ลูกศรเล็กบอกว่าของกำลังเพิ่มหรือลด
class Trend:
	extends Control
	## 1 เพิ่ม -1 ลด 0 ทรงตัว
	var way := 0:
		set(value):
			if way != value:
				way = value
				queue_redraw()


	func _init() -> void:
		custom_minimum_size = Vector2(9.0, 7.0)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE


	func _draw() -> void:
		if way == 0:
			return
		var top := 0.5 if way > 0 else 6.5
		var foot := 6.5 if way > 0 else 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(4.5, top), Vector2(9.0, foot), Vector2(0.0, foot)]), UP if way > 0 else DOWN)


## จุดเล็กมุมภาพ ขึ้นเมื่อของใกล้หมดหรือคลังเต็ม
class Dot:
	extends Control
	var color := Color.TRANSPARENT:
		set(value):
			if color != value:
				color = value
				queue_redraw()


	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)


	func _draw() -> void:
		if color.a > 0.0:
			draw_circle(Vector2(size.x - 2.0, 4.0), 5.0, Color(WOOD, 1.0), true, -1.0, true)
			draw_circle(Vector2(size.x - 2.0, 4.0), 3.4, color, true, -1.0, true)


## หนึ่งช่องในแถบ: ภาพ จำนวน และลูกศรแนวโน้ม
class Cell:
	extends PanelContainer
	var number := Kit.label("", 16, CREAM)
	## ส่วนที่ต่อท้ายจำนวน เช่น ที่นอน หรือที่ต้องใช้
	var rest := Kit.label("", 13, DIM)
	var trend := Trend.new()
	var dot := Dot.new()
	var line := HBoxContainer.new()


	func _init(picture: Texture2D, least := 0.0) -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS
		light(false)
		line.add_theme_constant_override(&"separation", 5)
		add_child(line)
		var icon := Kit.image(picture, ICON)
		icon.add_child(dot)
		line.add_child(icon)
		var words := HBoxContainer.new()
		words.custom_minimum_size.x = least
		words.add_theme_constant_override(&"separation", 0)
		words.add_child(number)
		words.add_child(rest)
		line.add_child(words)
		line.add_child(trend)
		for part: Control in [line, icon, words, number, rest]:
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE


	func light(on: bool) -> void:
		add_theme_stylebox_override(&"panel", Kit.patch(HOVER if on else Color.TRANSPARENT, 12, 7, 2))


## เลือกสิ่งก่อสร้างอะไรอยู่ null คือไม่ดู
var _build: BuildController
var _sim: Simulation
var _bar := PanelContainer.new()
var _groups: Dictionary[int, Control] = {}
var _lines: Dictionary[int, Control] = {}
var _people: Cell
var _coins: Cell
var _food: Cell
var _others: Cell
## ช่องของวัสดุแต่ละชนิด ของที่ไม่ใช่ไม้กับหินโผล่มาเมื่อต้องใช้สร้าง
var _materials: Dictionary[int, Cell] = {}
## สิ่งที่ทำให้ยังไม่มีคนย้ายเข้ามา ภาพเล็กข้างจำนวนคน
var _blocker := Kit.image(null, 18.0)
## ใบที่กางใต้หมวด
var _sheet := PanelContainer.new()
var _grid := GridContainer.new()
var _headline := Kit.label("", 14)
var _open := -1
var _away := 0.0


func setup(sim: Simulation, build: BuildController = null) -> void:
	_sim = sim
	_build = build
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var wood := Kit.patch(WOOD, 18, 8, 0)
	wood.set_border_width_all(1)
	wood.border_color = RIM
	wood.shadow_size = 5
	wood.shadow_color = Color(0.05, 0.04, 0.03, 0.22)
	_bar.add_theme_stylebox_override(&"panel", wood)
	_bar.custom_minimum_size.y = HEIGHT
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 3)
	_bar.add_child(row)
	_people = Cell.new(Kit.picture(&"people"), 44.0)
	_people.line.add_child(_blocker)
	_blocker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_people.trend.hide()
	_coins = Cell.new(Kit.picture(&"coin"), 30.0)
	_food = Cell.new(Kit.picture(&"bread"), 26.0)
	_others = Cell.new(Kit.picture(&"card_crates_sacks"), 18.0)
	var materials := HBoxContainer.new()
	materials.add_theme_constant_override(&"separation", 0)
	for kind: int in MATERIALS + Goods.Kind.values().filter(func(one: int) -> bool: return one not in MATERIALS):
		_materials[kind] = Cell.new(Kit.picture(Kit.GOODS[kind]), 32.0)
		materials.add_child(_materials[kind])
	var parts: Array[Control] = [_people, _coins, _food, materials, _others]
	for i in parts.size():
		if i > 0:
			_lines[i] = _divide(row)
		row.add_child(parts[i])
		_groups[i] = parts[i]
		parts[i].mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		parts[i].gui_input.connect(_press.bind(i))
	materials.mouse_filter = Control.MOUSE_FILTER_PASS
	# ใบอยู่นอกแถว จึงกางได้โดยแถบไม่ขยับ
	_sheet.top_level = true
	_sheet.hide()
	_grid.add_theme_constant_override(&"h_separation", 14)
	_grid.add_theme_constant_override(&"v_separation", 8)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 7)
	_headline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_headline)
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(_grid)
	_sheet.add_child(column)
	add_child(_sheet)
	visibility_changed.connect(_close)
	_refresh()


static func _divide(row: Control) -> ColorRect:
	var line := ColorRect.new()
	line.color = RIM
	line.custom_minimum_size = Vector2(1.0, 18.0)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(line)
	return line


## ของในหมวดนี้ เฉพาะชนิดที่มีหรือเมืองหาได้แล้ว
func kinds_of(group: Group) -> Array[int]:
	var found: Array[int] = []
	for kind: int in Goods.Kind.values():
		var home := Group.FOOD if kind in Goods.FOODS else Group.MATERIALS if kind in MATERIALS else Group.OTHERS
		if home == group and (kind in MATERIALS or _sim.town.can_get(kind) or _sim.town.stock.amount(kind) > 0):
			found.append(kind)
	return found


## ของที่ต้องใช้สร้างสิ่งที่เลือกอยู่
func needed() -> Dictionary[int, int]:
	if _build == null or _build.tool not in [BuildController.Tool.BUILDING, BuildController.Tool.DECOR] or _build.building_type.is_empty():
		return {}
	return BuildBar.cost_of(_build.tool, _build.building_type, _build.town)


func _press(event: InputEvent, group: int) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if group == Group.MONEY:
		money_pressed.emit()
	elif group == Group.PEOPLE:
		people_pressed.emit()
	else:
		_close()
		store_pressed.emit()


func _process(delta: float) -> void:
	_refresh()
	_follow_mouse(delta)


func _follow_mouse(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var mouse := get_global_mouse_position()
	var over := -1
	for group: int in _groups:
		if group not in [Group.PEOPLE, Group.MONEY] and _groups[group].visible and _groups[group].get_global_rect().has_point(mouse):
			over = group
	if over >= 0 and over != _open:
		_show_sheet(over)
	var is_near := over == _open or _sheet.get_global_rect().grow(SHEET_GAP).has_point(mouse)
	_away = 0.0 if is_near else _away + delta
	if _open >= 0 and _away > LINGER:
		_close()


func _show_sheet(group: int) -> void:
	_light(false)
	_open = group
	_away = 0.0
	_light(true)
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.free()
	var kinds := kinds_of(group)
	_grid.columns = clampi(kinds.size(), 1, SHEET_COLUMNS)
	for kind in kinds:
		_grid.add_child(_create_item(kind))
	_fill_sheet()
	_sheet.visible = not kinds.is_empty()


func _close() -> void:
	_light(false)
	_open = -1
	_sheet.hide()


func _light(on: bool) -> void:
	match _open:
		Group.FOOD:
			_food.light(on)
		Group.OTHERS:
			_others.light(on)
		Group.MATERIALS:
			for cell: Cell in _materials.values():
				cell.light(on)


static func _create_item(kind: int) -> VBoxContainer:
	var item := VBoxContainer.new()
	item.set_meta(&"kind", kind)
	item.custom_minimum_size.x = 70.0
	item.add_theme_constant_override(&"separation", -1)
	item.mouse_filter = Control.MOUSE_FILTER_PASS
	var icon := Kit.image(Kit.picture(Kit.GOODS[kind]), 30.0)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	item.add_child(icon)
	for text in [Kit.label("", 15), Kit.label(Goods.NAMES[kind], 12, Kit.SOFT)] as Array[Label]:
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		item.add_child(text)
	item.add_child(Kit.bar(&"green", 5.0))
	var flow := Kit.label("", 12, Kit.SOFT)
	flow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_child(flow)
	for part: Control in item.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return item


func _fill_sheet() -> void:
	var stock := _sim.town.stock
	for item: Control in _grid.get_children():
		var kind: int = item.get_meta(&"kind")
		var number: Label = item.get_child(1)
		_put(number, "%d/%d" % [stock.amount(kind), stock.capacity])
		_put(item.get_child(4), flow_text(stock.made_a_day(kind), stock.used_a_day(kind)))
		Kit.tint(number, _color_of(kind))
		var bar: ProgressBar = item.get_child(3)
		bar.value = clampf(float(stock.amount(kind)) / maxi(stock.capacity, 1), 0.0, 1.0)
		Kit.paint_bar(bar, &"red" if stock.overflow_free_space(kind) == 0 else &"brass" if stock.free_space(kind) == 0 else &"green")
		item.tooltip_text = _tip_of(kind)
	if _open < 0:
		return
	_put(_headline, _headline_of(_open))
	_sheet.reset_size()
	var under := _groups[_open].get_global_rect()
	var bar_rect := _bar.get_global_rect()
	var room := get_viewport_rect().size.x - _sheet.size.x - 8.0
	_sheet.global_position = Vector2(clampf(under.get_center().x - _sheet.size.x / 2.0, 8.0, maxf(room, 8.0)), bar_rect.end.y + SHEET_GAP)


static func flow_text(made: int, used: int) -> String:
	return "+%d  −%d" % [made, used]


func _headline_of(group: int) -> String:
	var stock := _sim.town.stock
	if group == Group.FOOD:
		var made := 0
		for kind in Goods.FOODS:
			made += stock.made_a_day(kind)
		var days := floori(_sim.counsel.food_days())
		return "%s   ได้วันละ %d กินวันละ %d" % ["พอกินอีก %d วัน" % days if days < MANY_DAYS else "พอกินอีกนาน", made, ceili(_sim.residents().size() * Needs.MEAL * Counsel.MEALS_A_DAY)]
	return "คลังเก็บได้ชนิดละ %d" % stock.capacity


## ได้มากกว่าใช้หรือไม่ นับรวมทุกชนิดในหมวด
func _way_of(kinds: Array[int]) -> int:
	var net := 0
	for kind in kinds:
		net += _sim.town.stock.made_a_day(kind) - _sim.town.stock.used_a_day(kind)
	return 0 if absi(net) <= CALM else signi(net)


## ส้มเมื่อเต็มคลัง แดงเมื่อล้นจนรับไม่ได้แล้ว
func _color_of(kind: int) -> Color:
	var stock := _sim.town.stock
	return Kit.BAD if stock.overflow_free_space(kind) == 0 else Kit.WARN if stock.free_space(kind) == 0 else Kit.INK


func _worst_of(kinds: Array[int]) -> Color:
	var worst := Kit.INK
	for kind in kinds:
		var color := _color_of(kind)
		if color == Kit.BAD or worst == Kit.INK:
			worst = color
	return worst


func _tip_of(kind: int) -> String:
	var stock := _sim.town.stock
	var market := _sim.market
	var tip := "%s %d/%d" % [Goods.NAMES[kind], stock.amount(kind), stock.capacity]
	if stock.overflow_amount(kind) > 0:
		tip += " (ล้นคลัง +%d / รับได้สูงสุด %d)" % [stock.overflow_amount(kind), stock.overflow_cap()]
	if market != null:
		tip += "\nตลาด: รับซื้อ %.2f เหรียญ/ชิ้น (×%.2f) — %s" % [market.buy_unit_price(kind), market.price_multiplier(kind), Market.QUADRANT_NAMES[market.quadrant_of(kind)]]
	if stock.overflow_free_space(kind) == 0:
		tip += "\nล้นเต็มเพดานแล้ว! สร้างคลังเพิ่มหรือขายออกเพื่อรับต่อ"
	elif stock.free_space(kind) == 0:
		tip += "\nเต็มความจุแล้ว ของส่วนเกินจะกองล้นหน้าคลังและราคารับซื้อลดลง"
	return tip


func _refresh() -> void:
	_fill_people()
	_put(_coins.number, str(_sim.trade.coins))
	var gain := _sim.trade.coins - _sim.trade.coins_at_dawn
	_coins.trend.way = 0 if absi(gain) <= CALM else signi(gain)
	_coins.tooltip_text = COINS_TIP % ("" if gain == 0 else "\nวันนี้%s %d เหรียญ" % ["เพิ่มขึ้น" if gain > 0 else "ลดลง", absi(gain)])
	var stock := _sim.town.stock
	_put(_food.number, str(stock.food()))
	var is_hungry := floori(_sim.counsel.food_days()) < FEW_DAYS
	_paint(_food, Kit.BAD if is_hungry else _worst_of(kinds_of(Group.FOOD)))
	_food.trend.way = _way_of(kinds_of(Group.FOOD))
	var cost := needed()
	for kind: int in _materials:
		_fill_material(kind, cost.get(kind, 0))
	var others := kinds_of(Group.OTHERS)
	var count := 0
	for kind in others:
		count += stock.amount(kind)
	_others.visible = count > 0
	_lines[Group.OTHERS].visible = count > 0
	_put(_others.number, str(count))
	_paint(_others, _worst_of(others))
	_others.trend.way = _way_of(others)
	if _open >= 0:
		if _open == Group.OTHERS and count == 0:
			_close()
		elif kinds_of(_open).size() != _grid.get_child_count():
			_show_sheet(_open)
		else:
			_fill_sheet()
	reset_size()


func _fill_people() -> void:
	var population := _sim.residents().size()
	var housing := _sim.migration.housing()
	_put(_people.number, str(population))
	_put(_people.rest, "/%d" % housing)
	Kit.tint(_people.number, ON_WOOD[Kit.WARN if population >= housing else Kit.INK])
	var blocker := _sim.migration.blocker(population)
	var hint := BLOCKER_TEXT[blocker]
	if blocker == Migration.Blocker.CROWDED and _sim.town.era == Eras.LAST:
		hint = "นครเต็มแล้ว อยู่ด้วยกัน %d คน" % population
	_blocker.visible = blocker != Migration.Blocker.NONE
	if _blocker.visible:
		_blocker.texture = Kit.picture(BLOCKER_PICTURES[blocker])
		# เต้นเบาๆ ให้สังเกตว่ามีเรื่องต้องทำ
		_blocker.modulate.a = 0.65 + 0.35 * sin(Time.get_ticks_msec() / 420.0)
	var heroes := _sim.villagers.filter(func(who: Villager) -> bool: return Heroes.is_hero(who)).size()
	var workers := _sim.villagers.filter(func(who: Villager) -> bool: return who.trade != -1 and not Heroes.is_hero(who)).size()
	_people.tooltip_text = "คนในเมือง %d คน มีที่อยู่ %d คน\nมีอาชีพ %d  ว่างงาน %d  ฮีโร่ %d%s\nกดเพื่อดูรายชื่อทุกคน" % [population, housing, workers, maxi(population - workers - heroes, 0), heroes, "\n" + hint if hint else ""]


func _fill_material(kind: int, need: int) -> void:
	var cell := _materials[kind]
	cell.visible = kind in MATERIALS or need > 0
	if not cell.visible:
		return
	var have := _sim.town.stock.amount(kind)
	_put(cell.number, str(have))
	_put(cell.rest, " / %d" % need if need > 0 else "")
	cell.trend.visible = need == 0
	if need > 0:
		_paint(cell, Kit.BAD if have < need else Kit.INK)
		return
	_paint(cell, _color_of(kind))
	cell.trend.way = _way_of([kind])


## สีของจำนวน และจุดเตือนที่มุมภาพ
func _paint(cell: Cell, color: Color) -> void:
	Kit.tint(cell.number, ON_WOOD[color])
	cell.dot.color = Color.TRANSPARENT if color == Kit.INK else ON_WOOD[color]


static func _put(label: Label, text: String) -> void:
	if label.text != text:
		label.text = text
