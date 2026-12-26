class_name GoalPanel
extends PanelContainer
## เป้าหมายของยุคนี้ บอกผู้เล่นว่าต้องทำอะไรต่อ และปุ่มประกาศขึ้นยุคใหม่เมื่อพร้อม

const REFRESH_SECONDS := 0.4
const DONE := Color("9be27a")

var _sim: Simulation
var _title := Button.new()
var _rows := GridContainer.new()
var _go := Button.new()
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
	column.add_theme_constant_override(&"separation", 4)
	add_child(column)
	_title.focus_mode = Control.FOCUS_NONE
	_title.flat = true
	_title.add_theme_font_size_override(&"font_size", 15)
	_title.add_theme_color_override(&"font_color", Color("ffe08a"))
	_title.tooltip_text = "คลิกเพื่อย่อหรือขยาย"
	_title.pressed.connect(func() -> void:
		_open = not _open
		_refresh())
	column.add_child(_title)
	_rows.columns = 2
	_rows.add_theme_constant_override(&"h_separation", 18)
	column.add_child(_rows)
	_go.focus_mode = Control.FOCUS_NONE
	_go.custom_minimum_size.y = 34.0
	_go.pressed.connect(func() -> void: sim.eras.advance())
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
	_title.text = "%s %s" % ["▾" if _open else "▸", "เป้าหมายของนคร" if is_last else "จาก%s สู่%s" % [Eras.NAMES[era], Eras.NAMES[era + 1]]]
	_rows.visible = _open
	while _rows.get_child_count() < goals.size() * 2:
		var label := Label.new()
		label.add_theme_font_size_override(&"font_size", 14)
		_rows.add_child(label)
	for i in _rows.get_child_count():
		var label: Label = _rows.get_child(i)
		label.visible = i < goals.size() * 2
		if not label.visible:
			continue
		var goal := goals[i / 2]
		var is_done: bool = goal.have >= goal.need
		label.text = ("✓ " if is_done else "- ") + goal.text if i % 2 == 0 else "%d/%d" % [mini(goal.have, goal.need), goal.need]
		label.modulate = DONE if is_done else Color.WHITE
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL if i % 2 == 0 else Control.SIZE_SHRINK_END
	_go.visible = _sim.eras.can_advance()
	if _go.visible:
		_go.text = "ประกาศเป็น%s!" % Eras.NAMES[era + 1]
		_go.tooltip_text = "ใช้ %d เหรียญ แล้วสร้างอาคารใหม่ได้" % Eras.COINS[era + 1]
		_go.modulate = Color("ffe08a").lerp(Color.WHITE, 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0))
	reset_size()
