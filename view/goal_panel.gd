class_name GoalPanel
extends PanelContainer
## เป้าหมายของยุคนี้เป็นภาพกับแถบ บอกผู้เล่นว่าต้องทำอะไรต่อ และปุ่มประกาศขึ้นยุคใหม่เมื่อพร้อม

const REFRESH_SECONDS := 0.4
const PICTURES: Dictionary[StringName, StringName] = {
	&"people": &"people", &"tavern": &"ale", &"tools": &"tools", &"homes": &"tile_homes", &"coins": &"coin", &"castle": &"card_castle", &"build": &"card_castle", &"siege": &"card_watchtower"}
## ภาพของแต่ละยุค
const ERA_PICTURES: Array[StringName] = [&"card_farm", &"tile_homes", &"card_castle"]

var _sim: Simulation
var _title := Button.new()
var _from := Kit.image(null, 30.0)
var _to := Kit.image(null, 30.0)
var _arrow := Kit.image(Kit.glyph(&"arrow"), 16.0)
var _rows := VBoxContainer.new()
var _go: Button
var _open := true
## ซ่อนไว้ระหว่างสอนผู้เล่นใหม่
var muted := false:
	set(on):
		muted = on
		_refresh()
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 3)
	add_child(column)
	_title.theme_type_variation = &"PlainButton"
	_title.focus_mode = Control.FOCUS_NONE
	_title.custom_minimum_size = Vector2(158.0, 32.0)
	_title.pressed.connect(func() -> void:
		_open = not _open
		_refresh())
	column.add_child(_title)
	var eras := HBoxContainer.new()
	eras.set_anchors_preset(Control.PRESET_FULL_RECT)
	eras.alignment = BoxContainer.ALIGNMENT_CENTER
	eras.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(eras)
	for part: Control in [_from, _arrow, _to]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eras.add_child(part)
	_rows.add_theme_constant_override(&"separation", 3)
	column.add_child(_rows)
	_go = Kit.button("", Kit.glyph(&"star"), func() -> void: sim.eras.advance(), 15)
	column.add_child(_go)
	sim.town.changed.connect(_refresh)
	sim.eras.won.connect(_refresh)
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
	_from.texture = Kit.picture(ERA_PICTURES[era])
	_from.visible = not is_last
	_arrow.visible = not is_last
	_to.texture = Kit.picture(ERA_PICTURES[mini(era + 1, Eras.LAST)])
	_title.tooltip_text = "%s\nกดเพื่อย่อหรือขยาย" % ("เป้าหมายของนคร" if is_last else "จาก%s สู่%s" % [Eras.NAMES[era], Eras.NAMES[era + 1]])
	_rows.visible = _open
	while _rows.get_child_count() < goals.size():
		_rows.add_child(_create_row())
	for i in _rows.get_child_count():
		var row: HBoxContainer = _rows.get_child(i)
		row.visible = i < goals.size()
		if row.visible:
			_fill(row, goals[i])
	_go.visible = _sim.eras.can_advance()
	if _go.visible:
		_go.text = "เป็น%s!" % Eras.NAMES[era + 1]
		_go.tooltip_text = "ประกาศเป็น%s\nใช้ %d เหรียญ แล้วสร้างอาคารใหม่ได้" % [Eras.NAMES[era + 1], Eras.COINS[era + 1]]
		_go.self_modulate = Color("ffe08a").lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0))
	reset_size()


static func _create_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(Kit.image(null, 26.0))
	var bar := Kit.bar(&"brass", 11.0)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(bar)
	var number := Kit.label("", 13)
	number.custom_minimum_size.x = 52.0
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(number)
	for part: Control in row.get_children():
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


static func _fill(row: HBoxContainer, goal: Dictionary) -> void:
	var is_done: bool = goal.have >= goal.need
	(row.get_child(0) as TextureRect).texture = Kit.picture(PICTURES[goal.id])
	var bar: ProgressBar = row.get_child(1)
	bar.value = float(goal.have) / goal.need
	Kit.paint_bar(bar, &"green" if is_done else &"brass")
	var number: Label = row.get_child(2)
	number.text = "%d/%d" % [mini(goal.have, goal.need), goal.need]
	Kit.tint(number, Kit.GOOD if is_done else Kit.INK)
	row.tooltip_text = "%s %s" % [goal.text, number.text]
