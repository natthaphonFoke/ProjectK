class_name SettingsPanel
extends PanelContainer
## ความดัง เต็มจอ และแนวภาพ จำค่าไว้ข้ามการเปิดเกม

signal painted_chosen(on: bool)

const DEFAULT_VOLUME := 0.7

## แนวภาพเลือกได้เฉพาะตัวเกม 3D และเมื่ออยู่ในเมือง
var can_choose_look := false:
	set(on):
		can_choose_look = on
		_painted.visible = on
var _slider := HSlider.new()
var _full := CheckButton.new()
var _painted := CheckButton.new()


func _ready() -> void:
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 8)
	add_child(column)
	var row := HBoxContainer.new()
	column.add_child(row)
	var label := Label.new()
	label.text = "ความดัง"
	row.add_child(label)
	_slider.max_value = 1.0
	_slider.step = 0.05
	_slider.custom_minimum_size = Vector2(180, 24)
	_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slider.focus_mode = Control.FOCUS_NONE
	row.add_child(_slider)
	_slider.value = Settings.read("sound", "volume", DEFAULT_VOLUME)
	apply_volume(_slider.value)
	_slider.value_changed.connect(apply_volume)
	_slider.drag_ended.connect(func(_changed: bool) -> void: Settings.write("sound", "volume", _slider.value))
	_full.text = "เต็มจอ (F11)"
	_full.focus_mode = Control.FOCUS_NONE
	_full.toggled.connect(set_full_screen)
	column.add_child(_full)
	_painted.text = "ภาพแนวภาพวาด"
	_painted.focus_mode = Control.FOCUS_NONE
	_painted.set_pressed_no_signal(Look.painted)
	_painted.toggled.connect(painted_chosen.emit)
	_painted.visible = can_choose_look
	column.add_child(_painted)
	visibility_changed.connect(_show_state)
	_show_state()


static func apply_volume(volume: float) -> void:
	AudioServer.set_bus_volume_linear(0, volume)
	AudioServer.set_bus_mute(0, volume <= 0.0)


static func is_full_screen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


static func set_full_screen(on: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
	Settings.write("view", "full_screen", on)


func _show_state() -> void:
	_full.set_pressed_no_signal(is_full_screen())
