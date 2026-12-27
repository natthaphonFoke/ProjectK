class_name TitleScreen
extends CanvasLayer
## หน้าแรกของเกม ข้างหลังคือเมืองล่าสุดของผู้เล่น กล้องหมุนช้าๆ

signal continue_requested
signal new_town_requested(map_seed: int, level: Raids.Level)
signal load_requested(path: String)
signal quit_requested

const NAME := "ProjectK"
const LINE := "เมืองเล็กที่ทุกคนมีเรื่องของตัวเอง"

var buttons: Array[Button] = []
var new_town := NewTownPanel.new()
var saves := SaveMenu.new()
var settings := SettingsPanel.new()
var _root := Control.new()


func setup(map_size: Vector2i, has_town: bool) -> void:
	layer = 5
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var board := PanelContainer.new()
	board.theme_type_variation = &"WindowPanel"
	board.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	board.grow_vertical = Control.GROW_DIRECTION_BOTH
	board.offset_left = 64.0
	board.offset_top = 46.0
	board.offset_bottom = 46.0
	_root.add_child(board)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 0)
	column.custom_minimum_size.x = 264.0
	board.add_child(column)
	# ป้ายชื่อเกม ปราสาทตั้งพ้นขอบบนของป้าย
	var head := Kit.band(Kit.LINE_BLUE, Kit.WINDOW_ACROSS, Kit.WINDOW_DOWN, Kit.WINDOW_ROUND)
	column.add_child(head)
	var words := VBoxContainer.new()
	words.add_theme_constant_override(&"separation", -8)
	head.add_child(words)
	var gap := Control.new()
	gap.custom_minimum_size.y = 84.0
	words.add_child(gap)
	var castle := Kit.image(Kit.picture(&"scene_castle"), 0.0)
	castle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	castle.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	castle.offset_left = -112.0
	castle.offset_right = 112.0
	castle.offset_top = -196.0
	castle.offset_bottom = 8.0
	gap.add_child(castle)
	var name := Kit.title(NAME, 46)
	name.add_theme_color_override(&"font_color", Color.WHITE)
	words.add_child(name)
	var line := Kit.label(LINE, 14, Color(1, 1, 1, 0.88))
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.add_child(line)
	if has_town:
		_add(column, &"play", "เล่นต่อ", continue_requested.emit)
	_add(column, &"flag", "เมืองใหม่", _open.bind(new_town))
	_add(column, &"save", "โหลดเมือง", _open.bind(saves))
	_add(column, &"settings", "ตั้งค่า", _open.bind(settings))
	_add(column, &"leave", "ออกจากเกม", quit_requested.emit)
	for panel: PanelContainer in [new_town, saves, settings]:
		panel.theme_type_variation = &"WindowPanel"
		panel.set_anchors_preset(Control.PRESET_CENTER)
		panel.offset_left = 190.0
		panel.offset_right = 190.0
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		panel.hide()
		_root.add_child(panel)
	new_town.setup(map_size)
	new_town.chosen.connect(new_town_requested.emit)
	saves.setup(false)
	saves.load_requested.connect(load_requested.emit)
	settings.closed.connect(settings.hide)


func _open(panel: PanelContainer) -> void:
	for other: PanelContainer in [new_town, saves, settings]:
		other.visible = other == panel and not panel.visible


## ปุ่มลัดของเมืองยังไม่ทำงานที่หน้านี้
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode != KEY_F11:
		get_viewport().set_input_as_handled()


func _add(parent: Control, symbol: StringName, text: String, action: Callable) -> void:
	var button := Kit.button(text, Kit.glyph(symbol), action, 18)
	button.theme_type_variation = &"CellButton"
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size.y = 46.0
	parent.add_child(button)
	buttons.append(button)
