class_name GoalPanel
extends PanelContainer
## เป้าหมายของยุคนี้: ปกติเป็นป้ายเล็ก บอกว่าจะโตเป็นอะไรและทำแล้วกี่ข้อ กดแล้วกางเป็นใบที่บอกว่าต้องมีอะไร ขาดเท่าไร และได้อะไร

## ผู้เล่นกด "ดูวิธี" ของข้อนี้ id คือ id ใน Eras.goals()
signal help_wanted(id: StringName)

const REFRESH_SECONDS := 0.4
const WIDE := 330.0
const PICTURES: Dictionary[StringName, StringName] = {
	&"people": &"people", &"tavern": &"ale", &"tools": &"tools", &"homes": &"tile_homes", &"coins": &"coin", &"castle": &"card_castle", &"build": &"card_castle", &"siege": &"card_watchtower",
	&"tents": &"tile_homes", &"store": &"card_storehouse", &"woodcutter": &"card_woodcutter", &"food": &"meat", &"wood": &"wood", &"stone": &"stone"}
## ภาพของแต่ละยุค
const ERA_PICTURES: Array[StringName] = [&"card_farm", &"tile_homes", &"card_castle"]
## ข้อที่มีเครื่องมือให้ไปหยิบได้เลย
const HELPED: Array[StringName] = [&"people", &"tavern", &"homes", &"tools", &"castle", &"tents", &"store", &"woodcutter", &"wood", &"stone"]
const NEW_THINGS := 5
const TICK := Vector2(26, 5)
const TICKS_WIDE := 116.0

var _sim: Simulation
var _badge := Button.new()
var _to := Kit.image(null, 38.0)
var _name := Kit.title("", 16)
var _small := Kit.label("", 12, Kit.SOFT)
var _ticks := HBoxContainer.new()
var _sheet := PanelContainer.new()
var _head := Kit.title("", 16)
var _left := Kit.label("", 13)
var _rows := VBoxContainer.new()
var _go: Button
var _spend := Kit.label("", 12, Kit.SOFT)
var _news := HBoxContainer.new()
var _news_box := PanelContainer.new()
var _news_era := -1
var _open := false
## ซ่อนไว้ระหว่างสอนผู้เล่นใหม่
var muted := false:
	set(on):
		muted = on
		_refresh()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	add_theme_stylebox_override(&"panel", StyleBoxEmpty.new())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_build_badge()
	column.add_child(_badge)
	_build_sheet()
	column.add_child(_sheet)
	sim.town.changed.connect(_refresh)
	sim.eras.won.connect(_refresh)
	_refresh()


func _build_badge() -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		var box := Kit.patch(Color(Kit.PAPER, 0.97) if state == &"normal" else Color("fff8e2"), 14, 9, 4)
		box.shadow_size = 8
		box.shadow_color = Color(0.05, 0.10, 0.14, 0.20)
		_badge.add_theme_stylebox_override(state, box)
	_badge.focus_mode = Control.FOCUS_NONE
	_badge.size_flags_horizontal = Control.SIZE_SHRINK_END
	_badge.custom_minimum_size = Vector2(184, 58)
	_badge.pressed.connect(func() -> void:
		_open = not _open
		_refresh())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10.0
	row.offset_right = -10.0
	row.add_theme_constant_override(&"separation", 9)
	_badge.add_child(row)
	row.add_child(_to)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -4)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(words)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.add_theme_color_override(&"font_color", Kit.LINE_BLUE)
	words.add_child(_name)
	words.add_child(_small)
	_ticks.add_theme_constant_override(&"separation", 4)
	var room := MarginContainer.new()
	room.add_theme_constant_override(&"margin_top", 5)
	room.add_child(_ticks)
	words.add_child(room)
	for part: Control in [row, _to, words, _name, _small, room, _ticks]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_sheet() -> void:
	_sheet.theme_type_variation = &"TicketPanel"
	_sheet.custom_minimum_size.x = WIDE
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	_sheet.add_child(column)
	var top := Kit.band(Kit.LINE_BLUE, 0.0, 0.0, 12)
	column.add_child(top)
	var room := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right"]:
		room.add_theme_constant_override(side, 12)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		room.add_theme_constant_override(side, 5)
	top.add_child(room)
	var line := HBoxContainer.new()
	room.add_child(line)
	_head.add_theme_color_override(&"font_color", Color.WHITE)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(_head)
	_left.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.85))
	line.add_child(_left)
	_rows.add_theme_constant_override(&"separation", 0)
	column.add_child(_rows)
	_go = Kit.button("", Kit.glyph(&"star"), func() -> void: _sim.eras.advance(), 16)
	var end := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_right", &"margin_top", &"margin_bottom"]:
		end.add_theme_constant_override(side, 8)
	var last := VBoxContainer.new()
	last.add_child(_go)
	_spend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	last.add_child(_spend)
	end.add_child(last)
	column.add_child(end)
	var under := Kit.patch(Color("eaf1f9"), 0, 12, 5)
	under.corner_radius_bottom_left = 12
	under.corner_radius_bottom_right = 12
	_news_box.add_theme_stylebox_override(&"panel", under)
	_news.add_theme_constant_override(&"separation", 5)
	_news_box.add_child(_news)
	column.add_child(_news_box)


## เปลี่ยนโหมดแล้วหุบใบ เหลือแต่ป้าย
func fold() -> void:
	_open = false
	_refresh()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	if _sim == null:
		return
	var era := _sim.town.era
	var goals := _sim.eras.goals()
	visible = not goals.is_empty() and not muted
	if not visible:
		return
	var is_last := era >= Eras.LAST
	var next := 0 if _sim.town.is_camp else mini(era + 1, Eras.LAST)
	var done := goals.filter(func(goal: Dictionary) -> bool: return goal.have >= goal.need).size()
	var is_ready := _sim.eras.can_advance()
	_to.texture = Kit.picture(ERA_PICTURES[next])
	_name.text = "เป้าหมายของนคร" if is_last else "เป็น%sได้แล้ว!" % Eras.NAMES[next] if is_ready else "%s → %s" % [_sim.eras.stage_name(), Eras.NAMES[next]]
	_small.text = "กดเพื่อประกาศ" if is_ready else "ทำแล้ว %d จาก %d ข้อ" % [done, goals.size()]
	_badge.self_modulate = Color("ffe08a").lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)) if is_ready else Color.WHITE
	_badge.tooltip_text = "กดเพื่อหุบ" if _open else "กดเพื่อดูว่าต้องมีอะไรบ้าง และจะได้อะไร"
	_badge.custom_minimum_size.x = maxf(184.0, _name.get_minimum_size().x + 74.0)
	while _ticks.get_child_count() < goals.size():
		var tick := Panel.new()
		tick.custom_minimum_size = TICK
		tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ticks.add_child(tick)
	for i in _ticks.get_child_count():
		var tick: Panel = _ticks.get_child(i)
		tick.visible = i < goals.size()
		# หลายข้อขีดสั้นลง แถวกว้างเท่าเดิม
		tick.custom_minimum_size.x = minf(TICK.x, (TICKS_WIDE - 4.0 * (goals.size() - 1)) / goals.size())
		tick.add_theme_stylebox_override(&"panel", Kit.patch(Kit.LINE_GREEN if i < done else Color("dfe3e8"), 3))
	_sheet.visible = _open
	if _open:
		_fill_sheet(goals, done, is_last, next, is_ready)
	reset_size()


func _fill_sheet(goals: Array[Dictionary], done: int, is_last: bool, next: int, is_ready: bool) -> void:
	_head.text = "ความฝันของนคร" if is_last else "จะเป็น%sได้ ต้องมี" % Eras.NAMES[next]
	_left.text = "ครบแล้ว" if done == goals.size() else "เหลืออีก %d ข้อ" % (goals.size() - done)
	while _rows.get_child_count() < goals.size():
		_rows.add_child(_create_row())
	for i in _rows.get_child_count():
		_rows.get_child(i).visible = i < goals.size()
		if i < goals.size():
			_fill(_rows.get_child(i) as PanelContainer, goals[i])
	_go.get_parent().get_parent().visible = is_ready
	if is_ready:
		_go.text = "ประกาศเป็น%s" % Eras.NAMES[next]
		_spend.text = "ทุกคนจะช่วยกันสร้างศาลาไม้ ใช้ %s" % Goods.describe(BuildingLevels.raise_cost(BuildingTypes.TOWN_HALL, BuildingLevels.CAMP, BuildingLevels.VILLAGE)) if next == 0 else "ใช้เงินของเมือง %d เหรียญ%s" % [Eras.COINS[next], " และเครื่องมือ %d ชิ้น" % Eras.TOOLS[next] if Eras.TOOLS[next] > 0 else ""]
	var fresh: Array = BuildingTypes.BUILDABLE.filter(func(type: StringName) -> bool:
		return (BuildingLevels.first(type) == BuildingLevels.VILLAGE and type != BuildingTypes.COTTAGE if next == 0 else BuildingTypes.ERAS.get(type, 0) == next) and not (type == BuildingTypes.CASTLE and _sim.eras.is_endless))
	_news_box.visible = not is_last and not fresh.is_empty()
	if not _news_box.visible or _news_era == next:
		return
	_news_era = next
	for child in _news.get_children():
		_news.remove_child(child)
		child.free()
	_news.add_child(Kit.label("เป็น%sแล้วสร้างได้" % Eras.NAMES[next], 13))
	for type: StringName in fresh.slice(0, NEW_THINGS):
		var picture := Kit.image(Kit.picture("card_" + type), 24.0)
		picture.tooltip_text = BuildingTypes.NAMES[type]
		_news.add_child(picture)
	if fresh.size() > NEW_THINGS:
		var more := Kit.label("และอื่นๆ", 13)
		more.tooltip_text = "\n".join(fresh.slice(NEW_THINGS).map(func(type: StringName) -> String: return BuildingTypes.NAMES[type]))
		more.mouse_filter = Control.MOUSE_FILTER_PASS
		_news.add_child(more)


func _create_row() -> PanelContainer:
	var box := Kit.patch(Color.TRANSPARENT, 0, 12, 6)
	box.border_width_bottom = 1
	box.border_color = Kit.EDGE
	var cell := PanelContainer.new()
	cell.add_theme_stylebox_override(&"panel", box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 10)
	cell.add_child(line)
	line.add_child(Kit.image(null, 30.0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(column)
	var words := HBoxContainer.new()
	column.add_child(words)
	var text := Kit.label("", 15)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(text)
	words.add_child(Kit.label("", 12, Kit.SOFT))
	column.add_child(Kit.bar(&"brass", 5.0))
	var help := Kit.button("ดูวิธี", null, func() -> void: help_wanted.emit(cell.get_meta(&"id")), 13)
	help.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(help)
	return cell


static func _fill(cell: PanelContainer, goal: Dictionary) -> void:
	cell.set_meta(&"id", goal.id)
	var is_done: bool = goal.have >= goal.need
	var line := cell.get_child(0)
	(line.get_child(0) as TextureRect).texture = Kit.picture(PICTURES[goal.id])
	var column := line.get_child(1)
	var text: Label = column.get_child(0).get_child(0)
	text.text = _say(goal)
	Kit.tint(text, Kit.GOOD if is_done else Kit.INK)
	var state: Label = column.get_child(0).get_child(1)
	state.text = "ครบแล้ว" if is_done else "%d%%" % goal.have if goal.id == &"build" else "ยังไม่มี" if goal.need == 1 else "%d / %d ขาดอีก %d" % [goal.have, goal.need, goal.need - goal.have]
	var bar: ProgressBar = column.get_child(1)
	bar.value = float(goal.have) / goal.need
	Kit.paint_bar(bar, &"green" if is_done else &"brass")
	(line.get_child(2) as Button).visible = not is_done and goal.id in HELPED


## เป้าหมายเป็นประโยค
static func _say(goal: Dictionary) -> String:
	match goal.id:
		&"people":
			return "มีคน %d คน" % goal.need
		&"tavern":
			return "มีโรงเตี๊ยม 1 หลัง"
		&"homes":
			return "มี%s %d หลัง" % [goal.text, goal.need]
		&"tools":
			return "มีเครื่องมือ %d ชิ้น" % goal.need
		&"coins":
			return "มีเงิน %d" % goal.need
	return goal.text
