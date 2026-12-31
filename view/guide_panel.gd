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
var _seen := 0.0
var _view_before := 0
var _progress := Kit.bar(&"brass", 5.0)
var _count: Label
var _pictures := VBoxContainer.new()
var _text := Kit.label("", 14)
var _next: Button
var _bar: BuildBar


func setup(sim: Simulation, bar: BuildBar, world: Node, person: PersonPanel, build: BuildController) -> void:
	_bar = bar
	hide()
	theme_type_variation = &"WindowPanel"
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	add_child(column)
	_count = Kit.label("", 13, Color(1, 1, 1, 0.9))
	_next = Kit.round_button(&"next", "", _advance, 28.0)
	column.add_child(Kit.header("หัวหน้าหมู่บ้านแนะนำ", finish, "ปิดการสอน", Kit.picture(&"tile_homes"), Kit.LINE_GREEN, [_count, _next] as Array[Control]))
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
	var words := VBoxContainer.new()
	words.add_child(_text)
	body.add_child(words)
	var skip := LinkButton.new()
	skip.text = "ข้ามการสอนทั้งหมด"
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override(&"font_size", 12)
	skip.add_theme_color_override(&"font_color", Kit.SOFT)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.pressed.connect(finish)
	words.add_child(skip)
	var town := sim.town
	var started := sim.residents().size()
	var camp := town.quarter.cells().size()
	var has := func(types: Array) -> bool: return town.buildings.values().any(func(b: Building) -> bool: return b.type in types)
	_steps = [
		{"pictures": [&"compass"], "text": "เลื่อนกล้องด้วย W A S D หมุนด้วย Q E หรือลากเมาส์ขวา ซูมด้วยลูกกลิ้ง ลองดูรอบๆ ทุ่งของเรา", "done": func() -> bool:
			var view := hash(world.view_state())
			if view != _view_before:
				_looked += get_process_delta_time()
			_view_before = view
			return _looked > LOOK_SECONDS},
		{"pictures": [&"card_road_0"], "text": "กดปุ่มสร้างกลางล่างจอ แล้วกดรูปทาง (1) เลือกทางเดิน ลากบนพื้นจากหน้าศาลากลาง กด R เปลี่ยนขนาดทาง อาคารทุกหลังต้องติดทางที่ต่อถึงศาลากลาง", "point": [BuildController.Tool.ROAD, &""],
			"done": func() -> bool: return town.road_cells().size() >= 6 and town.hall_cells().any(town.has_road)},
		{"pictures": [&"tile_wood", &"card_woodcutter"], "text": "กดวงกลมรูปป่า (3) วางโรงตัดไม้ ติดป่าดีเพราะขนใกล้ ชิดบ้านไม่ดีเพราะเสียงดัง ดูเครื่องหมายถูกและระวังที่มุมจอก่อนวาง", "point": [BuildController.Tool.BUILDING, BuildingTypes.WOODCUTTER],
			"done": has.bind([BuildingTypes.WOODCUTTER, BuildingTypes.QUARRY])},
		{"pictures": [&"tile_homes", &"card_homes"], "text": "กดวงกลมรูปบ้าน (2) เลือกที่ดินให้เช่า แล้วระบายข้างถนน ใกล้น้ำดี ใกล้โรงงานไม่ดี ชาวบ้านจะสร้างบ้านเอง", "point": [BuildController.Tool.HOMES, &""],
			"done": func() -> bool: return town.quarter.cells().size() > camp},
		{"pictures": [&"tile_wheat", &"card_farm", &"card_hunter"], "text": "ทุกคนต้องกิน กดวงกลมรูปทุ่งข้าว (4) สร้างไร่บนพื้นที่ขึ้นสีจะได้ผลมากกว่า หน้าหนาวไร่พักดิน ตุนอาหารไว้ก่อน", "point": [BuildController.Tool.BUILDING, BuildingTypes.FARM],
			"done": has.bind([BuildingTypes.FARM, BuildingTypes.HUNTER])},
		{"pictures": [&"look", &"card_smithy"], "text": "กด Esc เก็บเครื่องมือ แล้วชี้ที่อาคารสักหลัง มุมจอจะบอกว่ามันทำอะไร วางตรงไหนดี และควรเลี่ยงอะไร",
			"done": func() -> bool:
				var pointed := town.building_at(world.hovered_cell()) if bar.is_free() else null
				_seen += get_process_delta_time() if pointed != null else 0.0
				return _seen > LOOK_SECONDS},
		{"pictures": [&"compass", &"alert"], "text": "โรงงานมีควันลอยตามลม กดที่ศาลากลาง แล้วเปิด “อากาศและน้ำ” ดูว่าควันกับน้ำเสียไปทางไหน บ้านควรอยู่ห่างจากตรงนั้น",
			"done": func() -> bool: return build.shows_air},
		{"pictures": [&"people", &"welcome"], "text": "มีบ้านว่างและอาหารพอ จะมีคนมาขออยู่ด้วย อ่านนิสัยแล้วกดรับ หรือกดศาลากลาง เลือกงาน เงิน คลัง แล้วเปิด “รับคนเอง”",
			"done": func() -> bool: return sim.residents().size() > started or sim.migration.auto_accept},
		{"pictures": [&"mood_4"], "text": "คลิกชาวบ้านสักคนเพื่อคุย กดดูประวัติเพื่อดูนิสัยและเรื่องราวของเขา", "done": person.is_visible_in_tree},
		{"pictures": [&"flag_red", &"flag_blue", &"retreat"], "text": "คืนที่ 2 อาจมีหมาป่า กด Z ปักจุดบุก หรือ X จุดป้องกัน ให้คนไปรวมกัน ใครล้มยังช่วยได้ทัน กด C ให้ทุกคนหลบเข้าบ้าน"},
		{"pictures": [&"card_castle"], "text": "จากนี้ดูเป้าหมายของเมืองได้ที่มุมนี้ อยากสั่งงานเมืองให้กดที่ศาลากลาง ลืมปุ่มไหนกด F1 ขอให้เมืองนี้มีแต่เรื่องดีๆ นะ"},
	]


func start() -> void:
	_step = 0
	_looked = 0.0
	_seen = 0.0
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
