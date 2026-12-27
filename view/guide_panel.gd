class_name GuidePanel
extends PanelContainer
## สอนผู้เล่นใหม่ทีละขั้นในเมืองจริง ทำสำเร็จแล้วไปขั้นต่อไปเอง ข้ามทีละขั้นหรือปิดทั้งหมดได้

signal finished

const WIDTH := 262.0
## ฉลองหลังทำสำเร็จก่อนไปขั้นต่อไป
const CHEER_SECONDS := 1.2
const LOOK_SECONDS := 1.2

## แต่ละขั้นมี text, done (null คือกดต่อไปเอง) และ point คือปุ่มที่ชี้
var _steps: Array[Dictionary] = []
var _step := 0
var _cheer := 0.0
var _looked := 0.0
var _view_before := 0
var _title := Label.new()
var _text := Label.new()
var _next := Button.new()
var _bar: BuildBar


func setup(sim: Simulation, bar: BuildBar, world: Node, person: PersonPanel) -> void:
	_bar = bar
	hide()
	var column := VBoxContainer.new()
	add_child(column)
	_title.add_theme_font_size_override(&"font_size", 15)
	_title.add_theme_color_override(&"font_color", Color("ffe08a"))
	column.add_child(_title)
	_text.add_theme_font_size_override(&"font_size", 14)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH
	column.add_child(_text)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	column.add_child(row)
	var close := Button.new()
	close.text = "ปิดการสอน"
	close.pressed.connect(finish)
	_next.pressed.connect(_advance)
	for button: Button in [close, _next]:
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", 13)
		row.add_child(button)
	var town := sim.town
	var started := sim.residents().size()
	var has := func(types: Array) -> bool: return town.buildings.values().any(func(b: Building) -> bool: return b.type in types)
	var zoned := func(kind: Goods.Kind) -> bool: return not sim.zones.cells_by_kind().get(kind, []).is_empty()
	_steps = [
		{"text": "เลื่อนกล้องด้วย W A S D หมุนด้วย Q E หรือลากเมาส์ขวา ซูมด้วยลูกกลิ้ง ลองดูรอบๆ ทุ่งของเรา", "done": func() -> bool:
			var view := hash(world.view_state())
			if view != _view_before:
				_looked += get_process_delta_time()
			_view_before = view
			return _looked > LOOK_SECONDS},
		{"text": "กด \"ทางเดิน\" แล้วลากบนพื้นจากหน้าศาลากลาง กด R เลือกทางดิน ทางกรวด หรือถนนหิน อาคารทุกหลังต้องติดทางที่ต่อถึงศาลากลาง", "point": [BuildController.Tool.ROAD, &""],
			"done": func() -> bool: return town.road_cells().size() >= 6 and town.hall_cells().any(town.has_road)},
		{"text": "เปิดหมวด \"ไม้และหิน\" กด \"เขตตัดไม้\" แล้วลากคลุมป่าใกล้ๆ ชาวบ้านจะไปตัดเอง", "point": [BuildController.Tool.ZONE_WOOD, &""],
			"done": zoned.bind(Goods.Kind.WOOD)},
		{"text": "ทำแบบเดียวกันกับหิน กด \"เขตขุดหิน\" แล้วลากคลุมก้อนหิน", "point": [BuildController.Tool.ZONE_STONE, &""],
			"done": zoned.bind(Goods.Kind.STONE)},
		{"text": "กด \"ระบายบ้าน\" แล้วลากข้างถนนเหมือนระบายสี บ้านจะขึ้นเองตามรูปที่ระบาย ยิ่งกว้างบ้านยิ่งใหญ่", "point": [BuildController.Tool.HOMES, &""],
			"done": has.bind([BuildingTypes.COTTAGE])},
		{"text": "ทุกคนต้องกิน สร้างไร่ หรือกระท่อมพรานใกล้ป่า", "point": [BuildController.Tool.BUILDING, BuildingTypes.FARM],
			"done": has.bind([BuildingTypes.FARM, BuildingTypes.HUNTER])},
		{"text": "มีบ้านว่างและอาหารพอ จะมีคนมาขออยู่ด้วย อ่านนิสัยแล้วกดรับ หรือเปิด \"รับคนอัตโนมัติ\" มุมขวาบน",
			"done": func() -> bool: return sim.residents().size() > started or sim.migration.auto_accept},
		{"text": "ยกเลิกเครื่องมือด้วย Esc แล้วคลิกชาวบ้านสักคน ดูนิสัย ความสุข และเรื่องราวของเขา", "done": person.is_visible_in_tree},
		{"text": "คืนที่ 2 อาจมีหมาป่า กด Z ปักธงบุก หรือ X ธงป้องกัน ให้คนไปรวมกัน ใครล้มยังช่วยได้ทัน กด C เพื่อเก็บธง"},
		{"text": "จากนี้ดูเป้าหมายของเมืองได้ที่มุมนี้ ลืมปุ่มไหนกด F1 ขอให้เมืองนี้มีแต่เรื่องดีๆ นะ"},
	]


func start() -> void:
	_step = 0
	_looked = 0.0
	_view_before = 0
	show()
	_show_step()


func finish() -> void:
	hide()
	_bar.point_at()
	Settings.write("game", "guide_done", true)
	finished.emit()


func _process(delta: float) -> void:
	if not visible:
		return
	if _cheer > 0.0:
		_cheer -= delta
		if _cheer <= 0.0:
			_advance()
	elif _steps[_step].has("done") and _steps[_step].done.call():
		_cheer = CHEER_SECONDS
		_title.text = "✓ เยี่ยมเลย"
		_title.modulate = Color("9be27a")
		_bar.point_at()


func _advance() -> void:
	_cheer = 0.0
	_step += 1
	if _step >= _steps.size():
		finish()
	else:
		_show_step()


func _show_step() -> void:
	var step := _steps[_step]
	_title.modulate = Color.WHITE
	_title.text = "เริ่มต้น %d/%d" % [_step + 1, _steps.size()]
	_text.text = step.text
	_next.text = "ข้ามขั้นนี้" if step.has("done") else "เริ่มเลย" if _step == _steps.size() - 1 else "ต่อไป"
	var point: Array = step.get("point", [])
	if point.is_empty():
		_bar.point_at()
	else:
		_bar.point_at(point[0], point[1])
	reset_size.call_deferred()
