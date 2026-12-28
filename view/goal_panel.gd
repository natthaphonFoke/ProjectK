class_name GoalPanel
extends PanelContainer
## เป้าหมายของยุคนี้เป็นตั๋วใบเล็ก หัวบอกว่าจะเป็นอะไร ช่องละเป้าหมาย และปุ่มประกาศขึ้นยุคใหม่เมื่อพร้อม

const REFRESH_SECONDS := 0.4
const CELL := Vector2(96, 42)
const PICTURES: Dictionary[StringName, StringName] = {
	&"people": &"people", &"tavern": &"ale", &"tools": &"tools", &"homes": &"tile_homes", &"coins": &"coin", &"castle": &"card_castle", &"build": &"card_castle", &"siege": &"card_watchtower"}
## ภาพของแต่ละยุค
const ERA_PICTURES: Array[StringName] = [&"card_farm", &"tile_homes", &"card_castle"]

var _sim: Simulation
var _title := Button.new()
var _to: TextureRect
var _name := Kit.title("", 17)
var _small := Kit.label("", 12)
var _rows := GridContainer.new()
var _go: Button
var _open := true
## กว้างเท่านี้ตอนย่อเหลือแต่หัว
const FOLDED := 140.0
## ซ่อนไว้ระหว่างสอนผู้เล่นใหม่
var muted := false:
	set(on):
		muted = on
		_refresh()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	theme_type_variation = &"TicketPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	var top := Kit.band(Kit.LINE_BLUE, 0.0, 0.0, 12)
	top.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(top)
	_title.theme_type_variation = &"PlainButton"
	_title.focus_mode = Control.FOCUS_NONE
	_title.custom_minimum_size = Vector2(CELL.x * 2.0, 33.0)
	_title.pressed.connect(func() -> void:
		_open = not _open
		_refresh())
	top.add_child(_title)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8.0
	row.offset_top = 4.0
	row.offset_right = -8.0
	row.add_theme_constant_override(&"separation", 7)
	_title.add_child(row)
	var place := Kit.crest(null, 40.0, 26.0)
	_to = place.get_child(0)
	row.add_child(place)
	_name.add_theme_color_override(&"font_color", Color.WHITE)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_name)
	_small.add_theme_color_override(&"font_color", Color(1, 1, 1, 0.8))
	row.add_child(_small)
	for part: Control in [row, place, _name, _small]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rows.columns = 2
	_rows.add_theme_constant_override(&"h_separation", 0)
	_rows.add_theme_constant_override(&"v_separation", 0)
	column.add_child(_rows)
	_go = Kit.button("", Kit.glyph(&"star"), func() -> void: sim.eras.advance(), 15)
	column.add_child(_go)
	sim.town.changed.connect(_refresh)
	sim.eras.won.connect(_refresh)
	_refresh()


## ย่อเหลือหัวตั๋วเมื่อชมเมือง กดที่หัวเพื่อกางเองได้
func fold(on: bool) -> void:
	_open = not on
	_refresh()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if _until_refresh <= 0.0:
		_refresh()


func _refresh() -> void:
	_until_refresh = REFRESH_SECONDS
	var era := _sim.town.era
	var goals := _sim.eras.goals()
	visible = not goals.is_empty() and not muted
	if not visible:
		return
	var is_last := era >= Eras.LAST
	_to.texture = Kit.picture(ERA_PICTURES[mini(era + 1, Eras.LAST)])
	_name.text = "นคร" if is_last else "สู่%s" % Eras.NAMES[era + 1]
	_small.text = "%d/%d" % [goals.filter(func(goal: Dictionary) -> bool: return goal.have >= goal.need).size(), goals.size()]
	_title.tooltip_text = "%s\nกดเพื่อย่อหรือขยาย" % ("เป้าหมายของนคร" if is_last else "จาก%s สู่%s" % [Eras.NAMES[era], Eras.NAMES[era + 1]])
	_rows.visible = _open
	_title.custom_minimum_size.x = CELL.x * 2.0 if _open else FOLDED
	while _rows.get_child_count() < goals.size():
		_rows.add_child(_create_row(_rows.get_child_count() % 2 == 0))
	for i in _rows.get_child_count():
		var row: PanelContainer = _rows.get_child(i)
		row.visible = i < goals.size()
		if row.visible:
			_fill(row, goals[i])
	_go.visible = _sim.eras.can_advance()
	if _go.visible:
		_go.text = "เป็น%s!" % Eras.NAMES[era + 1]
		_go.tooltip_text = "ประกาศเป็น%s\nใช้ %d เหรียญ แล้วสร้างอาคารใหม่ได้" % [Eras.NAMES[era + 1], Eras.COINS[era + 1]]
		_go.self_modulate = Color("ffe08a").lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0))
	reset_size()


static func _create_row(is_left: bool) -> PanelContainer:
	var cell := Kit.cell(is_left)
	cell.custom_minimum_size = CELL
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 2)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_child(column)
	var line := HBoxContainer.new()
	line.add_theme_constant_override(&"separation", 4)
	column.add_child(line)
	line.add_child(Kit.image(null, 24.0))
	var have := Kit.title("", 17)
	have.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	have.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(have)
	var need := Kit.label("", 11, Kit.SOFT)
	need.size_flags_vertical = Control.SIZE_SHRINK_END
	line.add_child(need)
	column.add_child(Kit.bar(&"brass", 5.0))
	for part: Control in [column, line] + line.get_children() + column.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cell


static func _fill(cell: PanelContainer, goal: Dictionary) -> void:
	var is_done: bool = goal.have >= goal.need
	var column := cell.get_child(0)
	var line := column.get_child(0)
	(line.get_child(0) as TextureRect).texture = Kit.picture(PICTURES[goal.id])
	var bar: ProgressBar = column.get_child(1)
	bar.value = float(goal.have) / goal.need
	Kit.paint_bar(bar, &"green" if is_done else &"brass")
	var have: Label = line.get_child(1)
	have.text = str(mini(goal.have, goal.need))
	have.add_theme_color_override(&"font_color", Kit.GOOD if is_done else Kit.INK)
	(line.get_child(2) as Label).text = "/%d" % goal.need
	cell.tooltip_text = "%s %d/%d" % [goal.text, mini(goal.have, goal.need), goal.need]
