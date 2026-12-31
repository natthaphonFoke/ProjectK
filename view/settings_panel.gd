class_name SettingsPanel
extends PanelContainer
## ความดังของเสียงทั้งหมดและเพลง เต็มจอ และแนวภาพ จำค่าไว้ข้ามการเปิดเกม

signal painted_chosen(on: bool)
signal closed

const DEFAULT_VOLUME := 0.7
const SHARPNESS: Array[String] = ["ปกติ", "คมชัด", "คมชัดสุด"]
const DEFAULT_SHARPNESS := 1
## วาดฉากใหญ่กว่าจอกี่เท่าแล้วย่อลงมา ขอบของเล็กๆ จึงเนียน
const DETAIL: Array[float] = [1.0, 1.5, 2.0]
## ความสูงของฉากที่วาด ไม่เกินนี้แม้จอละเอียดมาก
const MOST_LINES := 2880.0

## ปุ่มกับตัวหนังสือโตตามจอแค่บางส่วน จอ 24 และ 27 นิ้วจึงเห็นเมืองมากขึ้น จอเล็กไม่ย่อจนอ่านไม่ออก
const SIZES: Array[String] = ["เล็ก", "พอดี", "ใหญ่"]
const DEFAULT_SIZE := 1
## ตรงกับ NameTags.Show
const TAGS: Array[String] = ["ปิด", "ฮีโร่", "ทุกคน"]
const SHARES: Array[float] = [0.68, 0.80, 1.0]
const LEAST_SCALE := 1.0

## เปิดหรือปิดการซ่อนปุ่มตอนนั่งชมเมือง
signal fade_chosen(on: bool)

## แนวภาพเลือกได้เฉพาะตัวเกม 3D และเมื่ออยู่ในเมือง
var can_choose_look := false:
	set(on):
		can_choose_look = on
		_painted.visible = on
var _slider := HSlider.new()
var _music := HSlider.new()
var _full := CheckButton.new()
var _painted := CheckButton.new()
var _fade := CheckButton.new()
var _signs := CheckButton.new()
var _sharpness: Array[Button] = []
var _sizes: Array[Button] = []
var _tags: Array[Button] = []


func _ready() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 10)
	add_child(column)
	column.add_child(Kit.header("ตั้งค่า", closed.emit, "ปิด", Kit.glyph(&"settings"), Kit.LINE_SLATE))
	_add_slider(column, _slider, &"sound", "เสียงทั้งหมด", "volume", DEFAULT_VOLUME, apply_volume)
	_add_slider(column, _music, &"music", "เพลง", "music", Music.DEFAULT_VOLUME, Music.set_volume)
	_sharpness = _add_choices(column, &"look", "ความคมของภาพ", SHARPNESS, "sharpness", _show_sharpness)
	_sizes = _add_choices(column, &"screen", "ขนาดปุ่ม", SIZES, "size", _show_size)
	_tags = _add_choices(column, &"people", "ชื่อบนหัว", TAGS, "names", _show_tags)
	_show_tags()
	get_tree().root.size_changed.connect(_show_size)
	get_tree().root.size_changed.connect(_show_sharpness)
	_show_size()
	_show_sharpness()
	_fade.text = "ซ่อนปุ่มเองตอนนั่งชมเมือง"
	_fade.icon = Kit.picture(&"mode_view")
	_fade.focus_mode = Control.FOCUS_NONE
	_fade.set_pressed_no_signal(Settings.read("view", "fade_idle", true))
	_fade.toggled.connect(func(on: bool) -> void:
		Settings.write("view", "fade_idle", on)
		fade_chosen.emit(on))
	_full.text = "เต็มจอ (F11)"
	_full.icon = Kit.glyph(&"screen")
	_full.focus_mode = Control.FOCUS_NONE
	_full.toggled.connect(set_full_screen)
	column.add_child(_full)
	_painted.text = "ภาพแนวภาพวาด"
	_painted.icon = Kit.picture(&"tile_decor")
	column.add_child(_fade)
	_signs.text = "ตราบอกชนิดบนอาคาร"
	_signs.icon = Kit.glyph(&"home")
	_signs.focus_mode = Control.FOCUS_NONE
	BuildingSign.is_shown = Settings.read("view", "signs", true)
	_signs.set_pressed_no_signal(BuildingSign.is_shown)
	_signs.toggled.connect(func(on: bool) -> void:
		Settings.write("view", "signs", on)
		BuildingSign.is_shown = on)
	column.add_child(_signs)
	for button: CheckButton in [_full, _painted, _fade, _signs]:
		button.add_theme_constant_override(&"icon_max_width", 28)
		button.add_theme_constant_override(&"h_separation", 10)
	_painted.focus_mode = Control.FOCUS_NONE
	_painted.set_pressed_no_signal(Look.painted)
	_painted.toggled.connect(painted_chosen.emit)
	_painted.visible = can_choose_look
	column.add_child(_painted)
	visibility_changed.connect(_show_state)
	_show_state()


static func _add_row(column: Control, symbol: StringName, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 10)
	column.add_child(row)
	row.add_child(Kit.image(Kit.glyph(symbol), 26.0))
	var label := Kit.label(title)
	label.custom_minimum_size.x = 118.0
	row.add_child(label)
	return row


static func _add_slider(column: Control, slider: HSlider, symbol: StringName, title: String, key: String, start: float, apply: Callable) -> void:
	var row := _add_row(column, symbol, title)
	slider.max_value = 1.0
	slider.step = 0.05
	slider.custom_minimum_size = Vector2(180, 24)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	slider.value = Settings.read("sound", key, start)
	apply.call(slider.value)
	slider.value_changed.connect(apply)
	slider.drag_ended.connect(func(_changed: bool) -> void: Settings.write("sound", key, slider.value))


static func apply_volume(volume: float) -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, volume <= 0.0)


static func apply_sharpness(screen: Viewport, level: int) -> void:
	var lines := maxf(screen.get_visible_rect().size.y * screen.get_final_transform().get_scale().y, 1.0)
	screen.scaling_3d_scale = clampf(MOST_LINES / lines, 1.0, DETAIL[level])


## ปุ่มเลือกหนึ่งอย่างจากหลายอย่าง จำไว้ในหมวด view
static func _add_choices(column: Control, symbol: StringName, title: String, names: Array[String], key: String, show_it: Callable) -> Array[Button]:
	var row := _add_row(column, symbol, title)
	var made: Array[Button] = []
	for i in names.size():
		var button := Button.new()
		button.text = names[i]
		button.toggle_mode = true
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func() -> void:
			Settings.write("view", key, i)
			show_it.call())
		row.add_child(button)
		made.append(button)
	return made


## ขยายหน้าจอเท่าไรเทียบกับที่ออกแบบไว้ (1280x720)
static func scale_for(window: Vector2, share: float) -> float:
	var full := minf(window.x / 1280.0, window.y / 720.0)
	return maxf(full * share, minf(full, LEAST_SCALE)) / maxf(full, 0.01)


func _show_tags() -> void:
	var who := clampi(Settings.read("view", "names", NameTags.Show.EVERYONE), 0, TAGS.size() - 1)
	for i in _tags.size():
		_tags[i].set_pressed_no_signal(i == who)
	NameTags.show_who = who as NameTags.Show


func _show_size() -> void:
	var size_index := clampi(Settings.read("view", "size", DEFAULT_SIZE), 0, SIZES.size() - 1)
	for i in _sizes.size():
		_sizes[i].set_pressed_no_signal(i == size_index)
	var root := get_tree().root
	var wanted := scale_for(root.size, SHARES[size_index])
	if absf(root.content_scale_factor - wanted) > 0.001:
		root.content_scale_factor = wanted


func _show_sharpness() -> void:
	var level := clampi(Settings.read("view", "sharpness", DEFAULT_SHARPNESS), 0, SHARPNESS.size() - 1)
	for i in _sharpness.size():
		_sharpness[i].set_pressed_no_signal(i == level)
	apply_sharpness(get_tree().root, level)


static func is_full_screen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func set_full_screen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	Settings.write("view", "full_screen", on)


func _show_state() -> void:
	_full.set_pressed_no_signal(is_full_screen())
