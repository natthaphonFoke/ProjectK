class_name NewTownPanel
extends PanelContainer
## เลือกแผนที่ก่อนตั้งเมืองใหม่ เห็นป่า หิน และน้ำทั้งแผนที่

signal chosen(map_seed: int, peaceful: bool)

const COLORS: Dictionary[int, Color] = {
	WorldMap.Terrain.GRASS: Color("8fae5d"), WorldMap.Terrain.FOREST: Color("3f6b43"),
	WorldMap.Terrain.ROCK: Color("a9a39a"), WorldMap.Terrain.WATER: Color("4f93a8")}
const PICTURE := 288.0

var map_seed := 0
var _size: Vector2i
var _picture := TextureRect.new()
var _facts := Label.new()
var _peace := CheckButton.new()


func setup(map_size: Vector2i) -> void:
	_size = map_size
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	var title := Label.new()
	title.text = "เลือกที่ตั้งเมือง"
	title.add_theme_font_size_override(&"font_size", 20)
	title.add_theme_color_override(&"font_color", Color("ffe08a"))
	column.add_child(title)
	_picture.custom_minimum_size = Vector2(PICTURE, PICTURE)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	column.add_child(_picture)
	_facts.add_theme_font_size_override(&"font_size", 14)
	column.add_child(_facts)
	_peace.text = "เมืองสงบ ไม่มีสัตว์ร้ายและโจร"
	_peace.focus_mode = Control.FOCUS_NONE
	column.add_child(_peace)
	var row := HBoxContainer.new()
	column.add_child(row)
	_button(row, "แผนที่อื่น", another)
	_button(row, "ปิด", hide)
	_button(row, "ตั้งเมืองที่นี่", func() -> void: chosen.emit(map_seed, _peace.button_pressed)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	visibility_changed.connect(func() -> void:
		if visible and map_seed == 0:
			another())


func another() -> void:
	show_map(MapFinder.find(_size, randi_range(1, 1000000)))


func show_map(new_seed: int) -> void:
	map_seed = new_seed
	var world := WorldMap.new(_size, map_seed)
	var picture := Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGB8)
	var counts: Array[int] = [0, 0, 0, 0]
	for cell in Town.cells_in(Rect2i(Vector2i.ZERO, _size)):
		var terrain := world.terrain_at(cell)
		counts[terrain] += 1
		# สีไม่เท่ากันเล็กน้อยให้เหมือนระบายด้วยพู่กัน
		picture.set_pixelv(cell, COLORS[terrain].darkened(fposmod(sin(cell.x * 12.9 + cell.y * 78.2) * 437.5, 1.0) * 0.12))
	picture.fill_rect(Rect2i(_size / 2 - Vector2i.ONE, Vector2i(3, 3)), Color("d8593f"))
	_picture.texture = ImageTexture.create_from_image(picture)
	var cells := _size.x * _size.y / 100.0
	_facts.text = "ป่า %d%%  หิน %d%%  น้ำ %d%%  จุดแดงคือศาลากลาง" % [counts[WorldMap.Terrain.FOREST] / cells, counts[WorldMap.Terrain.ROCK] / cells, counts[WorldMap.Terrain.WATER] / cells]


func _button(parent: Control, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size.y = 38.0
	button.pressed.connect(action)
	parent.add_child(button)
	return button
