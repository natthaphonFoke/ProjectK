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
	var shade := TextureRect.new()
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color(0.07, 0.06, 0.09, 0.82), Color(0.07, 0.06, 0.09, 0.0)])
	fade.fill_to = Vector2(1.0, 0.0)
	shade.texture = fade
	shade.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 620.0
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(shade)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	column.grow_vertical = Control.GROW_DIRECTION_BOTH
	column.offset_left = 72.0
	column.add_theme_constant_override(&"separation", 12)
	_root.add_child(column)
	var title := Label.new()
	title.text = NAME
	title.add_theme_font_size_override(&"font_size", 68)
	title.add_theme_color_override(&"font_color", Color("ffe9b8"))
	title.add_theme_color_override(&"font_shadow_color", Color(0, 0, 0, 0.5))
	title.add_theme_constant_override(&"shadow_offset_y", 4)
	column.add_child(title)
	var line := Label.new()
	line.text = LINE
	column.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 18.0
	column.add_child(gap)
	if has_town:
		_add(column, "เล่นต่อ", continue_requested.emit)
	_add(column, "เมืองใหม่", _open.bind(new_town))
	_add(column, "โหลดเมือง", _open.bind(saves))
	_add(column, "ตั้งค่า", _open.bind(settings))
	_add(column, "ออกจากเกม", quit_requested.emit)
	for panel: PanelContainer in [new_town, saves, settings]:
		panel.set_anchors_preset(Control.PRESET_CENTER)
		panel.offset_left = 150.0
		panel.offset_right = 150.0
		panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		panel.hide()
		_root.add_child(panel)
	new_town.setup(map_size)
	new_town.chosen.connect(new_town_requested.emit)
	saves.setup(false)
	saves.load_requested.connect(load_requested.emit)


func _open(panel: PanelContainer) -> void:
	for other: PanelContainer in [new_town, saves, settings]:
		other.visible = other == panel and not panel.visible


## ปุ่มลัดของเมืองยังไม่ทำงานที่หน้านี้
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.physical_keycode != KEY_F11:
		get_viewport().set_input_as_handled()


func _add(parent: Control, text: String, action: Callable) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(250, 46)
	button.add_theme_font_size_override(&"font_size", 20)
	button.pressed.connect(action)
	parent.add_child(button)
	buttons.append(button)
