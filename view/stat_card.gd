class_name StatCard
extends VBoxContainer
## การ์ดค่าพลัง: ป้ายบอกจุดเด่น และแถบสั้นสี่แถบกับเกรด C B A S ไม่มีตัวเลขให้อ่าน รายละเอียดอยู่ตอนชี้

const ICONS: Array[StringName] = [&"swords", &"shield", &"vigor", &"agility"]
const COLORS: Array[StringName] = [&"red", &"blue", &"green", &"brass"]
const GRADE_COLORS: Dictionary[String, Color] = {"C": Kit.SOFT, "B": Kit.BLUE, "A": Kit.GOOD, "S": Color("d0791a")}

var _badges := HFlowContainer.new()
var _bars: Array[ProgressBar] = []
var _grades: Array[Label] = []
var _rows: Array[HBoxContainer] = []


func _init() -> void:
	add_theme_constant_override(&"separation", 5)
	_badges.add_theme_constant_override(&"h_separation", 5)
	_badges.add_theme_constant_override(&"v_separation", 3)
	add_child(_badges)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 2)
	add_child(grid)
	for side: int in Prowess.Power.values():
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(row)
		_rows.append(row)
		row.add_child(Kit.image(Kit.glyph(ICONS[side]), 18.0))
		var name := Kit.label(Prowess.NAMES[side], 13)
		name.custom_minimum_size.x = 42.0
		row.add_child(name)
		var bar := Kit.bar(COLORS[side], 8.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(bar)
		_bars.append(bar)
		var mark := grade_label()
		row.add_child(mark)
		_grades.append(mark)
		for part: Control in row.get_children():
			part.mouse_filter = Control.MOUSE_FILTER_IGNORE


## hints คือรายละเอียดของแต่ละแถบตอนชี้ ตาม Prowess.Power
func show_person(who: Villager, hints: Array[String]) -> void:
	for side: int in Prowess.Power.values():
		var value := Prowess.score(who, side as Prowess.Power)
		_bars[side].value = maxf(value, 0.04)
		show_grade(_grades[side], value)
		_rows[side].tooltip_text = hints[side]
	for child in _badges.get_children():
		_badges.remove_child(child)
		child.free()
	var best := Prowess.best_side(who)
	_badges.add_child(badge(Prowess.style(who), Kit.glyph(ICONS[best]) if best != -1 else null, Kit.BARS[COLORS[best]] if best != -1 else Color("9aa3ad")))
	var skill := who.best_skill()
	if skill != -1:
		_badges.add_child(badge("ถนัด%s" % Skills.NAMES[skill], Kit.picture(Kit.SKILLS[skill]), Color("a98b5d")))
	if Prowess.titles(who) > 0:
		_badges.add_child(badge("MVP %d" % Prowess.titles(who), Kit.glyph(&"star"), Color("d0791a")))


static func grade_label(size := 16) -> Label:
	var made := Kit.title("", size)
	made.custom_minimum_size.x = 15.0
	return made


static func show_grade(label: Label, value: float) -> void:
	label.text = Prowess.grade(value)
	Kit.tint(label, GRADE_COLORS[label.text])


## ป้ายเล็กพื้นสีจาง ตัวหนังสือเข้ม
static func badge(text: String, symbol: Texture2D, color: Color, size := 12) -> PanelContainer:
	var made := PanelContainer.new()
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := Kit.patch(Color(color, 0.2), 8, 6, 0)
	made.add_theme_stylebox_override(&"panel", box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override(&"separation", 3)
	made.add_child(row)
	if symbol:
		var icon := Kit.image(symbol, size + 4.0)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
	row.add_child(Kit.label(text, size, color.darkened(0.45)))
	return made
