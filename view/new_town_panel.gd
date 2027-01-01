class_name NewTownPanel
extends PanelContainer
## เริ่มเมืองใหม่ ชาวบ้านหยุดตั้งค่ายที่ไหนเลือกไม่ได้ เห็นแค่รอบค่าย ที่เหลืออยู่ในหมอก

signal chosen(map_seed: int, level: Raids.Level)

const COLORS: Dictionary[int, Color] = {
	WorldMap.Terrain.GRASS: Color("8fae5d"), WorldMap.Terrain.FOREST: Color("3f6b43"),
	WorldMap.Terrain.ROCK: Color("a9a39a"), WorldMap.Terrain.WATER: Color("4f93a8"),
	WorldMap.Terrain.CLIFF: Color("75695f"), WorldMap.Terrain.SLOPE: Color("a5a765"), WorldMap.Terrain.PEAK: Color("a7a6ad")}
## สีของแต่ละโซนในรูปและในคำอธิบายใต้รูป
const ZONES: Dictionary[int, Color] = {
	Biomes.Kind.SNOW: Color("e6edf1"), Biomes.Kind.PLATEAU: Color("cdb76a"), Biomes.Kind.FOREST: Color("56895a"),
	Biomes.Kind.PLAIN: Color("9cc263"), Biomes.Kind.WETLAND: Color("7ba68c"), Biomes.Kind.LAKE: Color("4f93a8")}
## โซนที่เล็กกว่าเท่านี้ส่วนไม่บอก
const LEAST := 0.01
const SNOW := Color("f4f7fa")
const BRIDGE := Color("b98a57")
## เนินสูงขึ้นหนึ่งชั้นสีสว่างขึ้นเท่านี้
const LIGHTER := 0.11
const PICTURE := 288.0
const FOG := Color("c9d2dc")
## เห็นรอบค่ายแค่นี้ เท่ากับหมอกที่เปิดตอนเริ่มเกม
const SEEN := float(FogOfWar.START_RADIUS)

var map_seed := 0
var _size: Vector2i
var _picture := TextureRect.new()
var _facts := HBoxContainer.new()
var _place := Kit.title("", 18)
var _level := LevelPicker.new()
var _start: Button
## เธรดที่กำลังปั้นโลกใบใหญ่ ปกติว่าง
var _maker: Thread


func setup(map_size: Vector2i) -> void:
	_size = map_size
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	column.add_child(Kit.header("แผนที่ใหม่" if SimpleTown.is_chosen else "ชาวบ้านมาถึงที่นี่", hide, "ปิด", Kit.picture(&"tile_land"), Kit.LINE_GREEN))
	var frame := PanelContainer.new()
	frame.theme_type_variation = &"CardPanel"
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(frame)
	_picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_picture.tooltip_text = ("จุดแดงคือศาลากลาง" if SimpleTown.has_hall else "") if SimpleTown.is_chosen else "จุดแดงคือที่ตั้งค่าย ที่เหลือยังอยู่ในหมอก ต้องส่งคนไปสำรวจ"
	frame.add_child(_picture)
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_place)
	_facts.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(_facts)
	column.add_child(_level)
	_level.visible = not SimpleTown.is_chosen
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 8)
	column.add_child(row)
	var start := Kit.button("เริ่มสร้างเมือง" if SimpleTown.is_chosen else "เริ่มตั้งค่าย", Kit.glyph(&"flag_red"), func() -> void: chosen.emit(map_seed, _level.level), 17)
	_start = start
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(start)
	for button: Button in row.get_children():
		button.custom_minimum_size.y = 40.0
	visibility_changed.connect(func() -> void:
		# เมืองที่เลือกวางเอง เปิดหน้านี้แต่ละครั้งได้แผนที่ใหม่
		if visible and (map_seed == 0 or SimpleTown.is_chosen):
			another())


func another() -> void:
	if WorldMap.is_wide(_size):
		_find_wide()
		return
	show_map(MapFinder.find(_size, randi_range(1, 1000000), true, true), MapFinder.found)


## โลกใบใหญ่ปั้นและวาดในเธรด หน้าจอไม่ค้าง
func _find_wide() -> void:
	if _maker:
		return
	_start.disabled = true
	_picture.modulate.a = 0.35
	_place.text = "กำลังวาดแผนที่..."
	for child in _facts.get_children():
		child.hide()
	_maker = Thread.new()
	_maker.start(func() -> Array:
		var found := MapFinder.find(_size, randi_range(1, 1000000), true, true)
		return [found, _draw_wide(MapFinder.found)])
	while _maker.is_alive():
		await get_tree().process_frame
	var made: Array = _maker.wait_to_finish()
	_maker = null
	map_seed = made[0]
	_picture.texture = ImageTexture.create_from_image(made[1])
	_picture.modulate.a = 1.0
	_place.text = "ที่ราบ%s" % MapFinder.found.place_name()
	for child in _facts.get_children():
		_facts.remove_child(child)
		child.queue_free()
	_show_zones(MapFinder.found)
	_start.disabled = false


func _exit_tree() -> void:
	if _maker and _maker.is_started():
		_maker.wait_to_finish()


## สองช่องต่อจุดก็ละเอียดเกินขนาดรูปแล้ว
const WIDE_STEP := 2


func _draw_wide(world: WorldMap) -> Image:
	var picture := Image.create_empty(_size.x / WIDE_STEP, _size.y / WIDE_STEP, false, Image.FORMAT_RGB8)
	for y in picture.get_height():
		for x in picture.get_width():
			picture.set_pixel(x, y, _color_at(world, Vector2i(x, y) * WIDE_STEP))
	return picture


## สีไม่เท่ากันเล็กน้อยให้เหมือนระบายด้วยพู่กัน
func _color_at(world: WorldMap, cell: Vector2i) -> Color:
	var terrain := world.terrain_at(cell)
	var level := world.level_at(cell)
	var color := COLORS[terrain]
	if world.has_zones() and terrain in [WorldMap.Terrain.GRASS, WorldMap.Terrain.FOREST, WorldMap.Terrain.SLOPE]:
		color = ZONES[world.zone_at(cell)].darkened(0.28 if terrain == WorldMap.Terrain.FOREST else 0.0)
	if terrain == WorldMap.Terrain.PEAK:
		color = color.lerp(SNOW, clampf((level - 4) / 4.0, 0.0, 1.0))
	elif terrain != WorldMap.Terrain.WATER:
		color = color.lightened(level * LIGHTER)
	return color.darkened(fposmod(sin(cell.x * 12.9 + cell.y * 78.2) * 437.5, 1.0) * 0.12)


func show_map(new_seed: int, world: WorldMap = null) -> void:
	map_seed = new_seed
	if world == null:
		world = WorldMap.new(_size, map_seed, true, true)
	var picture := Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGB8)
	var counts: Array[int] = []
	counts.resize(WorldMap.Terrain.size())
	counts.fill(0)
	var high := 0
	var seen := 0
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _size)):
		var far := Vector2(cell).distance_to(world.middle())
		if far > SEEN and not SimpleTown.is_chosen:
			picture.set_pixelv(cell, FOG.darkened(fposmod(sin(cell.x * 12.9 + cell.y * 78.2) * 437.5, 1.0) * 0.05))
			continue
		seen += 1
		var terrain := world.terrain_at(cell)
		counts[terrain] += 1
		if terrain != WorldMap.Terrain.PEAK and terrain != WorldMap.Terrain.WATER:
			high += int(world.level_at(cell) > 0)
		picture.set_pixelv(cell, _color_at(world, cell))
	for bridge in world.old_bridges if not SimpleTown.is_chosen else []:
		for cell: Vector2i in bridge:
			if Vector2(cell).distance_to(world.middle()) <= SEEN:
				picture.set_pixelv(cell, BRIDGE)
	if not SimpleTown.is_chosen or SimpleTown.has_hall:
		picture.fill_rect(Rect2i(world.heart - Vector2i.ONE, Vector2i(3, 3)), Color("d8593f"))
	_picture.texture = ImageTexture.create_from_image(picture)
	_place.text = "ที่ราบ%s" % world.place_name()
	var cells := seen / 100.0
	for child in _facts.get_children():
		_facts.remove_child(child)
		child.queue_free()
	if world.has_zones():
		_show_zones(world)
		return
	for fact: Array in [[&"tile_wood", counts[WorldMap.Terrain.FOREST], "ป่า"], [&"stone", counts[WorldMap.Terrain.ROCK], "หิน"],
			[&"tile_water", counts[WorldMap.Terrain.WATER], "น้ำ"], [&"tile_land", high, "ที่สูง"]]:
		var icon := Kit.image(Kit.picture(fact[0]), 34.0)
		icon.tooltip_text = fact[2]
		_facts.add_child(icon)
		_facts.add_child(Kit.label("%d%%" % (fact[1] / cells), 15))


## สีในรูปคือโซนอะไร เรียงจากสูงลงต่ำ
func _show_zones(world: WorldMap) -> void:
	var counts: Dictionary[int, int] = {}
	# โลกใบใหญ่นับเป็นตัวอย่าง พอบอกสัดส่วน
	var step := 8 if world.is_vast() else 1
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _size / step)):
		var zone := world.zone_at(cell * step)
		counts[zone] = counts.get(zone, 0) + 1
	var table := GridContainer.new()
	table.columns = 3
	table.add_theme_constant_override(&"h_separation", 18)
	_facts.add_child(table)
	for zone in ZONES:
		if counts.get(zone, 0) * step * step < LEAST * _size.x * _size.y:
			continue
		var row := HBoxContainer.new()
		var dab := Panel.new()
		var look := StyleBoxFlat.new()
		look.bg_color = ZONES[zone]
		look.set_corner_radius_all(7)
		look.set_border_width_all(1)
		look.border_color = ZONES[zone].darkened(0.3)
		dab.add_theme_stylebox_override(&"panel", look)
		dab.custom_minimum_size = Vector2(14, 14)
		dab.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dab)
		row.add_child(Kit.label(Biomes.NAMES[zone], 15))
		table.add_child(row)
