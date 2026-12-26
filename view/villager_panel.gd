class_name VillagerPanel
extends PanelContainer
## รายชื่อชาวบ้าน ทักษะ และสิ่งที่กำลังทำ

const REFRESH_SECONDS := 0.25
const MAX_HEIGHT := 380.0

var _sim: Simulation
var _scroll := ScrollContainer.new()
var _grid := GridContainer.new()
var _rows: Array[Array] = []
var _until_refresh := 0.0


func setup(sim: Simulation) -> void:
	_sim = sim
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	_grid.columns = 4 + Skills.Kind.size()
	_grid.add_theme_constant_override(&"h_separation", 18)
	_scroll.add_child(_grid)
	sim.villager_joined.connect(func(_villager: Villager) -> void: _rebuild())
	sim.villager_died.connect(func(_villager: Villager) -> void: _rebuild())
	_rebuild()


func _rebuild() -> void:
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	_rows.clear()
	_add_cell("ชื่อ")
	for skill: int in Skills.Kind.values():
		_add_cell(Skills.NAMES[skill])
	_add_cell("หิว")
	_add_cell("กำลังทำ").custom_minimum_size.x = 150
	_add_cell("เพราะ").custom_minimum_size.x = 170
	for villager in _sim.villagers:
		var row: Array[Label] = []
		for column in _grid.columns:
			row.append(_add_cell(""))
		row[0].text = villager.name
		_rows.append(row)
	_scroll.custom_minimum_size.y = minf(_grid.get_combined_minimum_size().y, MAX_HEIGHT)
	_until_refresh = 0.0


func _process(delta: float) -> void:
	_until_refresh -= delta
	if not visible or _until_refresh > 0.0:
		return
	_until_refresh = REFRESH_SECONDS
	for i in _rows.size():
		var villager := _sim.villagers[i]
		for skill: int in Skills.Kind.values():
			var label: Label = _rows[i][1 + skill]
			label.text = str(villager.skill_level(skill))
			label.modulate = Color("ffd24a") if villager.best_skill() == skill else Color.WHITE
		_rows[i][-3].text = "%d%%" % roundi(villager.hunger * 100.0)
		_rows[i][-3].modulate = Color("ff7a66") if villager.hunger >= Needs.HUNGRY else Color.WHITE
		_rows[i][-2].text = activity(villager)
		_rows[i][-1].text = reason_text(villager)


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
	return "กำลังเดินเล่น" if villager.is_walking() else "ยืนพัก"


## เหตุผลที่ทำสิ่งนั้นอยู่ ว่างเปล่าถ้ายังไม่เคยเลือกงาน
static func reason_text(villager: Villager) -> String:
	if villager.task in [Villager.Task.GO_TO_EAT, Villager.Task.EAT]:
		return "หิว"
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
		Villager.Reason.NO_JOBS:
			return "ไม่มีงานให้ทำ"
		Villager.Reason.STOCK_FULL:
			return "ของถึงเป้าแล้ว"
	return ""


func _add_cell(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override(&"font_size", 14)
	_grid.add_child(label)
	return label
