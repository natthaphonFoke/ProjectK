class_name GuidePanel
extends PanelContainer
## สอนผู้เล่นใหม่ทีละขั้นในเมืองจริง ทำสำเร็จแล้วไปขั้นต่อไปเอง ข้ามทีละขั้นหรือปิดทั้งหมดได้

signal finished

const WIDTH := 226.0
## ฉลองหลังทำสำเร็จก่อนไปขั้นต่อไป
const CHEER_SECONDS := 1.2
const LOOK_SECONDS := 1.2

## แต่ละขั้นมี text, pictures, done (ไม่มีคือกดต่อไปเอง) และ point คือการ์ดที่ชี้
var _steps: Array[Dictionary] = []
var _step := 0
var _cheer := 0.0
var _looked := 0.0
var _view_before := 0
var _progress := Kit.bar(&"brass", 5.0)
var _count: Label
var _pictures := VBoxContainer.new()
var _text := Kit.label("", 14)
var _next: Button
var _bar: BuildBar


func setup(sim: Simulation, bar: BuildBar, world: Node, person: PersonPanel) -> void:
	_bar = bar
	hide()
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_count = Kit.label("", 13, Color(1, 1, 1, 0.9))
	_next = Kit.round_button(&"next", "", _advance, 28.0)
	column.add_child(Kit.header("เริ่มสร้างเมือง", finish, "ปิดการสอน", Kit.picture(&"tile_homes"), Kit.LINE_GREEN, [_count, _next] as Array[Control]))
	column.add_child(_progress)
	var body := HBoxContainer.new()
	body.add_theme_constant_override(&"separation", 9)
	column.add_child(body)
	_pictures.alignment = BoxContainer.ALIGNMENT_CENTER
	_pictures.add_theme_constant_override(&"separation", 0)
	body.add_child(_pictures)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.x = WIDTH
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	body.add_child(_text)
	var town := sim.town
	var started := sim.residents().size()
	var camp := town.quarter.cells().size()
	var has := func(types: Array) -> bool: return town.buildings.values().any(func(b: Building) -> bool: return b.type in types)
	var zoned := func(kind: Goods.Kind) -> bool: return not sim.zones.cells_by_kind().get(kind, []).is_empty()
	_steps = [
		{"pictures": [&"compass"], "text": "เลื่อนกล้องด้วย W A S D หมุนด้วย Q E หรือลากเมาส์ขวา ซูมด้วยลูกกลิ้ง ลองดูรอบๆ ทุ่งของเรา", "done": func() -> bool:
			var view := hash(world.view_state())
			if view != _view_before:
				_looked += get_process_delta_time()
			_view_before = view
			return _looked > LOOK_SECONDS},
		{"pictures": [&"card_road_0"], "text": "กดปุ่มสร้างกลางล่างจอ แล้วกดรูปทาง (1) เลือกทางเดิน ลากบนพื้นจากหน้าศาลากลาง กด R เปลี่ยนขนาดทาง อาคารทุกหลังต้องติดทางที่ต่อถึงศาลากลาง", "point": [BuildController.Tool.ROAD, &""],
			"done": func() -> bool: return town.road_cells().size() >= 6 and town.hall_cells().any(town.has_road)},
		{"pictures": [&"tile_wood", &"card_zone_wood"], "text": "กดวงกลมรูปป่า (3) เลือกเขตตัดไม้ แล้วลากคลุมป่าใกล้ๆ ชาวบ้านจะไปตัดเอง", "point": [BuildController.Tool.ZONE_WOOD, &""],
			"done": zoned.bind(Goods.Kind.WOOD)},
		{"pictures": [&"card_zone_stone"], "text": "ทำแบบเดียวกันกับหิน เลือกเขตขุดหินแล้วลากคลุมก้อนหิน", "point": [BuildController.Tool.ZONE_STONE, &""],
			"done": zoned.bind(Goods.Kind.STONE)},
		{"pictures": [&"tile_homes", &"card_homes"], "text": "กดวงกลมรูปบ้าน (2) เลือกที่ดินให้เช่าแล้วลากข้างถนนเหมือนระบายสี ชาวบ้านจะมากางเต็นท์ จ่ายค่าเช่า แล้วเก็บเงินสร้างบ้านเอง", "point": [BuildController.Tool.HOMES, &""],
			"done": func() -> bool: return town.quarter.cells().size() > camp},
		{"pictures": [&"tile_wheat", &"card_farm", &"card_hunter"], "text": "ทุกคนต้องกิน กดวงกลมรูปทุ่งข้าว (4) สร้างไร่ หรือกระท่อมพรานใกล้ป่า", "point": [BuildController.Tool.BUILDING, BuildingTypes.FARM],
			"done": has.bind([BuildingTypes.FARM, BuildingTypes.HUNTER])},
		{"pictures": [&"people", &"welcome"], "text": "มีบ้านว่างและอาหารพอ จะมีคนมาขออยู่ด้วย อ่านนิสัยแล้วกดรับ หรือกดศาลากลาง เลือกงาน เงิน คลัง แล้วเปิด “รับคนเอง”",
			"done": func() -> bool: return sim.residents().size() > started or sim.migration.auto_accept},
		{"pictures": [&"mood_4"], "text": "กด Esc จนเก็บเครื่องมือหมด แล้วคลิกชาวบ้านสักคนเพื่อคุย กดดูประวัติเพื่อดูนิสัยและเรื่องราวของเขา", "done": person.is_visible_in_tree},
		{"pictures": [&"flag_red", &"flag_blue", &"retreat"], "text": "คืนที่ 2 อาจมีหมาป่า กด Z ปักธงบุก หรือ X ธงป้องกัน ให้คนไปรวมกัน ใครล้มยังช่วยได้ทัน กด C ให้ทุกคนหลบเข้าบ้าน"},
		{"pictures": [&"card_castle"], "text": "จากนี้ดูเป้าหมายของเมืองได้ที่มุมนี้ อยากสั่งงานเมืองให้กดที่ศาลากลาง ลืมปุ่มไหนกด F1 ขอให้เมืองนี้มีแต่เรื่องดีๆ นะ"},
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
		_text.text = "เยี่ยมเลย!"
		Kit.tint(_text, Kit.GOOD)
		_progress.value = _step + 1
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
	_progress.max_value = _steps.size()
	_progress.value = _step
	_count.text = "%d/%d" % [_step + 1, _steps.size()]
	_progress.tooltip_text = "ขั้นที่ %d จาก %d" % [_step + 1, _steps.size()]
	for child in _pictures.get_children():
		_pictures.remove_child(child)
		child.queue_free()
	for name: StringName in step.pictures:
		_pictures.add_child(Kit.image(_picture(name), 54.0 if step.pictures.size() < 3 else 40.0))
	Kit.tint(_text, Kit.INK)
	_text.text = step.text
	_next.tooltip_text = "ข้ามขั้นนี้" if step.has("done") else "เริ่มเลย" if _step == _steps.size() - 1 else "ต่อไป"
	var point: Array = step.get("point", [])
	if point.is_empty():
		_bar.point_at()
	else:
		_bar.point_at(point[0], point[1])
	reset_size.call_deferred()


static func _picture(name: StringName) -> Texture2D:
	for folder: String in ["pictures", "glyphs"]:
		var path := "res://assets/ui/%s/%s.png" % [folder, name]
		if ResourceLoader.exists(path):
			return Kit.picture(name) if folder == "pictures" else Kit.glyph(name)
	return null
