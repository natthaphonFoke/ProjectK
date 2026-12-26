class_name VillagerPanel
extends PanelContainer
## รายชื่อชาวบ้าน ทักษะ และสิ่งที่กำลังทำ กดชื่อเพื่อดูประวัติ อีกหน้าเป็นบันทึกของเมือง

signal person_chosen(villager: Villager)

const REFRESH_SECONDS := 0.25
const MOOD_COLORS: Array[Color] = [Color("ff7a66"), Color("8fb8e8"), Color.WHITE, Color("c8e6a0"), Color("9be27a")]
const MAX_HEIGHT := 380.0

var _sim: Simulation
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _rows: Array[Array] = []
var _until_refresh := 0.0
var _log := VBoxContainer.new()
var _title := HBoxContainer.new()


func setup(sim: Simulation) -> void:
	_sim = sim
	_log.custom_minimum_size.x = 300
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var column := VBoxContainer.new()
	add_child(column)
	column.add_child(_title)
	column.add_child(_scroll)
	var pages := VBoxContainer.new()
	_scroll.add_child(pages)
	pages.add_child(_grid)
	pages.add_child(_log)
	_log.hide()
	var group := ButtonGroup.new()
	for page: Array in [["ชาวบ้าน", _grid], ["บันทึกของเมือง", _log]]:
		var button := Button.new()
		button.text = page[0]
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.button_pressed = page[1] == _grid
		button.toggled.connect(func(on: bool) -> void:
			page[1].visible = on
			_fit())
		_title.add_child(button)
	sim.chronicle.added.connect(_write)
	for entry in sim.chronicle.entries:
		_write(entry)
	_grid.columns = 8 + Skills.Kind.size()
	_grid.add_theme_constant_override(&"h_separation", 18)
	sim.villager_joined.connect(func(_villager: Villager) -> void: _rebuild())
	sim.villager_died.connect(func(_villager: Villager) -> void: _rebuild())
	sim.heroes.risen.connect(func(_villager: Villager) -> void: _rebuild())
	sim.villager_left.connect(func(_villager: Villager) -> void: _rebuild())
	_rebuild()


func _rebuild() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_rows.clear()
	_add_cell("ชื่อ")
	_add_cell("นิสัย")
	_add_cell("อารมณ์")
	_add_cell("เพื่อนสนิท")
	for skill: int in Skills.Kind.values():
		_add_cell(Skills.NAMES[skill])
	_add_cell("หิว")
	_add_cell("เหนื่อย")
	_add_cell("กำลังทำ").custom_minimum_size.x = 150
	_add_cell("เพราะ").custom_minimum_size.x = 170
	for villager in _sim.villagers:
		var row: Array[Label] = []
		var name_button := LinkButton.new()
		name_button.text = ("★ " if Heroes.is_hero(villager) else "") + villager.name
		name_button.tooltip_text = "ดูประวัติ"
		name_button.focus_mode = Control.FOCUS_NONE
		name_button.add_theme_font_size_override(&"font_size", 14)
		name_button.pressed.connect(func() -> void: person_chosen.emit(villager))
		_grid.add_child(name_button)
		# ช่องชื่อเป็นปุ่ม จึงเก็บป้ายเปล่าไว้ให้ลำดับคอลัมน์ตรง
		row.append(null)
		for column in _grid.columns - 1:
			row.append(_add_cell(""))
		row[1].text = Traits.text(villager.traits)
		row[1].tooltip_text = Traits.hint(villager.traits)
		row[1].mouse_filter = Control.MOUSE_FILTER_PASS
		row[2].mouse_filter = Control.MOUSE_FILTER_PASS
		row[3].mouse_filter = Control.MOUSE_FILTER_PASS
		_rows.append(row)
	_until_refresh = 0.0
	_fit()


func _fit() -> void:
	var page: Control = _grid if _grid.visible else _log
	_scroll.custom_minimum_size.y = minf(page.get_combined_minimum_size().y, MAX_HEIGHT)
	reset_size()


## เรื่องใหม่อยู่บนสุด
func _write(entry: Dictionary) -> void:
	var line := _add_line("วันที่ %d  %s" % [Simulation.day_at(entry.tick), Chronicle.text(entry)])
	_log.add_child(line)
	_log.move_child(line, 0)
	if _log.get_child_count() > Chronicle.MAX_ENTRIES:
		_log.get_child(-1).queue_free()
	if _log.visible:
		_fit()


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	for i in _rows.size():
		var villager := _sim.villagers[i]
		for skill: int in Skills.Kind.values():
			var label: Label = _rows[i][4 + skill]
			label.text = str(villager.skill_level(skill))
			label.modulate = Color("ffd24a") if villager.best_skill() == skill else Color.WHITE
		_show_mood(_rows[i][2], villager)
		var friends := _sim.bonds.friends_of(villager)
		_rows[i][3].text = friends[0].name if friends else "-"
		_rows[i][3].tooltip_text = bonds_text(_sim, villager)
		_show_percent(_rows[i][-4], villager.hunger, Needs.HUNGRY)
		_show_percent(_rows[i][-3], villager.tiredness, 1.0)
		_rows[i][-2].text = activity(villager)
		_rows[i][-1].text = reason_text(villager)


func _show_mood(label: Label, villager: Villager) -> void:
	label.text = Memories.level_name(villager.mood)
	label.modulate = MOOD_COLORS[Memories.LEVEL_NAMES.find(label.text)]
	label.tooltip_text = mood_text(_sim, villager)


## อารมณ์และเรื่องที่มีผลอยู่ + ทำให้ดีขึ้น - ทำให้แย่ลง
static func mood_text(sim: Simulation, villager: Villager, most := 20) -> String:
	var lines := PackedStringArray()
	for cause in sim.memories.causes(villager).slice(0, most):
		lines.append(("+ " if cause.effect > 0.0 else "- ") + cause.text)
	return "\n".join(lines)


## เพื่อนและคนที่ไม่ถูกกัน ว่างเปล่าถ้ายังไม่สนิทกับใคร
static func bonds_text(sim: Simulation, villager: Villager, most := 20) -> String:
	var lines := PackedStringArray()
	var groups := {
		"เพื่อนรัก": sim.bonds.friends_of(villager, Bonds.CLOSE),
		"เพื่อน": sim.bonds.friends_of(villager).filter(func(v: Villager) -> bool: return sim.bonds.between(villager, v) < Bonds.CLOSE),
		"ไม่ถูกกับ": sim.bonds.rivals_of(villager),
	}
	for title: String in groups:
		if groups[title]:
			var names: Array = groups[title].slice(0, most).map(func(v: Villager) -> String: return v.name)
			lines.append("%s: %s" % [title, ", ".join(names)])
	return "\n".join(lines)


## ตัวเลขเป็นสีแดงเมื่อถึงระดับ warning
static func _show_percent(label: Label, value: float, warning: float) -> void:
	label.text = "%d%%" % roundi(value * 100.0)
	label.modulate = Color("ff7a66") if value >= warning else Color.WHITE


static func activity(villager: Villager) -> String:
	match villager.task:
		Villager.Task.GO_TO_WORK:
			return "กำลังไปเก็บ" + Goods.NAMES[villager.work_kind]
		Villager.Task.GATHER:
			return "กำลังเก็บ" + Goods.NAMES[villager.work_kind]
		Villager.Task.HAUL:
			var load_text := "%s %d" % [Goods.NAMES[villager.carried_kind], villager.carried]
			return ("กำลังขน" if villager.is_walking() else "รอส่ง") + load_text
		Villager.Task.GO_TO_EAT:
			return "กำลังไปกินข้าว"
		Villager.Task.EAT:
			return "กำลังกินข้าว"
		Villager.Task.FETCH_FOOD:
			return "กำลังไปเอาอาหารมาทำหม้อรวม"
		Villager.Task.BRING_FOOD:
			return "กำลังถืออาหารไปที่ลาน"
		Villager.Task.COOK:
			return "กำลังทำอาหารให้เพื่อนบ้าน"
		Villager.Task.GO_TO_YARD:
			return "กำลังไปที่ลานกองไฟ"
		Villager.Task.GATHERED:
			return "นั่งกับเพื่อนบ้าน"
		Villager.Task.SUPPER:
			return "กินข้าวกับเพื่อนบ้าน"
		Villager.Task.GO_TO_BED:
			return "กำลังกลับไปนอน"
		Villager.Task.GO_TO_REST_SPOT:
			return "กำลังไปพักผ่อน"
		Villager.Task.GARDEN:
			return "กำลังดูแลสวนหน้าบ้าน"
		Villager.Task.FISH:
			return "กำลังตกปลา"
		Villager.Task.SIT:
			return "กำลังนั่งเล่นริมน้ำพุ" if villager.work_building else "กำลังนั่งเล่นบนม้านั่ง"
		Villager.Task.GO_TO_BUILD:
			return "กำลังไปช่วยก่อสร้าง"
		Villager.Task.BUILD:
			return "กำลังก่อสร้าง"
		Villager.Task.LEAVE:
			return "กำลังย้ายออกจากหมู่บ้าน"
		Villager.Task.SET_OUT:
			return "กำลังออกเดินทางไกล"
		Villager.Task.GO_TO_FESTIVAL:
			return "กำลังไปงานเทศกาล"
		Villager.Task.CELEBRATE:
			return "กำลังสนุกในงานเทศกาล"
		Villager.Task.WATCH:
			return "กำลังเฝ้ายาม"
		Villager.Task.PATROL:
			return "กำลังลาดตระเวน"
		Villager.Task.GO_TO_TRAIN:
			return "กำลังไปลานฝึก"
		Villager.Task.TRAIN:
			return "กำลังฝึกฝีมือ"
		Villager.Task.TEACH:
			return "กำลังสอนชาวบ้าน"
		Villager.Task.LEARN:
			return "กำลังเรียนกับฮีโร่"
		Villager.Task.FETCH_INPUT:
			return "กำลังไปเบิกของมาทำ" + Goods.NAMES[villager.work_kind]
		Villager.Task.CARRY_INPUT:
			return "กำลังขน%sไปทำ%s" % [Goods.NAMES[villager.carried_kind], Goods.NAMES[villager.work_kind]]
		Villager.Task.CRAFT:
			return "กำลังทำ" + Goods.NAMES[villager.work_kind]
		Villager.Task.GO_TO_TAVERN:
			return "กำลังไปโรงเตี๊ยม"
		Villager.Task.DRINK:
			return "นั่งดื่มและคุยที่โรงเตี๊ยม"
		Villager.Task.FIGHT:
			return "กำลังสู้"
		Villager.Task.MUSTER:
			return "ยืนประจำที่ธง"
		Villager.Task.FLEE:
			return "กำลังหนีกลับบ้าน"
		Villager.Task.HIDE:
			return "หลบอยู่ในบ้าน"
		Villager.Task.DOWN:
			return "บาดเจ็บสาหัส มีคนกำลังหามกลับบ้าน" if villager.partner else "บาดเจ็บสาหัส รอคนมาช่วย"
		Villager.Task.GO_TO_RESCUE:
			return "กำลังไปช่วยคนเจ็บ"
		Villager.Task.CARRY:
			return "กำลังหามคนเจ็บกลับบ้าน"
		Villager.Task.RECOVER:
			return "นอนพักรักษาตัว"
		Villager.Task.SLEEP:
			return "หลับอยู่" if villager.indoors else "หลับอยู่กลางแจ้ง"
	return "กำลังเดินเล่น" if villager.is_walking() else "ยืนพัก"


## เหตุผลที่ทำสิ่งนั้นอยู่ ว่างเปล่าถ้ายังไม่เคยเลือกงาน
static func reason_text(villager: Villager) -> String:
	if villager.task in [Villager.Task.GO_TO_EAT, Villager.Task.EAT]:
		return "หิว"
	if villager.task == Villager.Task.GO_TO_BED:
		return "เหนื่อยจนทำงานต่อไม่ไหว" if villager.tiredness >= 1.0 else "ดึกแล้ว"
	if villager.task == Villager.Task.SLEEP:
		return "" if villager.indoors else "ไปไม่ถึงบ้าน"
	if villager.task in Battle.TASKS or villager.task in Heroes.TASKS:
		return ""
	if villager.task in Festival.TASKS:
		return ""
	if villager.task == Villager.Task.LEAVE:
		return "ทุกข์ใจมานานเกินไป"
	if villager.task == Villager.Task.WATCH:
		return "กล้าหาญ" if Traits.Kind.BRAVE in villager.traits else "ถึงเวรเฝ้ายาม"
	if villager.task in Neighbors.TASKS:
		return "หิว" if villager.hunger >= Needs.HUNGRY else "อยากพบเพื่อนบ้าน"
	if villager.task == Villager.Task.HAUL and not villager.is_walking():
		return "คลังเต็มหรือไม่มีทางไป"
	var goods := Goods.NAMES[villager.work_kind]
	match villager.reason:
		Villager.Reason.ONLY_JOB:
			return "เป็นงานเดียวที่มี"
		Villager.Reason.FAMINE:
			return "อาหารไม่พอทั้งหมู่บ้าน"
		Villager.Reason.NEEDED:
			return goods + "ขาดกว่าอย่างอื่น"
		Villager.Reason.SKILLED:
			return "ถนัดงานนี้"
		Villager.Reason.NEAR:
			return "อยู่ใกล้"
		Villager.Reason.BUILDING:
			return "มีอาคารที่ยังสร้างไม่เสร็จ"
		Villager.Reason.NO_JOBS:
			return "ไม่มีงานให้ทำ"
		Villager.Reason.STOCK_FULL:
			return "ของถึงเป้าแล้ว"
	return ""


func _add_cell(text: String) -> Label:
	var label := _add_line(text)
	_grid.add_child(label)
	return label


static func _add_line(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 14)
	return label
